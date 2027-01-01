## Analise da coleta ampliada (fatia 2, 2027-01-01): deduplica as
## builds novas por hash SHA-1 do XML contra as fontes e linhas
## anteriores, conta por fonte e remede o mapa por ascendencia.
##
## Regra do mapa (a mesma da rodada build-por-ascendencia):
## referencia de cada ascendencia = melhor build existente JOGAVEL
## (DPS > 0 e Spirit corrigido >= 0) da amostra de codigo publico
## permitido, na regua honesta com Spirit corrigido. Amostra
## anterior = ranking jogavel da rodada distancia; amostra nova =
## medicao desta coleta. Nossa campea vem da tabela anterior, com
## a Spirit Walker atualizada para a campea jogavel da fatia 1
## (245418 DPS / 16230 EHP / Spirit +11, commit c41a973).
## Distancia percentual = (nossa - referencia) / referencia * 100,
## 1 casa decimal. Faixa: acima (> 0), empate (= 0), abaixo (< 0).
##
## Uso:
##   analisar_coleta_ampliada teste
##   analisar_coleta_ampliada <coleta.tsv> <medicao-novas.tsv> \
##     <fontes-anteriores.tsv> <linhas-julgadora-anteriores.tsv> \
##     <tabela-anterior.tsv> <ranking-jogavel-anterior.tsv> \
##     <mapa-saida.tsv> <resumo-saida.txt>
import std/[os, strutils, tables, sets, algorithm, math]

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

proc inteiro(s: string): int =
  try: parseInt(s.strip()) except ValueError: 0

proc distanciaPct(nossa, referencia: int): float =
  if referencia <= 0: return 0.0
  (nossa.float - referencia.float) / referencia.float * 100.0

proc faixa(dist: float): string =
  if dist > 0.05: "acima"
  elif dist < -0.05: "abaixo"
  else: "empate"

type Ref = object
  id, skill: string
  dps, ehp, spirit: int
  nova: bool

proc teste() =
  var n = 0
  template ok(cond: bool, nome: string) =
    inc n
    if not cond: echo "FALHOU ", nome; quit(1)
  ok(abs(distanciaPct(110, 100) - 10.0) < 1e-9, "distancia +10")
  ok(abs(distanciaPct(90, 100) + 10.0) < 1e-9, "distancia -10")
  ok(distanciaPct(100, 0) == 0.0, "distancia sem referencia")
  ok(faixa(0.0) == "empate", "faixa empate")
  ok(faixa(3.1) == "acima", "faixa acima")
  ok(faixa(-2.5) == "abaixo", "faixa abaixo")
  ok(inteiro("123") == 123 and inteiro("") == 0, "inteiro")
  echo "teste analisar_coleta_ampliada: ", n, "/", n, " ok"

if paramCount() >= 1 and paramStr(1) == "teste":
  teste(); quit(0)
if paramCount() < 8:
  echo "uso: analisar_coleta_ampliada <coleta.tsv> " &
       "<medicao-novas.tsv> <fontes-anteriores.tsv> " &
       "<linhas-julgadora-anteriores.tsv> <tabela-anterior.tsv> " &
       "<ranking-jogavel-anterior.tsv> <mapa-saida.tsv> " &
       "<resumo-saida.txt>"
  quit(1)

let coleta = lerTsv(paramStr(1))
let medicao = lerTsv(paramStr(2))
let fontesAnt = lerTsv(paramStr(3))
let linhasAnt = lerTsv(paramStr(4))
let tabelaAnt = lerTsv(paramStr(5))
let rankingAnt = lerTsv(paramStr(6))

# hashes anteriores (fontes da rodada distancia + linhas rotuladas)
var hashesAnt = initHashSet[string]()
for f in fontesAnt:
  if f.getOrDefault("hash_sha1").len > 0:
    hashesAnt.incl f["hash_sha1"]
for l in linhasAnt:
  if l.getOrDefault("hash_xml").len > 0:
    hashesAnt.incl l["hash_xml"]

# contagens da coleta por origem/status e dedup por hash
var porOrigemStatus = initCountTable[string]()
var hashPorId = initTable[string, string]()
var origemPorId = initTable[string, string]()
for c in coleta:
  porOrigemStatus.inc c["origem"] & "/" & c["status"]
  hashPorId[c["id"]] = c.getOrDefault("hash_sha1")
  origemPorId[c["id"]] = c["origem"]

var novasUnicas: seq[Table[string, string]]
var dupHashAnt = 0
var medidasOk = 0
var porOrigemNovas = initCountTable[string]()
for m in medicao:
  if m.getOrDefault("ok") != "true": continue
  inc medidasOk
  let h = hashPorId.getOrDefault(m["id"])
  if h.len > 0 and h in hashesAnt:
    inc dupHashAnt
    continue
  novasUnicas.add m
  porOrigemNovas.inc m["origem"]

# referencias jogaveis: anterior (ranking) e novas
var refs = initTable[string, Ref]()
var amostraAntPorAsc = initCountTable[string]()
for r in rankingAnt:
  if r.getOrDefault("grupo") == "nossa": continue
  amostraAntPorAsc.inc r["ascendencia"]
  let dps = inteiro(r["dps_pad"])
  let spirit = inteiro(r["spirit_corrigido"])
  if dps <= 0 or spirit < 0: continue
  let asc = r["ascendencia"]
  if asc notin refs or dps > refs[asc].dps:
    refs[asc] = Ref(id: r["id"], skill: r["skill"], dps: dps,
                    ehp: inteiro(r["ehp_pad"]), spirit: spirit,
                    nova: false)
var refsAnt = refs
var amostraNovaPorAsc = initCountTable[string]()
var jogaveisNovas = 0
for m in novasUnicas:
  amostraNovaPorAsc.inc m["ascendencia"]
  let dps = inteiro(m["dps_pad"])
  let spirit = inteiro(m["spirit_corrigido"])
  if dps <= 0 or spirit < 0: continue
  inc jogaveisNovas
  let asc = m["ascendencia"]
  if asc notin refs or dps > refs[asc].dps:
    refs[asc] = Ref(id: m["id"], skill: m["skill"], dps: dps,
                    ehp: inteiro(m["ehp_pad"]), spirit: spirit,
                    nova: true)

# mapa remediado a partir da tabela anterior
var saida = @["classe\tascendencia\tref_id\tref_skill\tref_dps\t" &
  "ref_ehp\tref_spirit_corrigido\tref_nova\tnossa_id\tnossa_skill\t" &
  "nossa_dps\tnossa_ehp\tnossa_spirit_corrigido\tdistancia_pct\t" &
  "faixa\tnossa_arquivo\testado\tamostra_anterior_ranking_jogavel\t" &
  "amostra_nova_medida"]
var acimaAnt, empateAnt, abaixoAnt = 0
var acima, empate, abaixo, semRef, semNossa = 0
var mudancas: seq[string]
for t in tabelaAnt:
  let asc = t["ascendencia"]
  var nossaId = t["nossa_id"]
  var nossaSkill = t["nossa_skill"]
  var nossaDps = inteiro(t["nossa_dps"])
  var nossaEhp = inteiro(t["nossa_ehp"])
  var nossaSpirit = inteiro(t["nossa_spirit_corrigido"])
  var nossaArquivo = t["nossa_arquivo"]
  if asc == "Spirit Walker":
    nossaId = "spirit-walker-jogavel-campeao"
    nossaSkill = "Companion: Starlit Harvester"
    nossaDps = 245418; nossaEhp = 16230; nossaSpirit = 11
    nossaArquivo = "jogavel-spirit-walker-campeao.xml"
  let temRefAnt = asc in refsAnt
  let temRef = asc in refs
  var distAntTxt, distTxt, faixaTxt, estado: string
  if temRefAnt and nossaDps > 0:
    let d = distanciaPct(
      if asc == "Spirit Walker": 243142 else: nossaDps,
      refsAnt[asc].dps)
    case faixa(d)
    of "acima": inc acimaAnt
    of "empate": inc empateAnt
    else: inc abaixoAnt
  if temRef and nossaDps > 0:
    let d = distanciaPct(nossaDps, refs[asc].dps)
    distTxt = formatFloat(d, ffDecimal, 1)
    faixaTxt = faixa(d)
    estado = "comparavel"
    case faixaTxt
    of "acima": inc acima
    of "empate": inc empate
    else: inc abaixo
  elif temRef:
    estado = "sem_campea_nossa"; inc semNossa
  elif nossaDps > 0:
    estado = "sem_referencia"; inc semRef
  else:
    estado = "sem_referencia_e_nao_entregue"; inc semRef
  if temRef and refs[asc].nova:
    mudancas.add asc & ": referencia nova " & refs[asc].id &
      " " & $refs[asc].dps & " DPS / " & $refs[asc].ehp &
      " EHP / Spirit " & $refs[asc].spirit &
      (if temRefAnt: " (anterior " & $refsAnt[asc].dps & " DPS)"
       else: " (sem referencia anterior)") &
      " | nossa " & $nossaDps & " DPS / " & $nossaEhp &
      " EHP / Spirit " & $nossaSpirit &
      " | distancia " & distTxt & "%"
  saida.add [t["classe"], asc,
    if temRef: refs[asc].id else: "",
    if temRef: refs[asc].skill else: "",
    if temRef: $refs[asc].dps else: "",
    if temRef: $refs[asc].ehp else: "",
    if temRef: $refs[asc].spirit else: "",
    if temRef and refs[asc].nova: "sim" elif temRef: "nao" else: "",
    nossaId, nossaSkill,
    if nossaDps > 0: $nossaDps else: "",
    if nossaDps > 0: $nossaEhp else: "",
    if nossaDps > 0: $nossaSpirit else: "",
    distTxt, faixaTxt, nossaArquivo, estado,
    $amostraAntPorAsc.getOrDefault(asc),
    $amostraNovaPorAsc.getOrDefault(asc)].join("\t")
writeFile(paramStr(7), saida.join("\n") & "\n")

var resumo: seq[string]
resumo.add "candidatos_coleta=" & $coleta.len
var chaves: seq[string]
for k in porOrigemStatus.keys: chaves.add k
chaves.sort()
for k in chaves:
  resumo.add "coleta " & k & "=" & $porOrigemStatus[k]
resumo.add "medidas_ok=" & $medidasOk
resumo.add "duplicadas_hash_anterior=" & $dupHashAnt
resumo.add "novas_unicas_medidas=" & $novasUnicas.len
var origens: seq[string]
for k in porOrigemNovas.keys: origens.add k
origens.sort()
for k in origens:
  resumo.add "novas_unicas " & k & "=" & $porOrigemNovas[k]
resumo.add "novas_jogaveis_dps_positivo_spirit_corrigido=" &
           $jogaveisNovas
resumo.add "mapa_anterior acima=" & $acimaAnt & " empate=" &
           $empateAnt & " abaixo=" & $abaixoAnt
resumo.add "mapa_remediado acima=" & $acima & " empate=" & $empate &
           " abaixo=" & $abaixo & " sem_referencia=" & $semRef &
           " sem_campea_nossa=" & $semNossa
resumo.add "referencias_novas_que_mudaram_o_mapa=" & $mudancas.len
for m in mudancas: resumo.add "mudanca " & m
# top DPS das novas unicas
var ordenadas = novasUnicas
ordenadas.sort(proc(a, b: Table[string, string]): int =
  cmp(inteiro(b["dps_pad"]), inteiro(a["dps_pad"])))
resumo.add "top_novas:"
for i in 0 ..< min(10, ordenadas.len):
  let m = ordenadas[i]
  resumo.add "top " & $(i + 1) & " " & m["classe"] & "/" &
    m["ascendencia"] & " " & m["skill"] & " DPS " & m["dps_pad"] &
    " EHP " & m["ehp_pad"] & " SpiritCorrigido " &
    m["spirit_corrigido"] & " id=" & m["id"] & " origem=" &
    m["origem"]
writeFile(paramStr(8), resumo.join("\n") & "\n")
echo resumo.join("\n")
