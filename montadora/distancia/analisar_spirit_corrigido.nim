## Analisa a remedicao com a regua de Spirit corrigida
## (campanha: +100 menos nos de quest alocados, ver
## medir_distancia). Junta a medicao antiga da rodada de
## distancia com a remedicao nova, confere DPS/EHP inalterados,
## conta quantas builds viraram jogaveis (Spirit antigo < 0 e
## corrigido >= 0) e escreve o ranking jogavel atualizado.
##
## Uso:
##   analisar_spirit_corrigido teste
##   analisar_spirit_corrigido --antiga=<medicao.tsv> \
##     --nova=<dir com tsvs de remedicao> --out=<ranking.tsv>
import std/[os, strutils, tables, algorithm]

type Linha = object
  grupo, origem, id, classe, ascendencia, skill: string
  nivel, dps, ehp, spiritAntigo, spiritMedido: int
  spiritCorrigido, correcao, nosQuest: int
  ok: bool

proc lerMedicao(path: string, destino: var Table[string, seq[string]]) =
  for linha in readFile(path).splitLines():
    if linha.strip().len == 0 or linha.startsWith("grupo\t"): continue
    let c = linha.split('\t')
    if c.len >= 12: destino[c[0] & "/" & c[2]] = c

proc mediana(valores: seq[int]): int =
  if valores.len == 0: return 0
  var v = valores
  v.sort()
  v[v.len div 2]

proc analisar(args: Table[string, string]) =
  var antiga = initTable[string, seq[string]]()
  lerMedicao(args["antiga"], antiga)
  var nova = initTable[string, seq[string]]()
  if dirExists(args["nova"]):
    var arquivos: seq[string]
    for kind, path in walkDir(args["nova"]):
      if kind == pcFile and path.endsWith(".tsv"):
        arquivos.add path
    arquivos.sort()
    for path in arquivos: lerMedicao(path, nova)
  else:
    for path in args["nova"].split(','): lerMedicao(path, nova)

  var linhas: seq[Linha]
  var mudaramDpsEhp: seq[string]
  for chave, a in antiga:
    if chave notin nova: continue
    let n = nova[chave]
    var l: Linha
    l.grupo = n[0]; l.origem = n[1]; l.id = n[2]
    l.classe = n[4]; l.ascendencia = n[5]
    l.nivel = parseInt(n[6]); l.skill = n[7]
    l.ok = n[8] == "true"
    l.dps = parseInt(n[9]); l.ehp = parseInt(n[10])
    l.spiritAntigo = parseInt(a[11])
    l.spiritMedido = parseInt(n[11])
    l.spiritCorrigido = if n.len > 13 and n[13].len > 0:
                          parseInt(n[13]) else: l.spiritMedido
    l.correcao = if n.len > 14 and n[14].len > 0: parseInt(n[14])
                 else: 0
    l.nosQuest = if n.len > 15 and n[15].len > 0: parseInt(n[15])
                 else: 0
    if l.dps != parseInt(a[9]) or l.ehp != parseInt(a[10]):
      mudaramDpsEhp.add chave & " dps " & a[9] & "->" & $l.dps &
        " ehp " & a[10] & "->" & $l.ehp
    linhas.add l

  var novas, novasOk, viraram, jogaveisAntes, jogaveisDepois = 0
  var correcoes = initCountTable[int]()
  var falhas = 0
  for l in linhas:
    if not l.ok: inc falhas
    if l.grupo == "nova":
      inc novas
      if l.ok: inc novasOk
      correcoes.inc(l.correcao)
      if l.spiritAntigo >= 0: inc jogaveisAntes
      if l.spiritCorrigido >= 0: inc jogaveisDepois
      if l.spiritAntigo < 0 and l.spiritCorrigido >= 0: inc viraram

  # ranking jogavel: existentes (nova + referencia) com Spirit
  # corrigido >= 0, por DPS; nossas entram marcadas no grupo
  var ranking: seq[Linha]
  for l in linhas:
    if l.ok and l.spiritCorrigido >= 0: ranking.add l
  ranking.sort(proc(a, b: Linha): int = cmp(b.dps, a.dps))

  var saida = "posicao\tgrupo\torigem\tid\tclasse\tascendencia\t" &
    "nivel\tskill\tdps_pad\tehp_pad\tspirit_antigo\t" &
    "spirit_medido\tcorrecao_spirit\tnos_quest_spirit\t" &
    "spirit_corrigido\n"
  for i, l in ranking:
    saida.add [$(i + 1), l.grupo, l.origem, l.id, l.classe,
      l.ascendencia, $l.nivel, l.skill, $l.dps, $l.ehp,
      $l.spiritAntigo, $l.spiritMedido, $l.correcao, $l.nosQuest,
      $l.spiritCorrigido].join("\t") & "\n"
  writeFile(args["out"], saida)

  echo "remedidas=", linhas.len, " falhas=", falhas
  echo "novas=", novas, " novasOk=", novasOk
  echo "jogaveisAntes=", jogaveisAntes,
       " jogaveisDepois=", jogaveisDepois, " viraram=", viraram
  var chaves: seq[int]
  for k in correcoes.keys: chaves.add k
  chaves.sort()
  for k in chaves:
    echo "correcao ", k, ": ", correcoes[k], " builds novas"
  echo "dpsEhpMudaram=", mudaramDpsEhp.len
  for m in mudaramDpsEhp: echo "  mudou: ", m
  echo "rankingJogavel=", ranking.len, " out=", args["out"]
  for i, l in ranking:
    if i >= 10: break
    echo "top", i + 1, " ", l.grupo, " ", l.classe, "/",
      l.ascendencia, " ", l.skill, " dps=", l.dps, " ehp=", l.ehp,
      " spiritCorrigido=", l.spiritCorrigido,
      " (antigo ", l.spiritAntigo, ", correcao ", l.correcao, ")"

proc teste() =
  var n = 0
  template ok(cond: bool, nome: string) =
    inc n
    if not cond: echo "FALHOU ", nome; quit(1)
  ok(mediana(@[1, 3, 2]) == 2, "mediana")
  ok(mediana(@[]) == 0, "mediana vazia")
  var t = initTable[string, seq[string]]()
  let tmp = getTempDir() / "analisar_spirit_teste.tsv"
  writeFile(tmp, "grupo\torigem\tid\tarquivo\tclasse\tasc\t" &
    "nivel\tskill\tok\tdps\tehp\tspirit\terro\tcorrigido\t" &
    "correcao\tnos\n" &
    "nova\tfonte\tabc\tx.xml\tWitch\tBlood Mage\t92\t" &
    "Perfect Strike\ttrue\t100\t50\t-92\t\t8\t100\t0\n")
  lerMedicao(tmp, t)
  ok(t.len == 1 and t["nova/abc"][13] == "8", "lerMedicao chave")
  removeFile(tmp)
  echo "teste analisar_spirit_corrigido: ", n, "/", n, " ok"

when isMainModule:
  if paramCount() >= 1 and paramStr(1) == "teste":
    teste(); quit(0)
  var args = initTable[string, string]()
  for i in 1 .. paramCount():
    let p = paramStr(i)
    if p.startsWith("--") and '=' in p:
      let kv = p[2 .. ^1].split('=', 1)
      args[kv[0]] = kv[1]
  analisar(args)
