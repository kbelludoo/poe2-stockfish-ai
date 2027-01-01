## Monta as linhas rotuladas novas para o retreino da julgadora
## (fatia 2, 2027-01-01): builds existentes da coleta ampliada +
## candidatas validadas das ascendencias fracas + candidatas da
## Spirit Walker jogavel, todas medidas no PoB2 na regua honesta.
## Exclui, por hash SHA-1 do XML, qualquer linha cujo XML ja estava
## nas linhas rotuladas da rodada anterior (linhas-julgadora.tsv),
## para o holdout novo nao conter build ja treinada.
##
## Saida no formato de entrada de retreinar_julgadora:
##   origem \t id \t ascendencia \t dps \t ehp \t arquivo \t xmlPath
## (sem cabecalho, como o linhas-com-xml.tsv da rodada anterior).
##
## Uso:
##   montar_linhas_julgadora teste
##   montar_linhas_julgadora <medicao-novas.tsv> \
##     <campeas-ascendencias-fracas.tsv> \
##     <candidatas-spirit-walker-jogavel.tsv> \
##     <linhas-julgadora-anteriores.tsv> <saida.tsv> \
##     <dirXml1> [dirXml2 ...]
import std/[os, strutils, tables, sets, sha1]

proc lerTsv(path: string): seq[Table[string, string]] =
  let linhas = readFile(path).splitLines()
  if linhas.len == 0: return
  let cab = linhas[0].split('\t')
  for i in 1 ..< linhas.len:
    if linhas[i].strip().len == 0: continue
    let c = linhas[i].split('\t')
    var t = initTable[string, string]()
    for j, nome in cab:
      t[nome] = if j < c.len: c[j] else: ""
    result.add t

proc teste() =
  var n = 0
  template ok(cond: bool, nome: string) =
    inc n
    if not cond: echo "FALHOU ", nome; quit(1)
  ok($secureHash("abc") ==
     "A9993E364706816ABA3E25717850C26C9CD0D89D", "sha1 abc")
  echo "teste montar_linhas_julgadora: ", n, "/", n, " ok"

if paramCount() >= 1 and paramStr(1) == "teste":
  teste(); quit(0)
if paramCount() < 6:
  echo "uso: montar_linhas_julgadora <medicao-novas.tsv> " &
       "<campeas-fracas.tsv> <candidatas-jogavel.tsv> " &
       "<linhas-anteriores.tsv> <saida.tsv> <dirXml...>"
  quit(1)

# indice nome do arquivo -> caminho, nos diretorios declarados
var indice = initTable[string, string]()
for a in 6 .. paramCount():
  for f in walkDirRec(paramStr(a)):
    if f.endsWith(".xml"):
      let nome = f.extractFilename()
      if nome notin indice: indice[nome] = f
echo "xmls_indexados=", indice.len

var hashesAnt = initHashSet[string]()
for l in lerTsv(paramStr(4)):
  if l.getOrDefault("hash_xml").len > 0:
    hashesAnt.incl l["hash_xml"]
echo "hashes_anteriores=", hashesAnt.len

var saida: seq[string]
var contagem = initCountTable[string]()
var excluidasHash, semXml = 0
proc adicionar(origem, id, ascendencia, dps, ehp, arquivo: string) =
  if arquivo notin indice:
    inc semXml
    echo "sem_xml ", origem, " ", id, " ", arquivo
    return
  let path = indice[arquivo]
  let h = $secureHash(readFile(path))
  if h in hashesAnt:
    inc excluidasHash
    return
  saida.add [origem, id, ascendencia, dps, ehp, arquivo,
             path].join("\t")
  contagem.inc origem

for m in lerTsv(paramStr(1)):
  if m.getOrDefault("ok") != "true": continue
  adicionar("coleta-ampliada", m["id"], m["ascendencia"],
            m["dps_pad"], m["ehp_pad"], m["arquivo"])
for m in lerTsv(paramStr(2)):
  adicionar("ascendencias-fracas", m["id"], m["ascendencia"],
            m["dps_pad"], m["ehp_pad"], m["arquivo"])
for m in lerTsv(paramStr(3)):
  adicionar("spirit-walker-jogavel", m["id"], "Spirit Walker",
            m["dps"], m["ehp"], m["arquivo"])

writeFile(paramStr(5), saida.join("\n") & "\n")
for origem in ["coleta-ampliada", "ascendencias-fracas",
               "spirit-walker-jogavel"]:
  echo "linhas ", origem, "=", contagem.getOrDefault(origem)
echo "total=", saida.len, " excluidas_hash_anterior=",
     excluidasHash, " sem_xml=", semXml
