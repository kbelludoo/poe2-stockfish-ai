## Exporta builds rotuladas pelo PoB2/simulador dos relatórios do
## poe2-stockfish-ai para um dataset binário da rede avaliadora.
##
## Uso:
##   nim c -d:release --mm:orc -o:export_builds_rotuladas \
##     colab/export_builds_rotuladas.nim
##   ./export_builds_rotuladas [repoRoot] [saida.bin]
##
## Formato BEVAL1 (little-endian nativo):
##   magic "BEVAL1", u32 versão, i32 n, i32 dim, i32 nHoldout
##   x: n*dim float32 | y: n*3 float32 | mask: n*3 float32
##   holdout: n uint8 (1 = holdout)
## y = [log1p(dps), log1p(ehp), sobrevivência/100]; mask=0 onde o
## relatório não traz o rótulo (nada é inventado).
## Vocabulário one-hot e nomes das features vão num JSON ao lado.
##
## Vazamento: maxHit*, scores, real*Dps, fidelity e afins ficam FORA
## das features. life/es/res/spirit entram porque o pedido manda, mas
## são saídas do cálculo do PoB — a rede v1 é avaliadora sobre stats
## já calculadas, não sobre a receita crua da build (limite declarado).

import std/[json, math, os, random, sets, strformat, strutils, tables]

type Sample = object
  source, cls, asc, skill: string
  dps, ehp, surv: float  ## -1 = ausente
  num: seq[float32]      ## features numéricas (NUM_NAMES)

const NUM_NAMES = [
  "level/100", "activeSup/5", "totalSup/5", "activeMinions/10",
  "log1p(life)/9", "log1p(es)/9", "log1p(armour)/10",
  "log1p(evasion)/10", "block/100", "fireRes/100", "coldRes/100",
  "lightRes/100", "chaosRes/100", "log1p(spirit)/7",
  "log1p(spiritUnreserved)/7", "log1p(custoEx)/9", "treePoints/130",
  "items/15", "uniques/10", "jewels/10", "runes/10", "auxSkills/10",
  "log1p(mana)/8", "castTime", "log1p(cooldown)/4", "moveSpeedMod",
  "chaosInoculation", "corpseDependent", "hasCorpseGen",
  "gemLevel/20", "stageLevel/100", "ablacaoSuporte", "ablacaoSlot",
  "temLifeEs", "temRes", "temCusto"]

proc gf(n: JsonNode, keys: varargs[string]): float =
  ## Primeiro campo numérico presente; -1 se nenhum.
  if n == nil or n.kind != JObject: return -1
  for k in keys:
    let v = n.getOrDefault(k)
    if v != nil and v.kind in {JInt, JFloat}: return v.getFloat()
  -1

proc gs(n: JsonNode, keys: varargs[string]): string =
  if n == nil or n.kind != JObject: return ""
  for k in keys:
    let v = n.getOrDefault(k)
    if v != nil and v.kind == JString and v.getStr().len > 0:
      return v.getStr()
  ""

proc arrLen(n: JsonNode, key: string): float =
  if n == nil or n.kind != JObject: return -1
  let v = n.getOrDefault(key)
  if v != nil and v.kind == JArray: return v.len.float
  -1

proc lg(v, scale: float): float32 =
  if v < 0: 0'f32 else: float32(ln(1.0 + v) / scale)

proc dv(v, scale: float): float32 =
  if v < 0: 0'f32 else: float32(v / scale)

proc flag(n: JsonNode, key: string): float32 =
  if n != nil and n.kind == JObject:
    let v = n.getOrDefault(key)
    if v != nil and v.kind == JBool and v.getBool(): return 1
  0

proc numerics(n: JsonNode, pob: JsonNode = nil): seq[float32] =
  ## n = objeto da build; pob = subobjeto com stats quando existe.
  let s = if pob != nil: pob else: n
  let life = gf(s, "life"); let es = gf(s, "es")
  let fire = gf(s, "fireRes")
  let custo = gf(n, "totalCostEx", "costEx", "costHintEx", "avgCostEx")
  var activeSup = gf(n, "activeSup", "activeSupports")
  if activeSup < 0: activeSup = arrLen(n, "activeSupportsPoB")
  if activeSup < 0: activeSup = arrLen(n, "activeSupports")
  var totalSup = gf(n, "totalSup", "totalSupports")
  if totalSup < 0: totalSup = arrLen(n, "supports")
  if totalSup < 0: totalSup = activeSup
  let items = arrLen(n, "items")
  let aux = max(arrLen(n, "auxSkills"), gf(s, "auxActiveCount"))
  result = @[
    dv(gf(n, "level"), 100), dv(activeSup, 5), dv(totalSup, 5),
    dv(gf(n, "activeMinions", "mainSkillCount"), 10),
    lg(life, 9), lg(es, 9), lg(gf(s, "armour"), 10),
    lg(gf(s, "evasion"), 10), dv(gf(s, "blockChance"), 100),
    dv(fire, 100), dv(gf(s, "coldRes"), 100), dv(gf(s, "lightRes"), 100),
    dv(gf(s, "chaosRes"), 100), lg(gf(s, "spirit", "spiritTotal"), 7),
    lg(gf(s, "spiritUnreserved"), 7), lg(custo, 9),
    dv(gf(n, "treePoints", "treeNodesCount", "treeNodesTotal",
          "pobPassivePointsUsed"), 130),
    dv(items, 15),
    dv(gf(n, "totalUniquesCount", "liveUniquePricedCount"), 10),
    dv(gf(n, "jewelsCount", "uniqueJewelsEquipped"), 10),
    dv(max(gf(n, "runesCount"), arrLen(n, "appliedRunes")), 10),
    dv(aux, 10), lg(gf(s, "mana"), 8),
    dv(gf(s, "castTime"), 1), lg(gf(s, "cooldown"), 4),
    dv(gf(s, "moveSpeedMod"), 1),
    flag(s, "chaosInoculation"), flag(s, "corpseDependent"),
    flag(s, "hasCorpseGen"),
    dv(gf(n, "gemLevel"), 20), dv(gf(n, "stageLevel"), 100),
    0'f32, 0'f32,
    (if life >= 0 or es >= 0: 1'f32 else: 0'f32),
    (if fire >= 0: 1'f32 else: 0'f32),
    (if custo >= 0: 1'f32 else: 0'f32)]
  doAssert result.len == NUM_NAMES.len

var samples: seq[Sample]
var perSource = initCountTable[string]()

proc add(source, cls, asc, skill: string, dps, ehp, surv: float,
         num: seq[float32]) =
  # classe pode faltar em alguns relatórios (finalistas): one-hot fica
  # zerado em vez de inventar a classe a partir da ascendência.
  if dps <= 0 or skill.len == 0: return
  samples.add Sample(source: source, cls: cls, asc: asc, skill: skill,
                     dps: dps, ehp: ehp, surv: surv, num: num)
  perSource.inc source

proc loadJson(path: string): JsonNode =
  if fileExists(path): parseJson(readFile(path)) else: nil

proc main() =
  let repo = if paramCount() >= 1: paramStr(1)
             else: getHomeDir() / "workspace/poe2-stockfish-ai"
  let outPath = if paramCount() >= 2: paramStr(2)
                else: "builds-rotuladas.bin"

  # champions_report: 6 campeões + 4 combos multi-skill
  let champ = loadJson(repo / "builds/champions_report.json")
  if champ != nil:
    for c in champ.getOrDefault("champions"):
      add("champions", gs(c, "className"), gs(c, "ascendClassName"),
          gs(c, "mainSkill"), gf(c, "effectiveDps"), gf(c, "totalEhp"),
          -1, numerics(c))
    for c in champ.getOrDefault("multiSkillComboStats"):
      add("multiSkillCombo", gs(c, "className"), gs(c, "ascName"),
          gs(c, "mainSkill"), gf(c, "dps"), gf(c, "ehp"), -1, numerics(c))

  # gameplay_audit: 18 builds com stats PoB + sobrevivência do simulador
  let audit = loadJson(repo / "builds/gameplay_audit.json")
  if audit != nil:
    for b in audit.getOrDefault("builds"):
      let pob = b.getOrDefault("pob")
      let gp = b.getOrDefault("gameplay")
      add("gameplay_audit", gs(b, "className"), gs(b, "ascName"),
          gs(b, "mainSkill"), gf(pob, "dps"), -1,
          gf(gp, "bossSurvivalPct"), numerics(b, pob))

  # ai_created: campeã + finalistas + top explorado
  let ai = loadJson(repo / "builds/ai_created_gameplay_report.json")
  if ai != nil:
    let c = ai.getOrDefault("champion")
    if c != nil:
      let pob = c.getOrDefault("pob")
      let gp = c.getOrDefault("gameplay")
      add("ai_champion", gs(c, "className"), gs(c, "ascName"),
          gs(c, "mainSkill"), gf(pob, "dps"), -1,
          gf(gp, "bossSurvivalPct"), numerics(c, pob))
    for f in ai.getOrDefault("finalists"):
      add("ai_finalists", gs(f, "className"), gs(f, "ascName"),
          gs(f, "mainSkill"), gf(f, "pobDps"), -1,
          gf(f, "bossSurvivalPct"), numerics(f))
    for f in ai.getOrDefault("topExplored"):
      add("ai_topExplored", gs(f, "className"), gs(f, "ascName"),
          gs(f, "mainSkill"), gf(f, "pobDps"), -1,
          gf(f, "bossSurvivalPct"), numerics(f))

  # leveling: ranking de arquétipos (lv40) + estágios detalhados
  let lev = loadJson(repo / "builds/leveling_0_40_report.json")
  if lev != nil:
    for r in lev.getOrDefault("archetypesRanking"):
      var num = numerics(r)
      num[0] = 0.40  # level 40
      add("leveling_ranking", gs(r, "className"), gs(r, "ascName"),
          gs(r, "mainSkill"), gf(r, "lv40Dps"), -1, gf(r, "lv40Surv"), num)
    for st in lev.getOrDefault("stages"):
      var num = numerics(st)
      add("leveling_stages", gs(st, "className"), gs(st, "ascName"),
          gs(st, "mainSkill"), gf(st, "pobDps"), -1,
          gf(st, "bossSurvivalPct"), num)

  # leveling twink: ranking + estágios twink e referência
  let tw = loadJson(repo / "builds/leveling_twink_report.json")
  if tw != nil:
    for r in tw.getOrDefault("twinkRanking"):
      var num = numerics(r)
      num[0] = 0.40
      add("twink_ranking", gs(r, "className"), gs(r, "ascName"),
          gs(r, "mainSkill"), gf(r, "lv40Dps"), -1, gf(r, "lv40Surv"), num)
    for owner in ["aiTwinkChampion", "rakinReference"]:
      let o = tw.getOrDefault(owner)
      if o == nil: continue
      for st in o.getOrDefault("stages"):
        var num = numerics(st)
        if num[0] == 0: num[0] = dv(gf(st, "stageLevel"), 100)
        add("twink_stages", gs(o, "className"), gs(o, "ascName"),
            gs(st, "mainSkill"), gf(st, "pobDps"), -1,
            gf(st, "bossSurvivalPct"), num)

  # build_study: 12 estudadas + ablações de suporte/slot (variantes
  # rotuladas pelo PoB: dps/ehp derivados da perda % sobre a base)
  let study = loadJson(repo / "data/build_study.json")
  if study != nil:
    for b in study.getOrDefault("studiedBuilds"):
      let baseNum = numerics(b)
      add("build_study", gs(b, "className"), gs(b, "ascendClassName"),
          gs(b, "mainSkill"), gf(b, "effectiveDps"), gf(b, "totalEhp"),
          -1, baseNum)
      for ab in b.getOrDefault("supportAblations"):
        var num = baseNum
        num[1] = max(0'f32, num[1] - 0.2'f32)  # um suporte ativo a menos
        num[31] = 1
        add("ablacao_suporte", gs(b, "className"),
            gs(b, "ascendClassName"), gs(b, "mainSkill"),
            gf(ab, "ablatedDps"), -1, -1, num)
      for ab in b.getOrDefault("slotAblations"):
        var num = baseNum
        num[32] = 1
        let dpsLoss = gf(ab, "dpsLossPct")
        let ehpLoss = gf(ab, "ehpLossPct")
        if dpsLoss < 0: continue
        add("ablacao_slot", gs(b, "className"), gs(b, "ascendClassName"),
            gs(b, "mainSkill"),
            gf(b, "effectiveDps") * (1 - dpsLoss / 100),
            if ehpLoss >= 0: gf(b, "totalEhp") * (1 - ehpLoss / 100)
            else: -1,
            -1, num)

  # Dedupe: mesma build aparece em vários relatórios (campeões x audit).
  # Chave classe|asc|skill|dps arredondado; fica a 1ª (mais completa
  # costuma vir antes: champions antes de audit).
  var seen = initHashSet[string]()
  var dedup: seq[Sample]
  var dropped = 0
  for s in samples:
    let key = s.cls & "|" & s.asc & "|" & s.skill & "|" &
              $int(s.dps + 0.5) & "|" & s.num[31].int.`$` & s.num[32].int.`$`
    if key in seen: inc dropped; continue
    seen.incl key
    dedup.add s
  samples = dedup

  # Vocabulário one-hot (ordenado p/ determinismo)
  var classes, ascs, skills: seq[string]
  for s in samples:
    if s.cls.len > 0 and s.cls notin classes: classes.add s.cls
    if s.asc.len > 0 and s.asc notin ascs: ascs.add s.asc
    if s.skill notin skills: skills.add s.skill
  proc sortStr(a: var seq[string]) =
    for i in 1 ..< a.len:
      var j = i
      while j > 0 and a[j - 1] > a[j]: swap(a[j - 1], a[j]); dec j
  sortStr(classes); sortStr(ascs); sortStr(skills)
  let dim = classes.len + ascs.len + skills.len + NUM_NAMES.len

  # Split holdout 15% seed fixa, embaralhando índices
  var idx = newSeq[int](samples.len)
  for i in 0 ..< idx.len: idx[i] = i
  var rng = initRand(20261227)
  rng.shuffle(idx)
  let nHold = max(1, int(samples.len.float * 0.15))
  var isHold = newSeq[uint8](samples.len)
  for k in 0 ..< nHold: isHold[idx[k]] = 1

  var buf = "BEVAL1"
  proc putI32(v: int32) =
    var x = v
    let start = buf.len
    buf.setLen(start + 4)
    copyMem(addr buf[start], addr x, 4)
  proc putF32(v: float32) =
    var x = v
    let start = buf.len
    buf.setLen(start + 4)
    copyMem(addr buf[start], addr x, 4)
  putI32(1); putI32(samples.len.int32); putI32(dim.int32)
  putI32(nHold.int32)
  for s in samples:
    var row = newSeq[float32](dim)
    let ci = classes.find(s.cls)
    if ci >= 0: row[ci] = 1
    let ai2 = ascs.find(s.asc)
    if ai2 >= 0: row[classes.len + ai2] = 1
    row[classes.len + ascs.len + skills.find(s.skill)] = 1
    let off = classes.len + ascs.len + skills.len
    for i, v in s.num: row[off + i] = v
    for v in row: putF32(v)
  var nEhp, nSurv = 0
  for s in samples:
    putF32(float32(ln(1 + s.dps)))
    putF32(if s.ehp > 0: float32(ln(1 + s.ehp)) else: 0'f32)
    putF32(if s.surv >= 0: float32(s.surv / 100) else: 0'f32)
    if s.ehp > 0: inc nEhp
    if s.surv >= 0: inc nSurv
  for s in samples:
    putF32(1)
    putF32(if s.ehp > 0: 1'f32 else: 0'f32)
    putF32(if s.surv >= 0: 1'f32 else: 0'f32)
  for h in isHold: buf.add char(h)
  writeFile(outPath, buf)

  let vocab = %*{"classes": classes, "ascendencias": ascs,
                 "skills": skills, "numericas": @NUM_NAMES, "dim": dim,
                 "n": samples.len, "nHoldout": nHold}
  writeFile(outPath.changeFileExt("vocab.json"), vocab.pretty)

  echo &"amostras brutas por fonte:"
  for src, cnt in perSource: echo &"  {src}: {cnt}"
  echo &"duplicadas removidas: {dropped}"
  echo &"total: {samples.len} amostras, dim={dim} " &
       &"(classes={classes.len} asc={ascs.len} skills={skills.len} " &
       &"num={NUM_NAMES.len})"
  echo &"com EHP: {nEhp}, com sobrevivência: {nSurv}, " &
       &"holdout: {nHold}, treino: {samples.len - nHold}"
  if samples.len < 500:
    echo &"AVISO: {samples.len} < 500 amostras (alvo do pedido) — " &
         "dataset gerado mesmo assim; falta vem da busca profunda."
  for i in 0 ..< min(5, samples.len):
    let s = samples[i]
    echo &"  amostra[{i}] {s.source} {s.cls}/{s.asc} {s.skill} " &
         &"dps={s.dps:.0f} ehp={s.ehp:.0f} surv={s.surv:.0f}"
  echo &"gravado: {outPath} ({buf.len} bytes) + vocab json"

main()
