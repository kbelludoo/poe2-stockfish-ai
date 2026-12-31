## Analise da rodada distancia-builds-existentes: ranking por DPS,
## por EHP, fronteira dano+defesa (Pareto) e distancias percentuais
## entre as melhores existentes medidas e as nossas referencias.
## Numero so vem do TSV de medicao (PoB2, regua honesta); build com
## ok=false fica fora do ranking e e contada como falha.
##
## Uso: analisar_distancia <medicao.tsv> <analise.txt>
##      analisar_distancia teste
import std/[os, strutils, algorithm, tables, math, sequtils]

type Build = object
  grupo, origem, id, arquivo, classe, asc, skill, erro: string
  nivel, dps, ehp, spirit: int
  ok: bool

proc pct(a, b: int): string =
  ## a em relacao a b, percentual com 1 casa, com sinal.
  if b == 0: return "n/a"
  let v = (a.float - b.float) / b.float * 100.0
  (if v >= 0: "+" else: "") & v.formatFloat(ffDecimal, 1) & "%"

proc fronteira(bs: seq[Build]): seq[Build] =
  ## Nao-dominadas: nenhuma outra tem DPS >= e EHP >= com um maior.
  for b in bs:
    if not b.ok or b.dps <= 0: continue
    var dominada = false
    for o in bs:
      if o.id == b.id and o.grupo == b.grupo: continue
      if o.ok and o.dps >= b.dps and o.ehp >= b.ehp and
         (o.dps > b.dps or o.ehp > b.ehp):
        dominada = true; break
    if not dominada: result.add b
  result.sort(proc (x, y: Build): int = cmp(y.dps, x.dps))

proc mediana(v: seq[int]): int =
  if v.len == 0: return 0
  var s = v; s.sort()
  s[s.len div 2]

proc fmt(n: int): string =
  ## 2457864 -> 2.457.864
  let s = $abs(n)
  var partes: seq[string]
  var i = s.len
  while i > 0:
    partes.add s[max(0, i - 3) ..< i]
    i -= 3
  partes.reverse()
  (if n < 0: "-" else: "") & partes.join(".")

proc linha(b: Build): string =
  b.classe & "/" & b.asc & " " & b.skill & " nv" & $b.nivel &
  " DPS " & fmt(b.dps) & " EHP " & fmt(b.ehp) &
  " Spirit " & $b.spirit & " [" & b.grupo & "/" & b.origem &
  " id=" & b.id & "]"

proc teste() =
  var n = 0
  template ok(cond: bool, nome: string) =
    inc n
    if not cond: echo "FALHOU ", nome; quit(1)
  ok(pct(110, 100) == "+10.0%", "pct positivo")
  ok(pct(90, 100) == "-10.0%", "pct negativo")
  ok(pct(5, 0) == "n/a", "pct zero")
  ok(fmt(2457864) == "2.457.864", "fmt milhoes")
  ok(fmt(21835) == "21.835", "fmt mil")
  ok(fmt(-136) == "-136", "fmt negativo")
  ok(mediana(@[3, 1, 2]) == 2, "mediana")
  let bs = @[
    Build(id: "a", grupo: "nova", ok: true, dps: 100, ehp: 10),
    Build(id: "b", grupo: "nova", ok: true, dps: 90, ehp: 50),
    Build(id: "c", grupo: "nova", ok: true, dps: 80, ehp: 40),
    Build(id: "d", grupo: "nova", ok: false, dps: 999, ehp: 999),
    Build(id: "e", grupo: "nova", ok: true, dps: 0, ehp: 999)]
  let f = fronteira(bs)
  ok(f.len == 2 and f[0].id == "a" and f[1].id == "b", "fronteira pareto")
  echo "teste analisar_distancia: ", n, "/", n, " ok"

if paramCount() >= 1 and paramStr(1) == "teste":
  teste(); quit(0)
if paramCount() < 2:
  echo "uso: analisar_distancia <medicao.tsv> <analise.txt>"; quit(1)

var builds: seq[Build]
for linhaTxt in readFile(paramStr(1)).splitLines():
  if linhaTxt.strip().len == 0 or linhaTxt.startsWith("grupo\t"): continue
  let p = linhaTxt.split('\t')
  if p.len < 13: continue
  builds.add Build(grupo: p[0], origem: p[1], id: p[2], arquivo: p[3],
    classe: p[4], asc: p[5], nivel: parseInt(p[6]), skill: p[7],
    ok: p[8] == "true", dps: parseInt(p[9]), ehp: parseInt(p[10]),
    spirit: parseInt(p[11]), erro: p[12])

var outTxt: seq[string]
proc add(s = "") = outTxt.add s

# contagens
var porGrupo = initCountTable[string]()
var porOrigemOk = initCountTable[string]()
var falhas, dpsZero = 0
for b in builds:
  porGrupo.inc b.grupo
  if b.ok:
    porOrigemOk.inc b.grupo & "/" & b.origem
    if b.dps == 0: inc dpsZero
  else: inc falhas
add("== Contagens da medicao ==")
add("linhas=" & $builds.len & " falhas=" & $falhas &
    " dps_zero_ok=" & $dpsZero)
for g, c in porGrupo: add("grupo " & g & "=" & $c)
for o, c in porOrigemOk: add("medidas_ok " & o & "=" & $c)
for b in builds:
  if not b.ok:
    add("FALHA " & b.grupo & "/" & b.origem & " id=" & b.id &
        " arquivo=" & b.arquivo & " motivo=" & b.erro)
add()

let novas = builds.filterIt(it.grupo == "nova" and it.ok)
let existentes = builds.filterIt(
  (it.grupo == "nova" or it.grupo == "referencia_existente") and it.ok)
let nossas = builds.filterIt(it.grupo == "nossa" and it.ok)

proc top(titulo: string, bs: seq[Build], chave: proc (b: Build): int,
         limite = 10) =
  var s = bs
  s.sort(proc (x, y: Build): int = cmp(chave(y), chave(x)))
  add("== " & titulo & " ==")
  for i, b in s:
    if i >= limite: break
    add($(i + 1) & ". " & linha(b))
  add()

top("Top DPS das existentes novas", novas, proc (b: Build): int = b.dps)
top("Top EHP das existentes novas", novas, proc (b: Build): int = b.ehp)
top("Top DPS existentes (novas + referencias ja medidas)", existentes,
    proc (b: Build): int = b.dps)
top("Top EHP existentes (novas + referencias ja medidas)", existentes,
    proc (b: Build): int = b.ehp)

add("== Fronteira dano+defesa das existentes (novas + referencias) ==")
let fr = fronteira(existentes)
for b in fr: add("- " & linha(b))
add()
add("== Nossas referencias remedidas na mesma rodada ==")
for b in nossas: add("- " & linha(b))
add()

# medianas das novas
var dpsNovas, ehpNovas: seq[int]
for b in novas:
  if b.dps > 0: dpsNovas.add b.dps
  ehpNovas.add b.ehp
add("== Existente nova tipica (mediana, ok) ==")
add("mediana DPS (dps>0)=" & fmt(mediana(dpsNovas)) &
    " mediana EHP=" & fmt(mediana(ehpNovas)) &
    " n=" & $novas.len)
add("acima de 1M DPS=" & $novas.filterIt(it.dps >= 1_000_000).len &
    " acima de 100k DPS=" & $novas.filterIt(it.dps >= 100_000).len &
    " Spirit negativo=" & $novas.filterIt(it.spirit < 0).len)
add()

# distancias: melhor existente por DPS e pela fronteira vs nossas
if existentes.len > 0 and nossas.len > 0:
  var melhorDps = existentes[0]
  var melhorEhp = existentes[0]
  for b in existentes:
    if b.dps > melhorDps.dps: melhorDps = b
    if b.ehp > melhorEhp.ehp: melhorEhp = b
  add("== Distancias (percentual com 1 casa) ==")
  add("melhor existente DPS: " & linha(melhorDps))
  add("melhor existente EHP: " & linha(melhorEhp))
  for nossa in nossas:
    add("nossa " & linha(nossa))
    add("  DPS vs melhor existente: " & pct(nossa.dps, melhorDps.dps) &
        " | EHP vs essa mesma build: " & pct(nossa.ehp, melhorDps.ehp))
    add("  EHP vs melhor existente EHP: " & pct(nossa.ehp, melhorEhp.ehp) &
        " | DPS vs essa mesma build: " & pct(nossa.dps, melhorEhp.dps))
    var dominam = 0
    for b in fr:
      if b.dps >= nossa.dps and b.ehp >= nossa.ehp and
         (b.dps > nossa.dps or b.ehp > nossa.ehp):
        inc dominam
        add("  dominada na fronteira por: " & linha(b) &
            " (DPS " & pct(nossa.dps, b.dps) &
            ", EHP " & pct(nossa.ehp, b.ehp) & ")")
    if dominam == 0:
      add("  nenhuma existente da fronteira domina esta build " &
          "(dano e defesa juntos)")

writeFile(paramStr(2), outTxt.join("\n") & "\n")
echo outTxt.join("\n")
