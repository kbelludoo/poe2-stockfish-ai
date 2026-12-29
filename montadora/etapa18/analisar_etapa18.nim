## Analisa campeas da etapa 18: arquivo.tsv (previsto) x medicao
## PoB nas duas reguas (original e padronizada). Gera tambem
## rotulos-pob.txt no dir de xmls (config original) para o
## codificador do dataset v20.
## Uso: analisar_etapa18 <rodada-final> <medicao1.tsv> [medicao2...]
import std/[os, strutils, tables, algorithm, math, strformat, sequtils]

let rodada = paramStr(1)
type Real = object
  okO, okP: bool
  dpsO, ehpO, dpsP, ehpP: float
  skill: string
var reais = initTable[string, Real]()
for a in 2 .. paramCount():
  for linha in readFile(paramStr(a)).splitLines():
    let c = linha.split('\t')
    if c.len < 13 or c[0] != "campea": continue
    reais[c[2]] = Real(okO: c[7] == "true", dpsO: parseFloat(c[8]),
      ehpO: parseFloat(c[9]), okP: c[10] == "true",
      dpsP: parseFloat(c[11]), ehpP: parseFloat(c[12]), skill: c[6])

type Camp = object
  grupo, perfil, ancora, xml: string
  dpsPred, ehpPred: float
  r: Real
var camps: seq[Camp]
let linhas = readFile(rodada / "arquivo.tsv").splitLines()
for i in 1 ..< linhas.len:
  if linhas[i].len == 0: continue
  let c = linhas[i].split('\t')
  if c.len < 15: continue
  var camp = Camp(grupo: c[0], perfil: c[4], ancora: c[6],
    dpsPred: parseFloat(c[8]), ehpPred: parseFloat(c[10]), xml: c[14])
  camp.r = reais.getOrDefault(camp.xml)
  camps.add camp

var okO, okP, zeroO = 0
var errD, errE, errAssD: seq[float]
var grupos = initTable[string, bool]()
for c in camps:
  grupos[c.grupo] = true
  if c.r.okO:
    inc okO
    if c.r.dpsO == 0: inc zeroO
    if c.r.dpsO > 0 and c.dpsPred > 0:
      errD.add abs(c.dpsPred - c.r.dpsO) / c.r.dpsO
      errAssD.add (c.dpsPred - c.r.dpsO) / c.r.dpsO
    if c.r.ehpO > 0 and c.ehpPred > 0:
      errE.add abs(c.ehpPred - c.r.ehpO) / c.r.ehpO
  if c.r.okP: inc okP
proc median(v: seq[float]): float =
  if v.len == 0: return -1
  var s = v.sorted; s[s.len div 2]
echo &"campeas={camps.len} ok_original={okO} ok_padronizada={okP} " &
     &"dps_zero={zeroO} grupos={grupos.len}"
echo &"erro_abs_mediano_dps={median(errD) * 100:.1f}% " &
     &"erro_assinado_mediano_dps={median(errAssD) * 100:.1f}% " &
     &"erro_abs_mediano_ehp={median(errE) * 100:.1f}%"

for perfil in ["dps", "tank", "facil"]:
  var doPerfil = camps.filterIt(it.perfil == perfil and it.r.okO)
  if doPerfil.len == 0: continue
  if perfil == "tank":
    doPerfil.sort(proc(a, b: Camp): int = cmp(b.r.ehpO, a.r.ehpO))
  else:
    doPerfil.sort(proc(a, b: Camp): int = cmp(b.r.dpsO, a.r.dpsO))
  let c = doPerfil[0]
  echo &"TOP {perfil}: {c.grupo} skill={c.r.skill} ancora={c.ancora} " &
       &"dps_orig={c.r.dpsO:.0f} ehp_orig={c.r.ehpO:.0f} " &
       &"dps_pad={c.r.dpsP:.0f} ehp_pad={c.r.ehpP:.0f} " &
       &"previsto={c.dpsPred:.0f}/{c.ehpPred:.0f} xml={c.xml}"
var porDpsPad = camps.filterIt(it.r.okP)
porDpsPad.sort(proc(a, b: Camp): int = cmp(b.r.dpsP, a.r.dpsP))
if porDpsPad.len > 0:
  let c = porDpsPad[0]
  echo &"TOP dps_padronizada: {c.grupo} skill={c.r.skill} " &
       &"ancora={c.ancora} dps_pad={c.r.dpsP:.0f} ehp_pad={c.r.ehpP:.0f} " &
       &"dps_orig={c.r.dpsO:.0f} xml={c.xml}"
var porEhp = camps.filterIt(it.r.okO)
porEhp.sort(proc(a, b: Camp): int = cmp(b.r.ehpO, a.r.ehpO))
if porEhp.len > 0:
  let c = porEhp[0]
  echo &"TOP ehp_original: {c.grupo} skill={c.r.skill} ancora={c.ancora} " &
       &"ehp_orig={c.r.ehpO:.0f} dps_orig={c.r.dpsO:.0f} xml={c.xml}"

# rotulos para o codificador (config original, como nas etapas)
var rot = ""
for c in camps:
  rot.add &"VALIDACAO arquivo={c.xml} ok={c.r.okO} " &
          &"dps={c.r.dpsO:.1f} ehp={c.r.ehpO:.1f}\n"
writeFile(rodada / "xmls" / "rotulos-pob.txt", rot)
echo "rotulos-pob.txt gravado em ", rodada / "xmls"
