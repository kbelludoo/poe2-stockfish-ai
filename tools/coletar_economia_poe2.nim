## Coletor educado da API pública de economia do poe.ninja (PoE2).
## Uma passada, pausa entre chamadas, para em 429/bloqueio.
## Gera snapshot datado + dataset de preços reais + cruzamento com overlay.
import std/[httpclient, json, os, sets, strformat, strutils, tables, times, uri]

const
  Base = "https://poe.ninja/poe2/api/economy"
  ExchangeTypes = ["Currency", "Fragments", "Essences", "SoulCores",
    "Runes", "UncutGems", "LineageSupportGems", "Abyss", "Idols",
    "Ritual", "Expedition", "Delirium", "Verisium"]
  ItemTypes = ["UniqueWeapons", "UniqueArmours", "UniqueAccessories",
    "UniqueFlasks", "UniqueJewels", "UniqueCharms",
    "UniqueSanctumRelics", "PrecursorTablets"]

let stamp = now().format("yyyy-MM-dd")
let outDir = getAppDir() / "dados-poe2" / stamp
createDir(outDir)
let proxyUrl = getEnv("https_proxy", getEnv("HTTPS_PROXY"))
var client = if proxyUrl.len > 0:
    newHttpClient(userAgent = "torchnim-pessoal/0.1 (uso pessoal; coleta unica)",
      proxy = newProxy(proxyUrl))
  else:
    newHttpClient(userAgent = "torchnim-pessoal/0.1 (uso pessoal; coleta unica)")
var erros: seq[string]
var linhas: seq[JsonNode]
var contagens = initOrderedTable[string, int]()
var liga = ""
var taxaExPorDiv = 0.0

proc getJson(url, nomeArquivo: string): JsonNode =
  let cachePath = outDir / nomeArquivo
  if fileExists(cachePath) and getFileSize(cachePath) > 2:
    try: return parseJson(readFile(cachePath))
    except CatchableError: discard
  sleep(600)
  let resp = client.get(url)
  let code = resp.code.int
  if code == 429 or code == 403:
    stderr.writeLine(&"BLOQUEIO HTTP {code} em {url}; parando.")
    quit(2)
  if code != 200:
    erros.add(&"{nomeArquivo}: HTTP {code}")
    return nil
  writeFile(outDir / nomeArquivo, resp.body)
  try: parseJson(resp.body)
  except CatchableError as e:
    erros.add(&"{nomeArquivo}: JSON invalido {e.msg}"); nil

let ligas = getJson(Base & "/leagues", "leagues.json")
if ligas != nil and ligas.len > 0:
  liga = ligas[0]["id"].getStr()
echo "liga: ", liga
let ligaEnc = encodeUrl(liga)

proc processar(cat: string, j: JsonNode, exchange: bool) =
  if j == nil: contagens[cat] = 0; return
  var nomes = initTable[string, string]()
  if j.hasKey("items"):
    for it in j["items"]:
      if it.hasKey("id") and it.hasKey("name"):
        nomes[it["id"].getStr()] = it["name"].getStr()
  if j.hasKey("core") and j["core"].hasKey("rates") and
     j["core"]["rates"].hasKey("exalted"):
    taxaExPorDiv = j["core"]["rates"]["exalted"].getFloat()
  var n = 0
  if j.hasKey("lines"):
    for ln in j["lines"]:
      var nome = ""
      if ln.hasKey("name"): nome = ln["name"].getStr()
      elif ln.hasKey("id"): nome = nomes.getOrDefault(ln["id"].getStr(), ln["id"].getStr())
      if nome.len == 0: continue
      let pv = if ln.hasKey("primaryValue"): ln["primaryValue"].getFloat() else: 0.0
      var reg = %*{"nome": nome, "categoria": cat, "precoDivine": pv,
        "precoExalted": pv * taxaExPorDiv, "liga": liga, "data": stamp,
        "fonte": "poe.ninja economia publica"}
      if ln.hasKey("baseType"): reg["baseType"] = ln["baseType"]
      if ln.hasKey("listingCount"): reg["anuncios"] = ln["listingCount"]
      linhas.add(reg); inc n
  contagens[cat] = n
  echo &"{cat}: {n}"

for t in ExchangeTypes:
  processar(t, getJson(&"{Base}/exchange/current/overview?league={ligaEnc}&type={t}",
    "exchange-" & t & ".json"), true)
for t in ItemTypes:
  processar(t, getJson(&"{Base}/stash/current/item/overview?league={ligaEnc}&type={t}",
    "item-" & t & ".json"), false)

# Cruzamento com overlay de únicos do poe2-stockfish-ai
let overlayPath = expandTilde("~/workspace/poe2-stockfish-ai/data/ninja_uniques_overlay.json")
var nomesCatalogo = initHashSet[string]()
if fileExists(overlayPath):
  let ov = parseJson(readFile(overlayPath))
  proc coletar(n: JsonNode) =
    if n.kind == JObject:
      if n.hasKey("name") and n["name"].kind == JString:
        nomesCatalogo.incl(n["name"].getStr().toLowerAscii())
      for _, v in n: coletar(v)
    elif n.kind == JArray:
      for v in n: coletar(v)
  coletar(ov)
let dbPath = expandTilde("~/workspace/poe2-stockfish-ai/data/poe2_full_game_db.json")
if fileExists(dbPath):
  let db = parseJson(readFile(dbPath))
  if db.hasKey("uniques"):
    for u in db["uniques"]:
      if u.hasKey("name"):
        var nm = u["name"].getStr()
        let virg = nm.find(',')
        if virg > 0: nm = nm[0 ..< virg]
        nomesCatalogo.incl(nm.toLowerAscii())
var cruzados = 0
var nomesCruzados = initHashSet[string]()
for r in linhas:
  if r["categoria"].getStr().startsWith("Unique") and
     r["nome"].getStr().toLowerAscii() in nomesCatalogo:
    inc cruzados; nomesCruzados.incl(r["nome"].getStr().toLowerAscii())

writeFile(outDir / "precos-reais.json", pretty(%linhas))
var csv = "nome,categoria,precoDivine,precoExalted,liga,data\n"
for r in linhas:
  csv.add(&"\"{r[\"nome\"].getStr()}\",{r[\"categoria\"].getStr()}," &
    &"{r[\"precoDivine\"].getFloat():.6f},{r[\"precoExalted\"].getFloat():.4f},{liga},{stamp}\n")
writeFile(outDir / "precos-reais.csv", csv)

var catsOk = 0
for _, n in contagens: (if n > 0: inc catsOk)
let resumo = %*{"liga": liga, "data": stamp, "taxaExaltedPorDivine": taxaExPorDiv,
  "categoriasComDados": catsOk, "totalItensPreco": linhas.len,
  "unicosCruzadosLinhas": cruzados, "unicosCruzadosNomes": nomesCruzados.len,
  "nomesCatalogoOverlay": nomesCatalogo.len, "erros": erros,
  "contagens": contagens}
writeFile(outDir / "resumo.json", pretty(resumo))
echo pretty(resumo)
