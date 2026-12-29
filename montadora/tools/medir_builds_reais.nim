## Mede builds no PoB2 headless em duas configuracoes:
##  (1) original, como veio no XML;
##  (2) padronizada: enemyIsBoss=Pinnacle, resistancePenalty=-60 (endgame),
##      nenhuma condicao/multiplicador/buff manual; mantem so as recompensas
##      de quest do ConfigSet ativo (progresso permanente do personagem).
## Uso: medir_builds_reais <repoRoot> <saida.tsv> <dirExternas> <dirCampeas...>
## Campeas sao deduplicadas por hash do conteudo entre os dirs dados.
import std/[os, json, strutils, tables, sha1, algorithm]
import ../src/pob_lua_host

proc attrVal(tag, attr: string): string =
  ## valor de attr="..." dentro de uma tag (ordem de atributos varia)
  let needle = attr & "=\""
  var i = tag.find(needle)
  if i < 0: return ""
  i += needle.len
  let j = tag.find('"', i)
  if j < 0: return ""
  tag[i ..< j]

proc padronizar(xml: string): string =
  ## Troca a secao <Config> inteira pela padronizada, preservando quest inputs
  ## do ConfigSet ativo.
  let cfgStart = xml.find("<Config")
  if cfgStart < 0: return xml
  let cfgEndTag = "</Config>"
  let cfgEnd = xml.find(cfgEndTag, cfgStart)
  if cfgEnd < 0: return xml
  let cfg = xml[cfgStart ..< cfgEnd + cfgEndTag.len]
  let activeId = attrVal(cfg[0 ..< cfg.find('>')], "activeConfigSet")
  # bloco do ConfigSet ativo
  var setBlock = cfg
  var pos = 0
  while true:
    let s = cfg.find("<ConfigSet", pos)
    if s < 0: break
    let e = cfg.find("</ConfigSet>", s)
    if e < 0: break
    let head = cfg[s ..< cfg.find('>', s)]
    if activeId.len == 0 or attrVal(head, "id") == activeId:
      setBlock = cfg[s ..< e]
      break
    pos = e + 1
  var quests: seq[string] = @[]
  var seen = initTable[string, bool]()
  var p = 0
  while true:
    let s = setBlock.find("<Input", p)
    if s < 0: break
    let e = setBlock.find("/>", s)
    if e < 0: break
    let el = setBlock[s ..< e + 2]
    let nome = attrVal(el, "name")
    if nome.startsWith("quest") and not seen.hasKey(nome):
      seen[nome] = true
      quests.add(el)
    p = e + 2
  var novo = "<Config activeConfigSet=\"1\">\n\t\t<ConfigSet id=\"1\" title=\"Padronizada\">\n" &
    "\t\t\t<Input name=\"resistancePenalty\" number=\"-60\"/>\n" &
    "\t\t\t<Input name=\"enemyIsBoss\" string=\"Pinnacle\"/>\n"
  for q in quests:
    novo.add("\t\t\t" & q & "\n")
  novo.add("\t\t</ConfigSet>\n\t</Config>")
  xml[0 ..< cfgStart] & novo & xml[cfgEnd + cfgEndTag.len .. ^1]

type Medida = object
  ok: bool
  dps, ehp, life, es: float
  skill, classe, asc, erro: string
  nivel: int

proc medir(xml, nome: string): Medida =
  let req = $(%*{"xml": xml, "name": nome})
  let rpc = gPobLuaHost.dispatchCustomLuaRpc("sf_dispatch", "sf_eval_build", req)
  if not rpc.ok:
    return Medida(ok: false, erro: rpc.error.replace("\t", " ").replace("\n", " "))
  let j = parseJson(rpc.rawJson)
  if not j.getOrDefault("ok").getBool(false):
    return Medida(ok: false,
      erro: j.getOrDefault("error").getStr("?").replace("\t", " ").replace("\n", " "))
  Medida(ok: true,
    dps: j.getOrDefault("effectiveDps").getFloat(0),
    ehp: j.getOrDefault("totalEhp").getFloat(0),
    life: j.getOrDefault("life").getFloat(0),
    es: j.getOrDefault("es").getFloat(0),
    skill: j.getOrDefault("mainSkillName").getStr(""))

proc classeAscNivel(xml: string): (string, string, int) =
  let s = xml.find("<Build")
  if s < 0: return ("", "", 0)
  let e = xml.find('>', s)
  let tag = xml[s ..< e]
  (attrVal(tag, "className"), attrVal(tag, "ascendClassName"),
   try: parseInt(attrVal(tag, "level")) except: 0)

if paramCount() < 4:
  echo "uso: medir_builds_reais <repoRoot> <saida.tsv> <dirExternas> <dirCampeas...>"
  quit(1)
let repoRoot = paramStr(1)
let saidaPath = paramStr(2)
putEnv("POB2_DIR", repoRoot / "pob2")
let info = findPob2Installation()
if not info.installed:
  echo "ERRO: PoB2 nao encontrado"; quit(1)
if not bootPobLuaHost(gPobLuaHost, info.pobDir, repoRoot):
  echo "ERRO boot: ", gPobLuaHost.lastError; quit(1)
if not loadCustomLuaScript(gPobLuaHost, repoRoot / "lua" / "stockfish_pob_bridge.lua"):
  echo "ERRO bridge: ", gPobLuaHost.lastError; quit(1)

var linhas: seq[string] = @[]
linhas.add("grupo\torigem\tarquivo\tclasse\tascendencia\tnivel\tskill\t" &
  "ok_orig\tdps_orig\tehp_orig\tok_pad\tdps_pad\tehp_pad\terro_orig\terro_pad")
var total, feitas = 0

proc processar(grupo, origem, arquivo: string) =
  let xml = readFile(arquivo)
  let (classe, asc, nivel) = classeAscNivel(xml)
  let mOrig = medir(xml, arquivo.extractFilename())
  let mPad = medir(padronizar(xml), arquivo.extractFilename())
  inc feitas
  if feitas mod 50 == 0:
    stderr.writeLine("progresso ", feitas, "/", total)
  linhas.add([grupo, origem, arquivo.extractFilename(), classe, asc, $nivel,
    mOrig.skill.replace("\t", " "),
    $mOrig.ok, mOrig.dps.formatFloat(ffDecimal, 1),
    mOrig.ehp.formatFloat(ffDecimal, 1),
    $mPad.ok, mPad.dps.formatFloat(ffDecimal, 1),
    mPad.ehp.formatFloat(ffDecimal, 1),
    mOrig.erro, mPad.erro].join("\t"))

# externas: todos os xml do dir
var extFiles: seq[string] = @[]
for f in walkFiles(paramStr(3) / "*.xml"): extFiles.add(f)
extFiles.sort()
# campeas: dedupe por hash entre dirs
var champFiles: seq[(string, string)] = @[]  # (origem, arquivo)
var hashes = initTable[string, bool]()
var dup = 0
for a in 4 .. paramCount():
  var fs: seq[string] = @[]
  for f in walkFiles(paramStr(a) / "*.xml"): fs.add(f)
  fs.sort()
  for f in fs:
    let h = $secureHash(readFile(f))
    if hashes.hasKey(h):
      inc dup
    else:
      hashes[h] = true
      champFiles.add((paramStr(a).parentDir.parentDir.extractFilename(), f))
total = extFiles.len + champFiles.len
stderr.writeLine("externas=", extFiles.len, " campeas_unicas=", champFiles.len,
  " duplicadas_ignoradas=", dup)
# SHARD="i/n": processa so builds com indice mod n == i (paralelismo)
var shardI, shardN = 0
shardN = 1
let shardEnv = getEnv("SHARD")
if shardEnv.contains("/"):
  let partes = shardEnv.split("/")
  shardI = parseInt(partes[0]); shardN = parseInt(partes[1])
var idx = 0
for f in extFiles:
  if idx mod shardN == shardI: processar("externa", "pobb", f)
  inc idx
for (origem, f) in champFiles:
  if idx mod shardN == shardI: processar("campea", origem, f)
  inc idx

writeFile(saidaPath, linhas.join("\n") & "\n")
shutdownPobLuaHost(gPobLuaHost)
echo "OK total=", total, " saida=", saidaPath
