## Mapa de distancia por ascendencia da montadora.
##
## Desenho declarado antes de montar a tabela:
## - Catalogo: classes e ascendencias dos dados do PoB2
##   (TreeData/1_0/tree.json), 1 linha por ascendencia.
## - Referencia existente: melhor build existente jogavel
##   (Spirit corrigido >= 0) da mesma ascendencia no ranking
##   da rodada da regua corrigida; sem referencia jogavel, a
##   linha declara sem_referencia, sem comparacao inventada.
## - Campea nossa: melhor candidata validada no PoB2 com
##   Spirit corrigido >= 0 nos arquivos campeas-<slug>.tsv
##   da evolucao por ascendencia (descendente de semente
##   declarada, nunca copia da existente).
## - Distancia = (dps_nossa / dps_existente - 1) * 100, em
##   percentual com 1 casa decimal, so quando os dois lados
##   existem e a referencia tem DPS > 0.
## - Resumo: acima (>= 0%), perto (dentro de 10% abaixo),
##   longe (mais de 10% abaixo), em contagens inteiras.
##
## Uso:
##   mapa_ascendencias teste
##   mapa_ascendencias --tree=<tree.json> \
##     --ranking=<ranking-jogavel-spirit-corrigido.tsv> \
##     --campeas-dir=<dir com campeas-<slug>.tsv> \
##     --out=<tabela.tsv>
import std/[os, strutils, tables, json, algorithm]

proc slug(s: string): string =
  result = ""
  var ultimoTraco = true
  for ch in s.toLowerAscii:
    if ch in {'a'..'z', '0'..'9'}:
      result.add ch
      ultimoTraco = false
    elif not ultimoTraco:
      result.add '-'
      ultimoTraco = true
  result = result.strip(chars = {'-'})

proc distanciaPct(nossa, existente: float): float =
  (nossa / existente - 1.0) * 100.0

proc faixa(dist: float): string =
  if dist == 0: "empate"
  elif dist > 0: "acima"
  elif dist >= -10.0: "perto"
  else: "longe"

type
  Asc = object
    classe, nome: string
  Ref = object
    id, skill: string
    dps, ehp, spirit: int
  Camp = object
    id, skill, arquivo, semente: string
    geracao, dps, ehp, spirit: int

proc catalogo(treePath: string): seq[Asc] =
  let t = parseJson(readFile(treePath))
  for c in t["classes"]:
    for a in c["ascendancies"]:
      result.add Asc(classe: c["name"].getStr,
                     nome: a["name"].getStr)

proc referencias(rankingPath: string): Table[string, Ref] =
  result = initTable[string, Ref]()
  let linhas = readFile(rankingPath).splitLines()
  let cab = linhas[0].split('\t')
  var idx = initTable[string, int]()
  for i, nome in cab: idx[nome] = i
  for linha in linhas[1 .. ^1]:
    if linha.strip.len == 0: continue
    let c = linha.split('\t')
    if c[idx["grupo"]] != "nova": continue
    let asc = c[idx["ascendencia"]]
    if asc == "None" or asc.len == 0: continue
    let dps = parseInt(c[idx["dps_pad"]])
    if dps <= 0: continue
    if asc notin result or dps > result[asc].dps:
      result[asc] = Ref(id: c[idx["id"]],
                        skill: c[idx["skill"]], dps: dps,
                        ehp: parseInt(c[idx["ehp_pad"]]),
                        spirit: parseInt(
                          c[idx["spirit_corrigido"]]))

proc campea(dir, ascNome: string): tuple[tem: bool, camp: Camp] =
  let path = dir / ("campeas-" & slug(ascNome) & ".tsv")
  if not fileExists(path): return (false, Camp())
  let linhas = readFile(path).splitLines()
  if linhas.len < 2: return (false, Camp())
  let cab = linhas[0].split('\t')
  var idx = initTable[string, int]()
  for i, nome in cab: idx[nome] = i
  var melhor: Camp
  var tem = false
  for linha in linhas[1 .. ^1]:
    if linha.strip.len == 0: continue
    let c = linha.split('\t')
    let spirit = parseInt(c[idx["spirit_corrigido"]])
    if spirit < 0: continue
    let dps = parseInt(c[idx["dps_pad"]])
    if dps <= 0: continue
    if not tem or dps > melhor.dps:
      tem = true
      melhor = Camp(id: c[idx["id"]], skill: c[idx["skill"]],
                    arquivo: c[idx["arquivo"]],
                    semente: c[idx["semente"]],
                    geracao: parseInt(c[idx["geracao"]]),
                    dps: dps,
                    ehp: parseInt(c[idx["ehp_pad"]]),
                    spirit: spirit)
  (tem, melhor)

proc montar(treePath, rankingPath, campeasDir,
            outPath: string) =
  let cat = catalogo(treePath)
  let refs = referencias(rankingPath)
  var saida = "classe\tascendencia\tref_id\tref_skill\t" &
    "ref_dps\tref_ehp\tref_spirit_corrigido\tnossa_id\t" &
    "nossa_skill\tnossa_dps\tnossa_ehp\t" &
    "nossa_spirit_corrigido\tdistancia_pct\tfaixa\t" &
    "nossa_arquivo\testado\n"
  var comCamp, comRef, comparaveis = 0
  var acima, empate, perto, longe = 0
  for a in cat:
    let temRef = a.nome in refs
    let (temCamp, camp) = campea(campeasDir, a.nome)
    if temRef: inc comRef
    if temCamp: inc comCamp
    var distTxt, faixaTxt, estado: string
    if temRef and temCamp and refs[a.nome].dps > 0:
      inc comparaveis
      let d = distanciaPct(camp.dps.float,
                           refs[a.nome].dps.float)
      distTxt = d.formatFloat(ffDecimal, 1)
      faixaTxt = faixa(d)
      estado = "comparavel"
      case faixaTxt
      of "acima": inc acima
      of "empate": inc empate
      of "perto": inc perto
      else: inc longe
    elif temRef and temCamp:
      # referencia com DPS 0 na regua: distancia indefinida
      estado = "referencia_sem_dps_na_regua"
    elif temCamp and not temRef:
      estado = "sem_referencia"
    elif temRef and not temCamp:
      estado = "nao_entregue"
    else:
      estado = "sem_referencia_e_nao_entregue"
    let r = if temRef: refs[a.nome] else: Ref()
    saida.add [a.classe, a.nome,
      if temRef: r.id else: "",
      if temRef: r.skill else: "",
      if temRef: $r.dps else: "",
      if temRef: $r.ehp else: "",
      if temRef: $r.spirit else: "",
      if temCamp: camp.id else: "",
      if temCamp: camp.skill else: "",
      if temCamp: $camp.dps else: "",
      if temCamp: $camp.ehp else: "",
      if temCamp: $camp.spirit else: "",
      distTxt, faixaTxt,
      if temCamp: camp.arquivo else: "",
      estado].join("\t") & "\n"
  writeFile(outPath, saida)
  echo "catalogo=", cat.len, " com_campea=", comCamp,
       " com_referencia=", comRef, " comparaveis=",
       comparaveis, " acima=", acima, " empate=", empate,
       " perto=", perto,
       " longe=", longe, " out=", outPath

proc teste() =
  var n = 0
  template ok(cond: bool, nome: string) =
    inc n
    if not cond: echo "FALHOU ", nome; quit(1)
  ok(slug("Spirit Walker") == "spirit-walker", "slug espaco")
  ok(slug("Acolyte of Chayula") == "acolyte-of-chayula",
     "slug longo")
  ok(slug("Gemling Legionnaire") == "gemling-legionnaire",
     "slug gemling")
  ok(abs(distanciaPct(110.0, 100.0) - 10.0) < 0.001,
     "distancia +10")
  ok(abs(distanciaPct(90.0, 100.0) + 10.0) < 0.001,
     "distancia -10")
  ok(faixa(0.0) == "empate", "faixa zero empate")
  ok(faixa(0.1) == "acima", "faixa positivo acima")
  ok(faixa(-10.0) == "perto", "faixa -10 perto")
  ok(faixa(-10.1) == "longe", "faixa -10.1 longe")
  echo "teste mapa_ascendencias: ", n, "/", n, " ok"

if paramCount() >= 1 and paramStr(1) == "teste":
  teste(); quit(0)
var args = initTable[string, string]()
for i in 1 .. paramCount():
  let p = paramStr(i)
  if p.startsWith("--") and '=' in p:
    let pos = p.find('=')
    args[p[2 ..< pos]] = p[pos + 1 .. ^1]
montar(args["tree"], args["ranking"], args["campeas-dir"],
       args["out"])
