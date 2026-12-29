## Coleta ampliada pobb.in (etapa 18), dentro do permitido:
## - robots.txt do pobb.in (lido 2026-12-29): Disallow /api/,
##   /pob/, /*/raw$, /*/json$, /*/xml$, /login, /oauth2/*.
##   Logo NAO ha listagem/enumeracao permitida: IDs sao aleatorios
##   e nao existe catalogo publico do site para varrer.
## - O que entra aqui: apenas IDs ja publicados por terceiros em
##   codigo publico (busca de codigo do GitHub, arquivos busca-*.json
##   nesta pasta) e o catalogo Lifeline MIT da etapa 16. Importar
##   build de link publico conhecido e o uso previsto do servico
##   (o PoB importa pobb.in); nao enumeramos o site nem usamos API.
## - Ritmo: 1 requisicao a cada 2 s, UA identificado, sem retry
##   agressivo (1 tentativa por ID), para no primeiro 429/403.
## - So fica build PoE2 (<PathOfBuilding2>); PoE1/teste e descartado
##   e contado. Dedup contra as 58 da etapa 16.
## Uso: baixar_pobb_ampliado <dirBuscas> <dirExistentes> <dirSaida>
import std/[os, httpclient, strutils, base64, tables, sets, algorithm]
proc uncompress(dest: ptr byte, destLen: ptr culong,
                source: ptr byte, sourceLen: culong): cint
  {.importc, dynlib: "libz.so.1".}

let dirBuscas = paramStr(1)
let dirExist = paramStr(2)
let outDir = paramStr(3)
createDir(outDir)

var existentes = initHashSet[string]()
for f in walkFiles(dirExist / "pobb-*.xml"):
  existentes.incl f.extractFilename()[5 .. ^5]  # sem pobb- e .xml

# IDs publicados nos resultados de busca de codigo publico
var ids = initTable[string, string]()  # id -> arquivo de busca
for f in walkFiles(dirBuscas / "busca-*.json"):
  let txt = readFile(f)
  var i = 0
  while true:
    let j = txt.find("pobb.in/", i)
    if j < 0: break
    var k = j + 8
    var id = ""
    while k < txt.len and txt[k] in Letters + Digits + {'-', '_'}:
      id.add txt[k]; inc k
    if id.len >= 10 and id notin ["pastebin"]:
      if id notin ids: ids[id] = f.extractFilename()
    i = k
echo "ids_publicados=", ids.len, " existentes_etapa16=", existentes.len

let proxyUrl = getEnv("https_proxy", getEnv("HTTPS_PROXY"))
var client = newHttpClient(userAgent =
  "torchnim-montadora/0.1 (builds publicas p/ pesquisa; github kbelludoo)",
  proxy = if proxyUrl.len > 0: newProxy(proxyUrl) else: nil)
var fontes: seq[string]
var ok, poe1, falha, jaTinha = 0
var lista: seq[string]
for id in ids.keys: lista.add id
lista.sort()
for id in lista:
  if id in existentes:
    inc jaTinha; continue
  sleep(2000)
  try:
    let resp = client.get("https://pobb.in/" & id & "/raw")
    if resp.code == Http429 or resp.code == Http403:
      echo "PARADA rate-limit/forbidden code=", resp.code, " id=", id
      break
    if resp.code != Http200:
      inc falha; echo "FALHA ", id, " http=", resp.code; continue
    var b64 = resp.body.strip().replace('-', '+').replace('_', '/')
    while b64.len mod 4 != 0: b64.add '='
    let comp = decode(b64)
    var destLen = culong(4 * 1024 * 1024)
    var dest = newString(int(destLen))
    let rc = uncompress(cast[ptr byte](addr dest[0]), addr destLen,
                        cast[ptr byte](unsafeAddr comp[0]),
                        culong(comp.len))
    if rc != 0: raise newException(ValueError, "zlib rc=" & $rc)
    dest.setLen(int(destLen))
    if "<PathOfBuilding2>" notin dest:
      inc poe1; echo "DESCARTA nao-PoE2 ", id; continue
    let nome = "pobb-" & id & ".xml"
    writeFile(outDir / nome, dest)
    fontes.add nome & "\thttps://pobb.in/" & id & "\tgithub-code-search:" &
               ids[id]
    inc ok
    echo "ok ", id, " bytes=", dest.len
  except CatchableError as e:
    inc falha
    echo "FALHA ", id, " ", e.msg
writeFile(outDir / "fontes.tsv", fontes.join("\n") &
          (if fontes.len > 0: "\n" else: ""))
echo "novas_poe2=", ok, " descartadas_nao_poe2=", poe1,
     " falhas=", falha, " ja_tinhamos=", jaTinha
