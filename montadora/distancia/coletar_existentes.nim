## Coleta de builds PoE2 ja existentes de codigo publico permitido
## (rodada distancia-builds-existentes, 2026-12-31).
##
## Fontes de IDs, todas publicas e declaradas:
## - busca de codigo do GitHub (arquivos busca/ext/asc-*.json gerados
##   pelo conector oficial, consultas fatiadas por extensao e por
##   ascendencia do PoE2);
## - IDs publicados em forum oficial, descricao de video do YouTube
##   e guia que publica o codigo (ids-web.tsv, montado da busca web).
##
## pobb.in: robots.txt lido em 2026-12-31:
##   Disallow: /api/, /pob/, /*/raw$, /*/json$, /*/xml$, /login,
##   /oauth2/*
## Por isso esta coleta NAO usa /raw (caminho das coletas anteriores):
## baixa a pagina publica da build, https://pobb.in/<id>, que o
## robots permite, e le o codigo de importacao que a propria pagina
## mostra no campo "Path of Building buildcode" (botao de copiar).
## Sem enumeracao do site (IDs aleatorios, sem listagem): so entra
## ID ja publicado por terceiro nas fontes acima. Ritmo de
## 1 requisicao a cada 2 s, agente identificado, 1 tentativa por ID,
## parada imediata no primeiro 429/403. Sem poe.ninja, sem
## Maxroll/Mobalytics, sem contornar login/paywall/limite.
##
## Dedup: por ID contra as ja medidas (conhecidos.txt: 58 + 20 + 6),
## por ID contra descartadas nao-PoE2 da coleta anterior, e por
## hash SHA-1 do XML contra as externas ja medidas e entre as novas.
## XML de terceiro fica so na pasta local de saida, fora do commit:
## o que sobe e fonte, ID publico, hash e medicao.
##
## Uso:
##   coletar_existentes <dirBuscas> <idsWeb.tsv> <conhecidos.txt>
##     <descartados.txt> <dirSaida> <dirXmlConhecidos...>
##   coletar_existentes teste
import std/[os, httpclient, strutils, base64, tables, sets, algorithm, sha1]

proc uncompress(dest: ptr byte, destLen: ptr culong,
                source: ptr byte, sourceLen: culong): cint
  {.importc, dynlib: "libz.so.1".}

proc extrairIds(txt: string): seq[string] =
  ## IDs pobb.in/<id> com exatamente 12 caracteres [A-Za-z0-9_-].
  var i = 0
  while true:
    let j = txt.find("pobb.in/", i)
    if j < 0: break
    var k = j + 8
    var id = ""
    while k < txt.len and txt[k] in Letters + Digits + {'-', '_'}:
      id.add txt[k]; inc k
    if id.len == 12: result.add id
    i = max(k, j + 8)

proc extrairBuildcode(html: string): string =
  ## Codigo do campo publico "Path of Building buildcode" da pagina.
  let marca = "aria-label=\"Path of Building buildcode\""
  let m = html.find(marca)
  if m < 0: return ""
  let ini = html.find("\">", m)
  if ini < 0: return ""
  let fim = html.find("</textarea>", ini)
  if fim < 0: return ""
  html[ini + 2 ..< fim].strip()

proc decodificar(code: string): string =
  var b64 = code.strip().replace('-', '+').replace('_', '/')
  while b64.len mod 4 != 0: b64.add '='
  let comp = decode(b64)
  var destLen = culong(8 * 1024 * 1024)
  var dest = newString(int(destLen))
  let rc = uncompress(cast[ptr byte](addr dest[0]), addr destLen,
                      cast[ptr byte](unsafeAddr comp[0]),
                      culong(comp.len))
  if rc != 0: raise newException(ValueError, "zlib rc=" & $rc)
  dest.setLen(int(destLen))
  dest

proc teste() =
  var n = 0
  template ok(cond: bool, nome: string) =
    inc n
    if not cond: echo "FALHOU ", nome; quit(1)
  ok(extrairIds("x https://pobb.in/CAqad100MrsX y pobb.in/curto " &
                "pobb.in/695z1eIwZgbu.") ==
     @["CAqad100MrsX", "695z1eIwZgbu"], "extrairIds 12 chars")
  ok(extrairIds("sem link nenhum").len == 0, "extrairIds vazio")
  let html = "<textarea aria-label=\"Path of Building buildcode\" " &
             "readonly=\"\">eNrtCODIGO==</textarea><button>Copy</button>"
  ok(extrairBuildcode(html) == "eNrtCODIGO==", "extrairBuildcode")
  ok(extrairBuildcode("<html>sem campo</html>") == "", "sem buildcode")
  ok(extrairBuildcode("aria-label=\"Path of Building buildcode\"") == "",
     "buildcode truncado")
  echo "teste coletar_existentes: ", n, "/", n, " ok"

if paramCount() >= 1 and paramStr(1) == "teste":
  teste(); quit(0)
if paramCount() < 6:
  echo "uso: coletar_existentes <dirBuscas> <idsWeb.tsv> <conhecidos.txt> " &
       "<descartados.txt> <dirSaida> <dirXmlConhecidos...>"
  quit(1)

let dirBuscas = paramStr(1)
let idsWebPath = paramStr(2)
let outDir = paramStr(5)
createDir(outDir / "xmls")

proc lerLinhas(path: string): HashSet[string] =
  for linha in readFile(path).splitLines():
    let s = linha.strip()
    if s.len > 0: result.incl s

let conhecidos = lerLinhas(paramStr(3))
let descartadosAnt = lerLinhas(paramStr(4))

# hashes das externas ja medidas (dedup por conteudo)
var hashesConhecidos = initHashSet[string]()
for a in 6 .. paramCount():
  for f in walkFiles(paramStr(a) / "pobb-*.xml"):
    hashesConhecidos.incl $secureHash(readFile(f))

# candidatos: id -> (origem, fonte)
var candidatos = initTable[string, (string, string)]()
var idsBusca = initHashSet[string]()
var arquivosBusca: seq[string]
for f in walkFiles(dirBuscas / "*.json"): arquivosBusca.add f
arquivosBusca.sort()
for f in arquivosBusca:
  for id in extrairIds(readFile(f)):
    idsBusca.incl id
    if id notin candidatos:
      candidatos[id] = ("github-code-search",
                        "github-code-search:" & f.extractFilename())
var idsWeb = initHashSet[string]()
for linha in readFile(idsWebPath).splitLines():
  if linha.strip().len == 0: continue
  let p = linha.split('\t')
  if p.len < 3: continue
  idsWeb.incl p[0]
  candidatos[p[0]] = (p[1], p[2])  # fonte web, mais especifica

var lista: seq[string]
for id in candidatos.keys: lista.add id
lista.sort()

let proxyUrl = getEnv("https_proxy", getEnv("HTTPS_PROXY"))
var client = newHttpClient(userAgent =
  "torchnim-montadora/0.1 (builds publicas p/ pesquisa; github kbelludoo)",
  proxy = if proxyUrl.len > 0: newProxy(proxyUrl) else: nil)

var linhas = @["id\torigem\tfonte\thash_sha1\tstatus\tdetalhe"]
var jaMedidas, jaDescartadas, okNovas, naoPoe2, falhas, dupHash,
    naoTentadas = 0
var hashesNovos = initHashSet[string]()
var parou = false
for id in lista:
  let (origem, fonte) = candidatos[id]
  if id in conhecidos:
    inc jaMedidas
    linhas.add [id, origem, fonte, "", "duplicada_ja_medida", ""].join("\t")
    continue
  if id in descartadosAnt:
    inc jaDescartadas
    linhas.add [id, origem, fonte, "", "descartada_anterior_nao_poe2",
                ""].join("\t")
    continue
  if parou:
    inc naoTentadas
    linhas.add [id, origem, fonte, "", "nao_tentada_parada_rate_limit",
                ""].join("\t")
    continue
  sleep(2000)
  try:
    let resp = client.get("https://pobb.in/" & id)
    if resp.code == Http429 or resp.code == Http403:
      parou = true
      inc naoTentadas
      linhas.add [id, origem, fonte, "", "nao_tentada_parada_rate_limit",
                  "http=" & $resp.code].join("\t")
      echo "PARADA rate-limit/forbidden code=", resp.code, " id=", id
      continue
    if resp.code != Http200:
      inc falhas
      linhas.add [id, origem, fonte, "", "falha", "http=" & $resp.code]
        .join("\t")
      echo "FALHA ", id, " http=", resp.code
      continue
    let code = extrairBuildcode(resp.body)
    if code.len == 0:
      inc falhas
      linhas.add [id, origem, fonte, "", "falha",
                  "pagina sem buildcode"].join("\t")
      echo "FALHA ", id, " pagina sem buildcode"
      continue
    let xml = decodificar(code)
    if "<PathOfBuilding2>" notin xml:
      inc naoPoe2
      linhas.add [id, origem, fonte, $secureHash(xml), "nao_poe2",
                  ""].join("\t")
      echo "DESCARTA nao-PoE2 ", id
      continue
    let h = $secureHash(xml)
    if h in hashesConhecidos or h in hashesNovos:
      inc dupHash
      linhas.add [id, origem, fonte, h, "duplicada_hash", ""].join("\t")
      echo "DUPLICADA hash ", id
      continue
    hashesNovos.incl h
    writeFile(outDir / "xmls" / ("pobb-" & id & ".xml"), xml)
    inc okNovas
    linhas.add [id, origem, fonte, h, "nova_poe2", ""].join("\t")
    echo "ok ", id, " ", origem, " bytes=", xml.len
  except CatchableError as e:
    inc falhas
    linhas.add [id, origem, fonte, "", "falha",
                e.msg.replace("\t", " ").replace("\n", " ")].join("\t")
    echo "FALHA ", id, " ", e.msg

writeFile(outDir / "coleta.tsv", linhas.join("\n") & "\n")
echo "ids_unicos_busca_github=", idsBusca.len,
     " ids_web=", idsWeb.len,
     " candidatos_unicos=", lista.len,
     " ja_medidas=", jaMedidas,
     " descartadas_anteriores=", jaDescartadas,
     " novas_poe2=", okNovas,
     " nao_poe2=", naoPoe2,
     " duplicadas_hash=", dupHash,
     " falhas=", falhas,
     " nao_tentadas=", naoTentadas,
     " hashes_conhecidos=", hashesConhecidos.len
let soma = jaMedidas + jaDescartadas + okNovas + naoPoe2 + dupHash +
           falhas + naoTentadas
echo "conta: candidatos=", lista.len, " soma_partes=", soma,
     " fecha=", soma == lista.len
if soma != lista.len: quit(2)
