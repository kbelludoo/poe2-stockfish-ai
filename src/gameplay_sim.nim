## Simulador de Gameplay Real PoE 2 (Nim 2.4+, --mm:orc, zero deps externas, 0% GPU, 0 GGG).
## Fecha a lacuna entre "papel do PoB2" e "combate real" usando o motor CalcOffence/CalcDefence
## do PoB2 v0.27.0 headless acoplado a um simulador tick-a-tick (dt = 0.10 s) de Mapa T15
## e Boss Pinnacle T4 (Monte Carlo deterministico N=200).
##
## Uso CLI:
##   gameplay_sim.exe --repo-root . --audit-all --optimize --out builds
##   gameplay_sim.exe --repo-root . --build builds/best_overall.xml
##   gameplay_sim.exe --repo-root . --audit-all --calibrate-log path/to/Client.txt

import std/[os, strutils, json, math, algorithm, monotimes, times, tables]
import pob_lua_host, pob_build_xml

type
  GameplayProfile* = object
    name*: string
    sourcePath*: string          # caminho relativo ao repoRoot (sem vazar caminhos absolutos)
    className*: string
    ascName*: string
    mainSkill*: string
    dpsSource*: string
    pobDps*: float
    averageHit*: float
    speed*: float
    cooldown*: float
    cooldownOrigin*: string      # "PoB2" | "regra PoE2 1.0" | "nenhum"
    castTime*: float
    mana*: float
    manaUnreserved*: float
    manaCost*: float
    lifeCost*: float
    manaRegen*: float
    manaLeechRate*: float
    spirit*: float
    spiritUnreserved*: float
    life*: float
    es*: float
    armour*: float
    evasion*: float
    evadeChance*: float
    blockChance*: float
    physDmgReduction*: float
    fireRes*: float
    coldRes*: float
    lightRes*: float
    chaosRes*: float
    chaosInoculation*: bool
    maxHitPhys*: float
    maxHitFire*: float
    maxHitCold*: float
    maxHitLight*: float
    maxHitChaos*: float
    lifeRegen*: float
    lifeLeechRate*: float
    esRecharge*: float
    esRechargeDelay*: float
    esRegen*: float
    moveSpeedMod*: float
    aoeRadius*: float
    projectileCount*: float
    activeMinions*: float
    minionLife*: float
    auxActiveCount*: int
    auxSkills*: seq[string]
    skillTags*: seq[string]
    isMinion*: bool
    isDot*: bool
    isMelee*: bool
    isSlam*: bool
    isRanged*: bool
    isAoe*: bool
    isTotem*: bool
    isChannel*: bool
    corpseDependent*: bool
    hasCorpseGen*: bool
    hasGrimFeast*: bool
    hasGhostDance*: bool
    hasPainOffering*: bool
    hasBlink*: bool
    valid*: bool
    treeConnected*: bool

  GameplayGap* = object
    code*: string
    severity*: string            # "CRITICAL" | "HIGH" | "MEDIUM"
    detailPt*: string
    fixPt*: string

  GameplaySimResult* = object
    # Mapa T15 Juiced
    mapClearSec*: float
    realMapDps*: float
    oomMapPct*: float
    mapSurvivalPct*: float
    # Boss Pinnacle T4 (Monte Carlo N runs)
    runs*: int
    realBossDps*: float
    pobFidelityPct*: float
    bossTtkSec*: float
    bossSurvivalPct*: float
    oneShotPct*: float
    oomBossPct*: float
    recoverySec*: float
    uptimePct*: float
    # Ranking & diagnostico
    gameplayEaseScore*: float
    gameplayRealScore*: float
    gaps*: seq[GameplayGap]
    verdictPt*: string

  CampaignSimResult* = object
    stageLevel*: int
    bossName*: string
    realBossDps*: float
    pobFidelityPct*: float
    bossTtkSec*: float
    zoneClearSec*: float
    bossSurvivalPct*: float
    oneShotPct*: float
    oomPct*: float
    easeScore*: float
    stageScore*: float
    speedrunScore*: float
    geyserPulseAvg*: float
    geyserSustainedMult*: float
    campFireRes*: float
    campColdRes*: float
    campLightRes*: float
    simRuns*: int
    verdictPt*: string

  ClientLogSummary* = object
    found*: bool
    sampleBytes*: int
    zonesVisited*: int
    deathsCount*: int
    bossKillsOrEvents*: int
    avgZoneSec*: float
    recentZones*: seq[string]

  BuildAuditEntry* = object
    profile*: GameplayProfile
    sim*: GameplaySimResult
    xml*: string
    exportCode*: string
    appliedAnoint*: string
    costHintEx*: float

  RngState = object
    s: uint64

proc initRng(seed: uint64): RngState =
  RngState(s: if seed == 0'u64: 0x9E3779B97F4A7C15'u64 else: seed)

proc nextU64(r: var RngState): uint64 {.inline.} =
  var x = r.s
  x = x xor (x shl 13)
  x = x xor (x shr 7)
  x = x xor (x shl 17)
  r.s = x
  x

proc nextFloat(r: var RngState): float {.inline.} =
  float(r.nextU64() and 0xFFFFFF'u64) / float(0x1000000'u64)

proc clampF(v, lo, hi: float): float {.inline.} =
  if v < lo: lo elif v > hi: hi else: v

proc round1(v: float): float {.inline.} =
  round(v * 10.0) / 10.0

proc round2(v: float): float {.inline.} =
  round(v * 100.0) / 100.0

proc hasTag(tags: seq[string], needle: string): bool =
  let nl = needle.toLowerAscii()
  for t in tags:
    if nl in t.toLowerAscii(): return true
  false

proc hasAux(aux: seq[string], needle: string): bool =
  let nl = needle.toLowerAscii()
  for a in aux:
    if nl in a.toLowerAscii(): return true
  false

proc inferEffectiveCooldown(mainSkill: string, pobCd: float, tags: seq[string]): tuple[cd: float, origin: string] =
  if pobCd > 0.05:
    return (pobCd, "PoB2")
  let ml = mainSkill.toLowerAscii()
  # Regras conhecidas do PoE 2 1.0 quando o PoB2 omite SkillCooldown/Glory em mainOutput
  if "hammer of the gods" in ml:
    return (16.0, "regra PoE2 1.0")
  if "supercharged slam" in ml:
    return (2.2, "regra PoE2 1.0")
  if "blink" in ml:
    return (3.5, "regra PoE2 1.0")
  if "falling thunder" in ml:
    return (1.2, "regra PoE2 1.0")
  if hasTag(tags, "hascooldown") or hasTag(tags, "cooldown"):
    return (2.0, "regra PoE2 1.0")
  (0.0, "nenhum")

proc classifyProfileFlags*(p: var GameplayProfile) =
  let ml = p.mainSkill.toLowerAscii()
  p.isMinion = (p.dpsSource == "minion") or hasTag(p.skillTags, "minion") or
               ("skeletal" in ml) or ("unearth" in ml) or ("zombie" in ml) or
               ("raging spirit" in ml) or ("spectre" in ml)
  p.isDot = hasTag(p.skillTags, "damageovertime") or hasTag(p.skillTags, "dot") or
            ("essence drain" in ml) or ("contagion" in ml) or ("blight" in ml) or
            ("exsanguinate" in ml) or ("ignite" in ml) or ("poison" in ml) or
            ("caustic" in ml)
  p.isTotem = hasTag(p.skillTags, "totem") or ("totem" in ml) or ("ballista" in ml)
  p.isSlam = hasTag(p.skillTags, "slam") or ("slam" in ml) or ("sunder" in ml) or
             ("hammer of the gods" in ml) or ("earthquake" in ml)
  p.isMelee = (not p.isMinion) and (not p.isTotem) and (
                hasTag(p.skillTags, "melee") or p.isSlam or
                ("ice strike" in ml) or ("tempest flurry" in ml) or ("rolling slam" in ml) or
                ("boneshatter" in ml) or ("shield" in ml and "slam" in ml))
  p.isRanged = hasTag(p.skillTags, "projectile") or hasTag(p.skillTags, "spell") or
               hasTag(p.skillTags, "bow") or hasTag(p.skillTags, "crossbow") or
               ("spark" in ml) or ("lightning arrow" in ml) or ("grenade" in ml) or
               ("lightning spear" in ml) or ("arc" in ml) or ("comet" in ml) or
               ("essence drain" in ml)
  if not p.isMelee and not p.isRanged and not p.isMinion and not p.isTotem:
    p.isRanged = true
  p.isAoe = hasTag(p.skillTags, "area") or p.isSlam or p.aoeRadius >= 1.5 or
            ("spark" in ml) or ("grenade" in ml) or ("arsonist" in ml) or ("unearth" in ml)
  p.isChannel = hasTag(p.skillTags, "channelling") or hasTag(p.skillTags, "channel")
  p.corpseDependent = ("unearth" in ml) or ("detonate dead" in ml) or ("volatile dead" in ml) or
                      ("corpse" in ml) or hasTag(p.skillTags, "corpse")
  p.hasCorpseGen = hasAux(p.auxSkills, "sacrifice") or hasAux(p.auxSkills, "desecrate") or
                   hasAux(p.auxSkills, "profane ritual") or hasAux(p.auxSkills, "detonate dead")
  # Unearth sozinha cria constructs a partir de cadaveres; ela NAO gera cadaveres em arena limpa
  if "unearth" in ml and not hasAux(p.auxSkills, "sacrifice") and not hasAux(p.auxSkills, "desecrate") and not hasAux(p.auxSkills, "profane ritual"):
    p.hasCorpseGen = false
  p.hasGrimFeast = hasAux(p.auxSkills, "grim feast")
  p.hasGhostDance = hasAux(p.auxSkills, "ghost dance")
  p.hasPainOffering = hasAux(p.auxSkills, "pain offering")
  p.hasBlink = hasAux(p.auxSkills, "blink")
  let cdInfo = inferEffectiveCooldown(p.mainSkill, p.cooldown, p.skillTags)
  p.cooldown = cdInfo.cd
  p.cooldownOrigin = cdInfo.origin
  if p.castTime <= 0.0 and p.speed > 0.05:
    p.castTime = 1.0 / p.speed

proc profileFromEvalJson*(evalJ: JsonNode, name, sourcePath, className, ascName: string): GameplayProfile =
  result.name = name
  result.sourcePath = sourcePath
  result.className = className
  result.ascName = ascName
  result.valid = evalJ{"ok"}.getBool(false)
  if not result.valid: return
  result.mainSkill = evalJ{"mainSkillName"}.getStr("")
  if result.mainSkill.len == 0:
    result.mainSkill = name
  result.dpsSource = evalJ{"dpsSource"}.getStr("player")
  result.pobDps = evalJ{"effectiveDps"}.getFloat(0.0)
  result.averageHit = evalJ{"averageDamage"}.getFloat(0.0)
  result.speed = evalJ{"speed"}.getFloat(0.0)
  if result.speed <= 0.0 and result.dpsSource == "minion":
    result.speed = evalJ{"minionSpeed"}.getFloat(1.2)
  result.cooldown = evalJ{"cooldown"}.getFloat(0.0)
  result.castTime = evalJ{"castTime"}.getFloat(0.0)
  result.mana = evalJ{"mana"}.getFloat(0.0)
  result.manaUnreserved = evalJ{"manaUnreserved"}.getFloat(result.mana)
  result.manaCost = evalJ{"manaCost"}.getFloat(0.0)
  result.lifeCost = evalJ{"lifeCost"}.getFloat(0.0)
  result.manaRegen = evalJ{"manaRegen"}.getFloat(0.0)
  result.manaLeechRate = evalJ{"manaLeechRate"}.getFloat(0.0)
  result.spirit = evalJ{"spirit"}.getFloat(0.0)
  result.spiritUnreserved = evalJ{"spiritUnreserved"}.getFloat(0.0)
  result.life = evalJ{"life"}.getFloat(0.0)
  result.es = evalJ{"es"}.getFloat(0.0)
  result.armour = evalJ{"armour"}.getFloat(0.0)
  result.evasion = evalJ{"evasion"}.getFloat(0.0)
  result.evadeChance = evalJ{"evadeChance"}.getFloat(0.0)
  result.blockChance = evalJ{"blockChance"}.getFloat(0.0)
  result.physDmgReduction = evalJ{"physDmgReduction"}.getFloat(0.0)
  result.fireRes = evalJ{"fireRes"}.getFloat(0.0)
  result.coldRes = evalJ{"coldRes"}.getFloat(0.0)
  result.lightRes = evalJ{"lightRes"}.getFloat(0.0)
  result.chaosRes = evalJ{"chaosRes"}.getFloat(0.0)
  result.chaosInoculation = evalJ{"chaosInoculation"}.getBool(false)
  result.maxHitPhys = evalJ{"maxHitPhys"}.getFloat(0.0)
  result.maxHitFire = evalJ{"maxHitFire"}.getFloat(0.0)
  result.maxHitCold = evalJ{"maxHitCold"}.getFloat(0.0)
  result.maxHitLight = evalJ{"maxHitLight"}.getFloat(0.0)
  result.maxHitChaos = evalJ{"maxHitChaos"}.getFloat(0.0)
  result.lifeRegen = evalJ{"lifeRegen"}.getFloat(0.0)
  result.lifeLeechRate = evalJ{"lifeLeechRate"}.getFloat(0.0)
  result.esRecharge = evalJ{"esRecharge"}.getFloat(0.0)
  result.esRechargeDelay = evalJ{"esRechargeDelay"}.getFloat(4.0)
  if result.esRechargeDelay <= 0.1:
    result.esRechargeDelay = 4.0
  result.esRegen = evalJ{"esRegen"}.getFloat(0.0)
  result.moveSpeedMod = evalJ{"moveSpeedMod"}.getFloat(1.0)
  # PoB2 reporta MovementSpeedMod como multiplicador (ex.: 1.30 = +30%) ou fracao (0.30)
  if result.moveSpeedMod >= 0.7:
    result.moveSpeedMod = result.moveSpeedMod - 1.0
  result.aoeRadius = evalJ{"aoeRadius"}.getFloat(0.0)
  result.projectileCount = evalJ{"projectileCount"}.getFloat(0.0)
  result.activeMinions = evalJ{"activeMinions"}.getFloat(0.0)
  result.minionLife = evalJ{"minionLife"}.getFloat(0.0)
  let tagsArr = evalJ{"skillTags"}
  if tagsArr != nil and tagsArr.kind == JArray:
    for t in tagsArr:
      result.skillTags.add(t.getStr(""))
  let auxArr = evalJ{"auxSkills"}
  if auxArr != nil and auxArr.kind == JArray:
    for a in auxArr:
      let s = a.getStr("")
      if s.len > 0: result.auxSkills.add(s)
  result.auxActiveCount = result.auxSkills.len
  result.treeConnected = evalJ{"passivePointsUsed"}.getInt(0) >= 20
  classifyProfileFlags(result)

proc effMaxHitFactor(pool, maxHit: float): float =
  ## Converte um dano bruto incoming para perda real de pool usando MaxHit do PoB2.
  if pool <= 0.0: return 1.0
  if maxHit <= 1.0: return 1.0
  pool / maxHit

proc applyHitToPool(
  rng: var RngState,
  rawDmg: float,
  dmgType: string,
  p: GameplayProfile,
  pool: float,
  curLife: var float,
  curEs: var float,
  esDelayTimer: var float,
  ghostShrouds: var int,
  canDodge: bool,
  dodgeChance: float
): tuple[evaded: bool, blocked: bool, dmgTaken: float, oneShot: bool] =
  if canDodge and rng.nextFloat() < dodgeChance:
    return (true, false, 0.0, false)
  let isAttack = dmgType == "phys"
  if isAttack and rng.nextFloat() < clampF(p.evadeChance / 100.0, 0.0, 0.90):
    return (true, false, 0.0, false)
  if dmgType != "chaos_dot" and rng.nextFloat() < clampF(p.blockChance / 100.0, 0.0, 0.75):
    return (false, true, 0.0, false)

  let maxHit = case dmgType
    of "phys": p.maxHitPhys
    of "elem": min(p.maxHitFire, min(p.maxHitCold, p.maxHitLight))
    of "chaos", "chaos_dot":
      if p.chaosInoculation: 1e12 else: p.maxHitChaos
    else: p.maxHitPhys

  if p.chaosInoculation and (dmgType == "chaos" or dmgType == "chaos_dot"):
    return (false, false, 0.0, false)

  let scale = effMaxHitFactor(pool, maxHit)
  let dmg = rawDmg * scale
  let wasFull = (curLife + curEs) >= pool * 0.92
  let oneShot = wasFull and dmg >= (curLife + curEs)

  esDelayTimer = p.esRechargeDelay
  if dmg <= curEs:
    curEs -= dmg
  else:
    let rem = dmg - curEs
    curEs = 0.0
    curLife = max(0.0, curLife - rem)

  # Ghost Dance recupera ES baseado em Evasion quando atingido
  if p.hasGhostDance and ghostShrouds > 0 and p.es > 0.0 and curEs < p.es:
    let gain = max(40.0, p.evasion * 0.03)
    curEs = min(p.es, curEs + gain)
    dec ghostShrouds

  (false, false, dmg, oneShot)

proc baseCdAdjustedDps(p: GameplayProfile): float =
  ## Ajusta DPS de papel quando a skill possui cooldown real maior que o tempo de ataque.
  if p.pobDps <= 0.0: return 0.0
  if p.isMinion:
    return p.pobDps
  if p.cooldown > 1.5:
    let hitRef = if p.averageHit > 0.0: p.averageHit else: (if p.speed > 0.05: p.pobDps / p.speed else: p.pobDps)
    let cdDps = hitRef / p.cooldown
    return min(p.pobDps, max(cdDps, p.pobDps * (0.8 / p.cooldown)))
  p.pobDps

proc computeEaseScore(p: GameplayProfile, r: GameplaySimResult): float =
  var s = 45.0
  # Estilo de jogo (automatico/ranged > dot/totem > melee lento)
  if p.isMinion: s += 26.0
  elif p.isTotem: s += 20.0
  elif p.isDot: s += 18.0
  elif p.isRanged: s += 14.0
  elif p.isMelee: s += 2.0
  if p.isSlam: s -= 8.0
  if p.castTime > 0.85 and not p.isMinion: s -= 8.0
  # Penalidades de gameplay real
  if p.corpseDependent and not p.hasCorpseGen: s -= 16.0
  if p.cooldown > 3.0 and not p.isMinion: s -= 12.0
  s -= min(22.0, r.oomBossPct * 0.55)
  s -= min(25.0, r.oneShotPct * 0.90)
  s -= min(18.0, (100.0 - r.bossSurvivalPct) * 0.60)
  # Bonus de mobilidade e conforto
  s += clampF(p.moveSpeedMod * 25.0, -6.0, 10.0)
  if p.hasBlink: s += 4.0
  if p.hasGrimFeast: s += 3.0
  if p.spiritUnreserved >= 0.0: s += 2.0
  else: s -= 10.0
  clampF(round1(s), 0.0, 100.0)

proc diagnoseGameplayGaps*(p: GameplayProfile, r: GameplaySimResult): seq[GameplayGap] =
  let worstElem = min(p.maxHitFire, min(p.maxHitCold, p.maxHitLight))
  if p.blockChance >= 25.0 and p.maxHitPhys < 4800.0 and r.oneShotPct >= 5.0:
    result.add(GameplayGap(
      code: "PAPER_EHP_BLOCK_TRAP",
      severity: "CRITICAL",
      detailPt: "Block (" & $round1(p.blockChance) & "%) infla o EHP no papel, mas o Max Hit Físico (" & $int(p.maxHitPhys) & ") é menor que um slam Pinnacle (4800): quando o golpe passa, é one-shot (" & $round1(r.oneShotPct) & "%).",
      fixPt: "Eleve Vida + ES (ou Armour / Phys taken as Elemental) para Max Hit Físico >= 5200 em vez de depender só de Block."
    ))
  elif r.oneShotPct >= 5.0 or p.maxHitPhys < 4800.0:
    result.add(GameplayGap(
      code: "ONE_SHOT_PHYS",
      severity: if r.oneShotPct >= 15.0 or p.maxHitPhys < 3200.0: "CRITICAL" else: "HIGH",
      detailPt: "Max Hit Físico (" & $int(p.maxHitPhys) & ") abaixo do slam Pinnacle T4 (4800). Taxa de one-shot simulada: " & $round1(r.oneShotPct) & "%.",
      fixPt: "Adicione Life/ES plano, % ES, Armour ou conversão Phys->Elem no Body Armour, Elmo, Escudo/Focus e Cinto."
    ))
  if p.cooldown > 1.5 and not p.isMinion:
    result.add(GameplayGap(
      code: "COOLDOWN_DPS_MIRAGE",
      severity: "CRITICAL",
      detailPt: p.mainSkill & " possui cooldown/restrição efetiva de " & $round1(p.cooldown) & " s (" & p.cooldownOrigin & "), derrubando o DPS sustentado real para " & $int(r.realBossDps) & " vs " & $int(p.pobDps) & " no papel.",
      fixPt: "Combine com uma skill spammável/combo principal ou avalie o dano por ciclo real (Hit / Cooldown)."
    ))
  if p.corpseDependent and not p.hasCorpseGen:
    result.add(GameplayGap(
      code: "CORPSE_ARENA_STARVATION",
      severity: "HIGH",
      detailPt: p.mainSkill & " depende de cadáveres sem gerador ativo (Sacrifice/Desecrate/Profane Ritual). Em arena limpa de boss perde ramp-up inicial (6 s) e uptime.",
      fixPt: "Adicione Sacrifice ou Desecrate no Weapon Set 2, ou troque para invocação auto-suficiente (ex.: Skeletal Arsonist / Frost Mage)."
    ))
  if r.oomBossPct >= 12.0 or r.oomMapPct >= 15.0:
    result.add(GameplayGap(
      code: "OOM_RISK",
      severity: if r.oomBossPct >= 30.0: "CRITICAL" else: "HIGH",
      detailPt: "Sustento de mana insuficiente: " & $round1(r.oomBossPct) & "% do tempo sem mana no boss (" & $round1(r.oomMapPct) & "% no mapa). Custo " & $round1(p.manaCost) & " vs regen " & $round1(p.manaRegen) & "/s.",
      fixPt: "Adicione Mana Regeneration Rate e Maximum Mana em Anéis/Amuleto/Elmo, Leech de Mana ou suporte de redução de custo."
    ))
  if (p.isMelee or p.isSlam) and p.castTime > 0.65:
    result.add(GameplayGap(
      code: "CAST_LOCK_RISK",
      severity: "HIGH",
      detailPt: "Animação lenta (" & $round2(p.castTime) & " s) em alcance corpo a corpo reduz a chance de desviar de slams telegraphed e derruba o uptime real (" & $round1(r.uptimePct) & "%).",
      fixPt: "Aumente Attack/Cast Speed e Movement Speed, ou priorize skills móveis/DoT/minions."
    ))
  if r.recoverySec > 5.0:
    result.add(GameplayGap(
      code: "SLOW_RECOVERY",
      severity: "MEDIUM",
      detailPt: "Recuperação lenta após hit pesado (" & $round1(r.recoverySec) & " s para recuperar 60% do pool; ES recharge delay " & $round1(p.esRechargeDelay) & " s).",
      fixPt: "Adicione Life/ES Regen, Leech, Faster Start of ES Recharge, Grim Feast ou Ghost Dance."
    ))
  if not p.chaosInoculation and (p.chaosRes < 55.0 or p.maxHitChaos < 5000.0):
    result.add(GameplayGap(
      code: "LOW_CHAOS_DEFENSE",
      severity: if p.chaosRes < 25.0: "HIGH" else: "MEDIUM",
      detailPt: "Defesa a Caos baixa (" & $round1(p.chaosRes) & "% res, Max Hit " & $int(p.maxHitChaos) & "). Poças DoT de Pinnacle drenam rapidamente o pool.",
      fixPt: "Trave Chaos Resistance >= 75% (anéis/amuleto/runas) ou migre para Chaos Inoculation."
    ))
  if worstElem < 12000.0:
    result.add(GameplayGap(
      code: "LOW_ELEM_MAXHIT",
      severity: "HIGH",
      detailPt: "Menor Max Hit Elemental (" & $int(worstElem) & ") vulnerável a rajadas de boss T4.",
      fixPt: "Feche 75%+ em todas as resistências elementais e aumente o pool de Vida/ES."
    ))
  if r.mapClearSec > 95.0:
    result.add(GameplayGap(
      code: "LOW_MAP_CLEAR",
      severity: "MEDIUM",
      detailPt: "Clear estimado de mapa T15 lento (" & $round1(r.mapClearSec) & " s).",
      fixPt: "Aumente Movement Speed, cobertura de AoE/projéteis ou DPS sustentado."
    ))

proc simulateGameplay*(p: GameplayProfile, seed = 20261226'u64, runs = 200): GameplaySimResult =
  result.runs = max(1, runs)
  const dt = 0.10
  let pool = max(1.0, p.life + p.es)
  let baseDps = baseCdAdjustedDps(p)
  let effManaPool = max(100.0, p.manaUnreserved)
  let manaPerSecCost =
    if p.isMinion or p.manaCost <= 0.0: 0.0
    elif p.cooldown > 1.5: p.manaCost / p.cooldown
    else: p.manaCost * max(0.3, p.speed)
  let sustainManaPerSec = max(0.0, p.manaRegen) + max(0.0, p.manaLeechRate)
  let passiveRecPerSec = max(0.0, p.lifeRegen) + max(0.0, p.esRegen) + (if p.lifeCost > 0.0: -p.lifeCost * max(0.3, p.speed) else: 0.0)
  let leechLifePerSec = max(0.0, p.lifeLeechRate)

  # --- Cenario A: Mapa T15 Juiced (18 packs x 6 mobs + 3 raros + 1 boss mapa) ---
  var rngMap = initRng(seed xor 0xA5A5A5A5A5A5A5A5'u64)
  let moveMps = 4.5 * clampF(1.0 + p.moveSpeedMod, 0.70, 2.00)
  let travelSecPerPack = 14.0 / moveMps
  let packCoverage =
    if p.isMinion: 3.5 + min(3.5, p.activeMinions * 0.25)
    elif p.isAoe: 3.6 + min(2.4, p.aoeRadius * 0.5)
    elif p.projectileCount >= 2.0: min(5.5, 1.8 + p.projectileCount * 0.8)
    elif p.isDot: 3.0
    elif p.isMelee: 1.9
    else: 2.2
  let packHp = 6.0 * 9500.0 / max(1.0, packCoverage)
  let rareHp = 110000.0
  let mapBossHp = 320000.0

  var mapSurvived = 0
  var mapClearSum = 0.0
  var mapOomRatioSum = 0.0
  var mapRealDpsSum = 0.0
  const mapRuns = 40

  for _ in 0 ..< mapRuns:
    var curLife = p.life
    var curEs = p.es
    var curMana = effManaPool
    var esDelay = 0.0
    var ghostShrouds = if p.hasGhostDance: 3 else: 0
    var manaFlasks = 3
    var lifeFlasks = 3
    var t = 0.0
    var oomTicks = 0
    var totalTicks = 0
    var dmgDone = 0.0
    var dead = false
    let totalHp = 18.0 * packHp + 3.0 * rareHp + mapBossHp
    var remHp = totalHp
    var travelCd = 0.0
    var hitCd = 0.7

    while t < 180.0 and remHp > 0.0 and not dead:
      t += dt
      inc totalTicks
      if esDelay > 0.0: esDelay = max(0.0, esDelay - dt)
      if curLife < p.life:
        curLife = min(p.life, max(0.0, curLife + (passiveRecPerSec + leechLifePerSec) * dt))
      if curEs < p.es and esDelay <= 0.0:
        curEs = min(p.es, curEs + p.esRecharge * dt)
      if curEs < p.es and p.esRegen > 0.0:
        curEs = min(p.es, curEs + p.esRegen * dt)

      # Mana economy
      curMana = min(effManaPool, curMana + sustainManaPerSec * dt)
      var canAttack = true
      if manaPerSecCost > 0.0 and travelCd <= 0.0:
        let need = manaPerSecCost * dt
        if curMana >= need:
          curMana -= need
        elif manaFlasks > 0:
          dec manaFlasks
          curMana = min(effManaPool, curMana + effManaPool * 0.55)
        else:
          canAttack = false
          inc oomTicks

      # Attack vs travel
      if travelCd > 0.0:
        travelCd -= dt
        if p.isMinion and baseDps > 0.0:
          let d = baseDps * 0.45 * dt
          remHp -= d
          dmgDone += d
      else:
        let dMult = if canAttack: (if p.isDot: 0.90 else: 1.0) else: (if p.isMinion: 0.95 else: 0.12)
        let d = baseDps * dMult * dt
        remHp -= d
        dmgDone += d
        # Periodically jump between packs
        if rngMap.nextFloat() < 0.06 and remHp > mapBossHp:
          travelCd = travelSecPerPack
          if p.hasGrimFeast and p.es > 0.0:
            curEs = min(p.es, curEs + min(300.0, p.es * 0.12))
          if manaFlasks < 3 and rngMap.nextFloat() < 0.45: inc manaFlasks
          if lifeFlasks < 3 and rngMap.nextFloat() < 0.35: inc lifeFlasks

      # Incoming map pack damage (mobs die as you clear; minions body-block)
      hitCd -= dt
      if hitCd <= 0.0:
        hitCd = if p.isMelee: 1.30 elif p.isMinion: 2.60 else: 2.20
        let raw = if rngMap.nextFloat() < 0.16: 1050.0 else: 420.0
        let kind = if rngMap.nextFloat() < 0.25: "elem" else: "phys"
        let res = applyHitToPool(rngMap, raw, kind, p, pool, curLife, curEs, esDelay, ghostShrouds, canDodge = false, dodgeChance = 0.0)
        discard res
        if curLife < p.life * 0.50 and lifeFlasks > 0:
          dec lifeFlasks
          curLife = min(p.life, curLife + max(650.0, p.life * 0.48))
        if curLife <= 0.0:
          dead = true

    if not dead:
      inc mapSurvived
    mapClearSum += t
    mapOomRatioSum += (if totalTicks > 0: float(oomTicks) / float(totalTicks) else: 0.0)
    mapRealDpsSum += (if t > 0.0: dmgDone / t else: 0.0)

  result.mapClearSec = round1(mapClearSum / float(mapRuns))
  result.realMapDps = round1(mapRealDpsSum / float(mapRuns))
  result.oomMapPct = round1(100.0 * mapOomRatioSum / float(mapRuns))
  result.mapSurvivalPct = round1(100.0 * float(mapSurvived) / float(mapRuns))

  # --- Cenario B: Boss Pinnacle T4 (120 s max, 450.000 HP, arena limpa, N runs) ---
  var rngBoss = initRng(seed)
  let bossMaxHp = 450_000.0
  let castPenalty = if p.isMinion or p.isDot or p.isTotem: 0.0 else: clampF((p.castTime - 0.50) * 0.45, 0.0, 0.30)
  let slamDodgeChance = clampF(0.62 + p.moveSpeedMod * 0.35 - castPenalty - (if p.isSlam: 0.14 elif p.isMelee: 0.07 else: 0.0) + (if p.hasBlink: 0.10 else: 0.0), 0.25, 0.88)
  let kiteAvoidChance = if p.isMinion: 0.62 elif p.isDot or p.isTotem: 0.55 elif p.isRanged: 0.48 else: 0.18
  let elemAvoidChance = if p.isMinion or p.isDot or p.isTotem: 0.45 elif p.isRanged: 0.38 else: 0.15

  var bossSurvived = 0
  var bossOneShots = 0
  var bossDpsSum = 0.0
  var bossTtkSum = 0.0
  var bossOomRatioSum = 0.0
  var bossUptimeSum = 0.0
  var bossKills = 0

  for _ in 0 ..< result.runs:
    var curLife = p.life
    var curEs = p.es
    var curMana = effManaPool
    var esDelay = 0.0
    var ghostShrouds = if p.hasGhostDance: 3 else: 0
    var lifeFlasks = 3
    var manaFlasks = 3
    var dodgeLock = 0.0
    var minionDisrupt = 0.0
    var rampSec = if p.corpseDependent and not p.hasCorpseGen: 6.0 else: 0.0
    var t = 0.0
    var bossHp = bossMaxHp
    var dmgDone = 0.0
    var oomTicks = 0
    var activeDmgTicks = 0
    var totalTicks = 0
    var dead = false
    var diedOneShot = false

    var atkTimer = 2.6
    var elemTimer = 6.5
    var slamTimer = 8.0
    var chaosTimer = 13.0
    var chaosDotLeft = 0.0
    var ghostTimer = 0.0
    var flaskRefill = 0.0

    while t < 120.0 and bossHp > 0.0 and not dead:
      t += dt
      inc totalTicks
      if esDelay > 0.0: esDelay = max(0.0, esDelay - dt)
      if dodgeLock > 0.0: dodgeLock = max(0.0, dodgeLock - dt)
      if minionDisrupt > 0.0: minionDisrupt = max(0.0, minionDisrupt - dt)
      if rampSec > 0.0: rampSec = max(0.0, rampSec - dt)
      if p.hasGhostDance and ghostShrouds < 3:
        ghostTimer += dt
        if ghostTimer >= 2.0:
          ghostTimer = 0.0
          inc ghostShrouds
      flaskRefill += dt
      if flaskRefill >= 18.0:
        flaskRefill = 0.0
        if lifeFlasks < 3: inc lifeFlasks
        if manaFlasks < 3: inc manaFlasks

      # Passive recovery
      if curLife < p.life:
        let rec = passiveRecPerSec + (if dodgeLock <= 0.0 and rampSec <= 0.0: leechLifePerSec else: 0.0)
        curLife = min(p.life, max(0.0, curLife + rec * dt))
      if curEs < p.es and esDelay <= 0.0:
        curEs = min(p.es, curEs + p.esRecharge * dt)
      if curEs < p.es and p.esRegen > 0.0:
        curEs = min(p.es, curEs + p.esRegen * dt)

      # Mana
      curMana = min(effManaPool, curMana + sustainManaPerSec * dt)
      var canCast = true
      if manaPerSecCost > 0.0 and dodgeLock <= 0.0 and rampSec <= 0.0:
        let need = manaPerSecCost * dt
        if curMana >= need:
          curMana -= need
        elif manaFlasks > 0:
          dec manaFlasks
          curMana = min(effManaPool, curMana + effManaPool * 0.55)
        else:
          canCast = false
          inc oomTicks

      # Boss damage dealt by player/minions
      var dmgMult = 1.0
      if rampSec > 0.0:
        dmgMult = 0.12
      elif p.corpseDependent and not p.hasCorpseGen:
        dmgMult = 0.75
      if dodgeLock > 0.0:
        if p.isMinion or p.isTotem or p.isDot:
          dmgMult *= 1.0   # minions/DoT/totens continuam batendo durante o dodge roll!
        else:
          dmgMult = 0.0
      elif not canCast:
        dmgMult *= (if p.isMinion: 0.95 else: 0.08)
      if p.isMinion and minionDisrupt > 0.0:
        dmgMult *= 0.65    # reposicionamento / resummon realista de lacaios apos slam do boss

      if dmgMult > 0.15: inc activeDmgTicks
      let d = baseDps * dmgMult * dt
      dmgDone += d
      bossHp -= d

      # Boss attacks (spacing/kiting realistic for ranged/minions; slam stays full 4800 phys anti-one-shot!)
      atkTimer -= dt
      if atkTimer <= 0.0:
        atkTimer = 2.6
        let h = applyHitToPool(rngBoss, 1350.0, "phys", p, pool, curLife, curEs, esDelay, ghostShrouds, canDodge = true, dodgeChance = kiteAvoidChance)
        if h.oneShot: diedOneShot = true
      elemTimer -= dt
      if elemTimer <= 0.0:
        elemTimer = 6.5
        for _ in 0 ..< 3:
          let h = applyHitToPool(rngBoss, 850.0, "elem", p, pool, curLife, curEs, esDelay, ghostShrouds, canDodge = true, dodgeChance = elemAvoidChance)
          if h.oneShot: diedOneShot = true
      slamTimer -= dt
      if slamTimer <= 0.0:
        slamTimer = 8.0
        dodgeLock = 0.60
        if p.isMinion:
          minionDisrupt = 0.70
        let h = applyHitToPool(rngBoss, 4800.0, "phys", p, pool, curLife, curEs, esDelay, ghostShrouds, canDodge = true, dodgeChance = slamDodgeChance)
        if h.oneShot: diedOneShot = true
      chaosTimer -= dt
      if chaosTimer <= 0.0:
        chaosTimer = 13.0
        if rngBoss.nextFloat() >= kiteAvoidChance * 0.7:
          chaosDotLeft = 3.0
      if chaosDotLeft > 0.0:
        chaosDotLeft = max(0.0, chaosDotLeft - dt)
        if not p.chaosInoculation:
          let scaleC = effMaxHitFactor(pool, p.maxHitChaos)
          let cDmg = 420.0 * scaleC * dt
          if cDmg <= curEs:
            curEs -= cDmg
          else:
            let rem = cDmg - curEs
            curEs = 0.0
            curLife = max(0.0, curLife - rem)
          esDelay = p.esRechargeDelay

      if curLife < p.life * 0.50 and lifeFlasks > 0:
        dec lifeFlasks
        curLife = min(p.life, curLife + max(700.0, p.life * 0.50))

      if curLife <= 0.0:
        dead = true

    if not dead:
      inc bossSurvived
    elif diedOneShot:
      inc bossOneShots
    if bossHp <= 0.0 and not dead:
      inc bossKills
      bossTtkSum += t
    bossDpsSum += (if t > 0.0: dmgDone / t else: 0.0)
    bossOomRatioSum += (if totalTicks > 0: float(oomTicks) / float(totalTicks) else: 0.0)
    bossUptimeSum += (if totalTicks > 0: float(activeDmgTicks) / float(totalTicks) else: 0.0)

  result.realBossDps = round1(bossDpsSum / float(result.runs))
  result.pobFidelityPct = if p.pobDps > 0.0: round1(clampF(100.0 * result.realBossDps / p.pobDps, 0.0, 100.0)) else: 0.0
  result.bossTtkSec = if bossKills > 0: round1(bossTtkSum / float(bossKills)) else: 999.0
  result.bossSurvivalPct = round1(100.0 * float(bossSurvived) / float(result.runs))
  result.oneShotPct = round1(100.0 * float(bossOneShots) / float(result.runs))
  result.oomBossPct = round1(100.0 * bossOomRatioSum / float(result.runs))
  result.uptimePct = round1(100.0 * bossUptimeSum / float(result.runs))

  # Tempo para recuperar 60% do pool apos um hit pesado
  let targetRec = pool * 0.60
  let steadyRec = max(0.0, p.lifeRegen) + max(0.0, p.esRegen) + max(0.0, p.lifeLeechRate * 0.5)
  let esDelayEff = if p.es > 0.0: p.esRechargeDelay else: 0.0
  let esRecRate = if p.es > 0.0: max(1.0, p.esRecharge) else: 0.0
  if steadyRec * esDelayEff >= targetRec:
    result.recoverySec = round1(targetRec / max(1.0, steadyRec))
  elif p.es > 0.0:
    let rem = targetRec - steadyRec * esDelayEff
    result.recoverySec = round1(esDelayEff + rem / max(1.0, steadyRec + esRecRate))
  else:
    result.recoverySec = round1(clampF(targetRec / max(1.0, steadyRec), 0.1, 30.0))

  result.gameplayEaseScore = computeEaseScore(p, result)
  result.gaps = diagnoseGameplayGaps(p, result)

  # Score composto gameplay-first: sobrevivencia & anti-one-shot pesam forte!
  let dpsTerm = clampF(ln(max(1.0, result.realBossDps)) / ln(150000.0) * 35.0, 0.0, 40.0)
  let survTerm = (result.bossSurvivalPct / 100.0) * 28.0 - (result.oneShotPct * 0.35)
  let fidTerm = (result.pobFidelityPct / 100.0) * 14.0
  let easeTerm = (result.gameplayEaseScore / 100.0) * 22.0
  let oomPen = result.oomBossPct * 0.25
  result.gameplayRealScore = round1(clampF(dpsTerm + survTerm + fidTerm + easeTerm - oomPen, 0.0, 100.0))

  if result.oneShotPct <= 5.0 and result.oomBossPct <= 5.0 and result.bossSurvivalPct >= 95.0 and
     result.pobFidelityPct >= 70.0 and result.gameplayEaseScore >= 80.0 and
     result.bossTtkSec <= 60.0 and result.mapClearSec <= 95.0:
    result.verdictPt = "EXCELENTE NA GAMEPLAY REAL"
  elif result.oneShotPct <= 10.0 and result.bossSurvivalPct >= 80.0 and result.pobFidelityPct >= 55.0 and result.bossTtkSec <= 95.0:
    result.verdictPt = "BOA (REQUER AJUSTES PONTUAIS)"
  else:
    result.verdictPt = "PAPEL != GAMEPLAY (REFORMAR)"

proc simulateCampaignStage*(p: GameplayProfile, stageLevel: int, seed = 20261226'u64, runs = 100): CampaignSimResult =
  ## Simulador tick-a-tick (dt = 0.10 s) calibrado para checkpoints de campanha PoE 2 (Nv. 10, 20, 30, 40).
  result.stageLevel = stageLevel
  # PoB2 aplica penalidade endgame (-60% elemental) por padrao em mainOutput;
  # compensamos para a penalidade REAL da campanha PoE 2 (Ato 1: 0%, Ato 2: -10%, Ato 3: -20%).
  let (bossNm, bossHpMax, atkDmg, atkCd, elemDmg, elemCd, slamDmg, slamCd, packHp, packDmg, resRefund) =
    if stageLevel <= 12:
      ("Ato 1 — Carrascos / Ogham", 1250.0, 52.0, 2.5, 36.0, 6.5, 145.0, 8.2, 160.0, 24.0, 60.0)
    elif stageLevel <= 22:
      ("Fim Ato 1 — Conde Geonor", 4200.0, 95.0, 2.5, 72.0, 6.2, 260.0, 8.0, 420.0, 44.0, 60.0)
    elif stageLevel <= 32:
      ("Fim Ato 2 — Jamanra", 9800.0, 155.0, 2.4, 120.0, 6.0, 430.0, 7.8, 950.0, 72.0, 50.0)
    else:
      ("Fim Ato 3 — Doryani", 18500.0, 240.0, 2.4, 175.0, 5.8, 680.0, 7.5, 1900.0, 115.0, 40.0)
  result.bossName = bossNm
  var pc = p
  pc.fireRes = clampF(p.fireRes + resRefund, -60.0, 75.0)
  pc.coldRes = clampF(p.coldRes + resRefund, -60.0, 75.0)
  pc.lightRes = clampF(p.lightRes + resRefund, -60.0, 75.0)
  let pool = max(1.0, pc.life + pc.es)
  # Ajusta MaxHit elemental de endgame (-60%) para a resistencia real de campanha
  proc adjustElemMaxHit(rawMaxHit, oldRes, newRes: float): float =
    if rawMaxHit <= 0.0: return pool
    let oldTaken = max(0.05, 1.0 - oldRes / 100.0)
    let newTaken = max(0.05, 1.0 - newRes / 100.0)
    rawMaxHit * (oldTaken / newTaken)
  pc.maxHitFire = adjustElemMaxHit(p.maxHitFire, p.fireRes, pc.fireRes)
  pc.maxHitCold = adjustElemMaxHit(p.maxHitCold, p.coldRes, pc.coldRes)
  pc.maxHitLight = adjustElemMaxHit(p.maxHitLight, p.lightRes, pc.lightRes)
  const dt = 0.10
  let nRuns = max(10, runs)
  result.campFireRes = pc.fireRes
  result.campColdRes = pc.coldRes
  result.campLightRes = pc.lightRes
  result.simRuns = nRuns
  let isGeyser = "geyser" in pc.mainSkill.toLowerAscii()
  let baseDps =
    if isGeyser and pc.averageHit > 0.0:
      # PoB2 Geyser (act_int.lua): 150ms pulse (6.667/s), 6s dur, limit 15, base_skill_show_average_damage_instead_of_dps.
      # Multiplicador conservador: 3 geysers sobrepostos em boss movel => 3 * (1/0.15) = 20.0 pulsos/s.
      result.geyserPulseAvg = round1(pc.averageHit)
      result.geyserSustainedMult = 20.0
      pc.averageHit * 20.0
    else:
      result.geyserSustainedMult = 1.0
      baseCdAdjustedDps(pc)
  let effManaPool = max(60.0, pc.manaUnreserved)
  let manaPerSecCost =
    if isGeyser or pc.isMinion or pc.manaCost <= 0.0: 0.0
    elif pc.cooldown > 1.5: pc.manaCost / pc.cooldown
    else: pc.manaCost * max(0.3, pc.speed)
  let sustainManaPerSec = max(0.0, pc.manaRegen) + max(0.0, pc.manaLeechRate)
  let passiveRecPerSec = max(0.0, pc.lifeRegen) + max(0.0, pc.esRegen)
  let leechLifePerSec = max(0.0, pc.lifeLeechRate)
  let kiteAvoid = if pc.isMinion: 0.62 elif isGeyser: 0.56 elif pc.isDot or pc.isTotem: 0.54 elif pc.isRanged: 0.46 else: 0.20
  let slamDodge = clampF(0.62 + pc.moveSpeedMod * 0.35 - (if pc.isSlam: 0.12 elif pc.isMelee: 0.06 else: 0.0), 0.30, 0.86)
  let flaskHeal = max(120.0, pc.life * 0.52)

  # Clear de zona de campanha (10 packs)
  let moveMps = 4.5 * clampF(1.0 + pc.moveSpeedMod, 0.75, 1.80)
  let cov = if pc.isMinion: 3.2 elif pc.isAoe: 3.4 elif pc.isDot: 2.8 else: 2.0
  let zoneDps = max(1.0, baseDps * (if manaPerSecCost > sustainManaPerSec * 1.6: 0.65 else: 0.92))
  let packSec = (packHp * 4.5 / cov) / zoneDps
  result.zoneClearSec = round1(clampF(10.0 * (packSec + 10.0 / moveMps), 6.0, 240.0))

  # Boss de Ato (N runs Monte Carlo deterministico)
  var rng = initRng(seed xor uint64(stageLevel * 7919))
  var surv = 0
  var oneShots = 0
  var kills = 0
  var ttkSum = 0.0
  var dpsSum = 0.0
  var oomRatioSum = 0.0

  for _ in 0 ..< nRuns:
    var curLife = pc.life
    var curEs = pc.es
    var curMana = effManaPool
    var esDelay = 0.0
    var ghostShrouds = if pc.hasGhostDance: 2 else: 0
    var lifeFlasks = 3
    var manaFlasks = 3
    var dodgeLock = 0.0
    var minionDisrupt = 0.0
    var t = 0.0
    var bossHp = bossHpMax
    var dmgDone = 0.0
    var oomTicks = 0
    var totalTicks = 0
    var dead = false
    var diedOneShot = false
    var atkT = atkCd
    var elemT = elemCd
    var slamT = slamCd
    var flaskT = 0.0

    while t < 90.0 and bossHp > 0.0 and not dead:
      t += dt
      inc totalTicks
      if esDelay > 0.0: esDelay = max(0.0, esDelay - dt)
      if dodgeLock > 0.0: dodgeLock = max(0.0, dodgeLock - dt)
      if minionDisrupt > 0.0: minionDisrupt = max(0.0, minionDisrupt - dt)
      flaskT += dt
      if flaskT >= 16.0:
        flaskT = 0.0
        if lifeFlasks < 3: inc lifeFlasks
        if manaFlasks < 3: inc manaFlasks

      if curLife < pc.life:
        curLife = min(pc.life, max(0.0, curLife + (passiveRecPerSec + leechLifePerSec) * dt))
      if curEs < pc.es and esDelay <= 0.0:
        curEs = min(pc.es, curEs + pc.esRecharge * dt)
      if curEs < pc.es and pc.esRegen > 0.0:
        curEs = min(pc.es, curEs + pc.esRegen * dt)

      curMana = min(effManaPool, curMana + sustainManaPerSec * dt)
      var canCast = true
      if manaPerSecCost > 0.0 and dodgeLock <= 0.0:
        let need = manaPerSecCost * dt
        if curMana >= need: curMana -= need
        elif manaFlasks > 0:
          dec manaFlasks
          curMana = min(effManaPool, curMana + effManaPool * 0.60)
        else:
          canCast = false
          inc oomTicks

      var dmgMult = 1.0
      if dodgeLock > 0.0 and not (isGeyser or pc.isMinion or pc.isTotem or pc.isDot):
        dmgMult = 0.0
      elif not canCast:
        dmgMult = (if pc.isMinion: 0.95 else: 0.12)
      if pc.isMinion and minionDisrupt > 0.0:
        dmgMult *= 0.65
      let d = baseDps * dmgMult * dt
      dmgDone += d
      bossHp -= d

      atkT -= dt
      if atkT <= 0.0:
        atkT = atkCd
        let h = applyHitToPool(rng, atkDmg, "phys", pc, pool, curLife, curEs, esDelay, ghostShrouds, canDodge = true, dodgeChance = kiteAvoid)
        if h.oneShot: diedOneShot = true
      elemT -= dt
      if elemT <= 0.0:
        elemT = elemCd
        for _ in 0 ..< 3:
          let h = applyHitToPool(rng, elemDmg, "elem", pc, pool, curLife, curEs, esDelay, ghostShrouds, canDodge = true, dodgeChance = kiteAvoid * 0.75)
          if h.oneShot: diedOneShot = true
      slamT -= dt
      if slamT <= 0.0:
        slamT = slamCd
        dodgeLock = 0.55
        if pc.isMinion: minionDisrupt = 0.60
        let h = applyHitToPool(rng, slamDmg, "phys", pc, pool, curLife, curEs, esDelay, ghostShrouds, canDodge = true, dodgeChance = slamDodge)
        if h.oneShot: diedOneShot = true

      if curLife < pc.life * 0.50 and lifeFlasks > 0:
        dec lifeFlasks
        curLife = min(pc.life, curLife + flaskHeal)
      if curLife <= 0.0:
        dead = true

    if not dead: inc surv
    elif diedOneShot: inc oneShots
    if bossHp <= 0.0 and not dead:
      inc kills
      ttkSum += t
    dpsSum += (if t > 0.0: dmgDone / t else: 0.0)
    oomRatioSum += (if totalTicks > 0: float(oomTicks) / float(totalTicks) else: 0.0)

  discard packDmg
  result.realBossDps = round1(dpsSum / float(nRuns))
  result.pobFidelityPct =
    if isGeyser: 100.0
    elif p.pobDps > 0.0: round1(clampF(100.0 * result.realBossDps / p.pobDps, 0.0, 100.0))
    else: 0.0
  result.bossTtkSec = if kills > 0: round1(ttkSum / float(kills)) else: 999.0
  result.bossSurvivalPct = round1(100.0 * float(surv) / float(nRuns))
  result.oneShotPct = round1(100.0 * float(oneShots) / float(nRuns))
  result.oomPct = round1(100.0 * oomRatioSum / float(nRuns))

  var ease = 48.0
  if p.isMinion: ease += 26.0
  elif isGeyser: ease += 22.0
  elif p.isTotem: ease += 20.0
  elif p.isDot: ease += 18.0
  elif p.isRanged: ease += 14.0
  else: ease += 3.0
  if p.isSlam: ease -= 8.0
  ease += clampF(p.moveSpeedMod * 30.0, -4.0, 10.0)
  ease -= min(22.0, result.oomPct * 0.65)
  ease -= min(25.0, result.oneShotPct * 0.90)
  ease -= min(18.0, (100.0 - result.bossSurvivalPct) * 0.55)
  result.easeScore = round1(clampF(ease, 0.0, 100.0))

  let ttkTerm = if result.bossTtkSec >= 900.0: 0.0 else: clampF((60.0 - result.bossTtkSec) / 50.0 * 30.0, 0.0, 30.0)
  let survTerm = (result.bossSurvivalPct / 100.0) * 32.0 - result.oneShotPct * 0.40
  let easeTerm = (result.easeScore / 100.0) * 24.0
  let fidTerm = (result.pobFidelityPct / 100.0) * 14.0
  let oomPen = result.oomPct * 0.30
  result.stageScore = round1(clampF(ttkTerm + survTerm + easeTerm + fidTerm - oomPen, 0.0, 100.0))

  let spClear = clampF((95.0 - result.zoneClearSec) / 75.0 * 38.0, 0.0, 38.0)
  let spTtk = if result.bossTtkSec >= 900.0: 0.0 else: clampF((60.0 - result.bossTtkSec) / 55.0 * 30.0, 0.0, 30.0)
  let spSurv = (result.bossSurvivalPct / 100.0) * 20.0 - result.oneShotPct * 0.30
  let spEase = (result.easeScore / 100.0) * 12.0
  result.speedrunScore = round1(clampF(spClear + spTtk + spSurv + spEase - result.oomPct * 0.25, 0.0, 100.0))

  if result.bossSurvivalPct >= 95.0 and result.oneShotPct <= 5.0 and result.bossTtkSec <= 45.0 and result.oomPct <= 10.0:
    if result.easeScore >= 75.0:
      result.verdictPt = "EXCELENTE PARA LEVELING"
    else:
      result.verdictPt = "APROVADA (CAMPANHA SOLIDA)"
  elif result.bossSurvivalPct >= 80.0 and result.bossTtkSec <= 75.0:
    result.verdictPt = "VIAVEL (REQUER CUIDADO)"
  else:
    result.verdictPt = "DIFICIL / TRAVA NA CAMPANHA"

# --- Leitor de calibracao Client.txt (somente leitura, ultimos 2 MB) ---
proc readClientLogTelemetry*(path: string): ClientLogSummary =
  if path.len == 0 or not fileExists(path):
    return
  try:
    let f = open(path, fmRead)
    defer: f.close()
    let sz = f.getFileSize()
    let take = min(sz, 2_000_000'i64)
    if take <= 0: return
    f.setFilePos(sz - take)
    var buf = newString(int(take))
    let got = f.readBuffer(addr buf[0], int(take))
    buf.setLen(got)
    result.found = true
    result.sampleBytes = got
    var zoneTimes: seq[float]
    var lastTs = -1.0
    var seenZones: seq[string]
    for line in buf.splitLines():
      if "Generating level " in line and " area \"" in line:
        inc result.zonesVisited
        let aIdx = line.find("area \"")
        if aIdx >= 0:
          let rest = line[aIdx + 6 .. ^1]
          let eIdx = rest.find('"')
          if eIdx > 0:
            let z = rest[0 ..< eIdx]
            if z notin seenZones: seenZones.add(z)
        # timestamp hh:mm:ss no inicio da linha
        if line.len >= 19:
          try:
            let hh = parseInt(line[11 .. 12])
            let mm = parseInt(line[14 .. 15])
            let ss = parseInt(line[17 .. 18])
            let curTs = float(hh * 3600 + mm * 60 + ss)
            if lastTs >= 0.0:
              let d = curTs - lastTs
              if d >= 5.0 and d <= 1800.0:
                zoneTimes.add(d)
            lastTs = curTs
          except CatchableError:
            discard
      elif "morreu." in line or "has been slain." in line:
        inc result.deathsCount
      elif "is now level " in line or "chegou ao nível " in line or "Encounter" in line:
        inc result.bossKillsOrEvents
    if zoneTimes.len > 0:
      var s = 0.0
      for v in zoneTimes: s += v
      result.avgZoneSec = round1(s / float(zoneTimes.len))
    if seenZones.len > 8:
      result.recentZones = seenZones[seenZones.len - 8 .. ^1]
    else:
      result.recentZones = seenZones
  except CatchableError:
    discard

proc detectClientLogPath(): string =
  for cand in [
    "E:\\SteamLibrary\\steamapps\\common\\Path of Exile 2\\logs\\Client.txt",
    "D:\\SteamLibrary\\steamapps\\common\\Path of Exile 2\\logs\\Client.txt",
    "C:\\Program Files (x86)\\Steam\\steamapps\\common\\Path of Exile 2\\logs\\Client.txt",
    "C:\\Program Files (x86)\\Grinding Gear Games\\Path of Exile 2\\logs\\Client.txt",
    "D:\\Games\\Path of Exile 2\\logs\\Client.txt",
  ]:
    if fileExists(cand): return cand
  ""

# --- Avaliacao PoB2 headless ---
proc evalXmlInPoB*(xml, label: string): tuple[ok: bool, evalJ: JsonNode, exportCode, err: string] =
  let req = $(%*{"xml": xml, "name": label})
  let rpc = dispatchCustomLuaRpc(gPobLuaHost, "sf_dispatch", "sf_eval_build", req)
  if not rpc.ok:
    return (false, newJObject(), "", rpc.error)
  try:
    let j = parseJson(rpc.rawJson)
    if not j{"ok"}.getBool(false):
      return (false, j, "", j{"error"}.getStr("eval failed"))
    return (true, j, j{"exportCode"}.getStr(""), "")
  except CatchableError as e:
    return (false, newJObject(), "", e.msg)

# --- Mutadores cirurgicos de XML para --optimize ---
proc slotItemId*(xml, slotName: string): string =
  let needle = "<Slot name=\"" & slotName & "\" itemId=\""
  let idx = xml.find(needle)
  if idx < 0: return ""
  let s = idx + needle.len
  let e = xml.find('"', s)
  if e <= s: return ""
  xml[s ..< e]

proc extractAnointFromXml(xml: string): string =
  let idx = xml.find("Allocates ")
  if idx < 0: return ""
  let s = idx + 10
  var e = xml.find('\n', s)
  if e < 0: e = xml.len
  xml[s ..< e].strip()

proc replaceAnointInXml(xml, newNotable: string): string =
  let idx = xml.find("Allocates ")
  if idx < 0: return xml
  let s = idx + 10
  var e = xml.find('\n', s)
  if e < 0: e = xml.len
  xml[0 ..< s] & newNotable & xml[e .. ^1]

proc countRareExplicits*(blockTxt: string): tuple[isRare: bool, count: int, lines: seq[string], impEnd: int] =
  let rawLines = blockTxt.split('\n')
  var impIdx = -1
  var impCnt = 0
  for i, ln in rawLines:
    let st = ln.strip()
    if i == 1 or (i < 3 and st.startsWith("Rarity:")):
      if st.toUpperAscii() == "Rarity: RARE".toUpperAscii():
        result.isRare = true
    if st.startsWith("Implicits:"):
      impIdx = i
      try: impCnt = parseInt(st[10 .. ^1].strip())
      except CatchableError: impCnt = 0
      break
  result.lines = rawLines
  result.impEnd = if impIdx >= 0: impIdx + 1 + impCnt else: -1
  if result.impEnd >= 0:
    for i in result.impEnd ..< rawLines.len:
      let st = rawLines[i].strip()
      if st.len > 0 and not st.startsWith("{rune}") and st != "Corrupted":
        inc result.count

proc appendModToItem*(xml, itemId, modLine: string): string =
  if itemId.len == 0: return xml
  let tag = "<Item id=\"" & itemId & "\">"
  let idx = xml.find(tag)
  if idx < 0: return xml
  let closeIdx = xml.find("</Item>", idx)
  if closeIdx < 0: return xml
  let blockTxt = xml[idx ..< closeIdx]
  if modLine.toLowerAscii() in blockTxt.toLowerAscii():
    return xml
  if "Rarity: UNIQUE" in blockTxt or "Rarity: Unique" in blockTxt:
    return xml
  let info = countRareExplicits(blockTxt)
  # Limite real do PoE 2: maximo 6 mods explicitos por item raro (3 prefixos + 3 sufixos)
  if info.isRare and info.count >= 6:
    return xml
  let rIdx = blockTxt.find("{rune}")
  let insertPos = if rIdx >= 0: idx + rIdx else: closeIdx
  let prefix = if insertPos > 0 and xml[insertPos - 1] != '\n': "\n" else: ""
  let trimmedBefore = xml[0 ..< insertPos].strip(leading = false, trailing = true)
  if rIdx >= 0:
    xml[0 ..< insertPos] & modLine & "\n" & xml[insertPos .. ^1]
  else:
    trimmedBefore & "\n" & modLine & "\n\t\t" & xml[closeIdx .. ^1]

proc replaceModInItem*(xml, itemId, prefixKey, newModLine: string): string =
  if itemId.len == 0: return xml
  let tag = "<Item id=\"" & itemId & "\">"
  let idx = xml.find(tag)
  if idx < 0: return xml
  let closeIdx = xml.find("</Item>", idx)
  if closeIdx < 0: return xml
  let blockTxt = xml[idx ..< closeIdx]
  var lines = blockTxt.split('\n')
  var replaced = false
  for i in 0 ..< lines.len:
    if prefixKey.toLowerAscii() in lines[i].toLowerAscii() and not lines[i].strip().startsWith("{rune}"):
      lines[i] = newModLine
      replaced = true
      break
  if not replaced:
    let info = countRareExplicits(blockTxt)
    if info.isRare and info.count >= 6:
      # Substitui atributo secundario nao-essencial para manter raro <= 6 mods explicitos
      for i in info.impEnd ..< lines.len:
        let st = lines[i].strip()
        if not st.startsWith("{rune}") and (st.endsWith("to Strength") or st.endsWith("to Dexterity")):
          lines[i] = newModLine
          replaced = true
          break
      if not replaced:
        return xml
    else:
      return appendModToItem(xml, itemId, newModLine)
  xml[0 ..< idx] & lines.join("\n") & xml[closeIdx .. ^1]

proc auditXmlFile(repoRoot, absPath: string, runs: int): tuple[ok: bool, entry: BuildAuditEntry, err: string] =
  let raw = try: readFile(absPath) except CatchableError as e: return (false, BuildAuditEntry(), e.msg)
  let xml = if isPobXml(raw): raw else: decodePobExportCode(raw)
  if not isPobXml(xml):
    return (false, BuildAuditEntry(), "Arquivo nao e XML nem export code PoB2 valido")
  let meta = parseBuildMetaFromXml(xml)
  let rel = relativePath(absPath, repoRoot).replace('\\', '/')
  let nm = splitFile(absPath).name
  let ev = evalXmlInPoB(xml, nm)
  if not ev.ok:
    return (false, BuildAuditEntry(), ev.err)
  let prof = profileFromEvalJson(ev.evalJ, nm, rel, meta{"className"}.getStr(""), meta{"ascendClassName"}.getStr(""))
  let sim = simulateGameplay(prof, runs = runs)
  var entry = BuildAuditEntry(
    profile: prof,
    sim: sim,
    xml: xml,
    exportCode: ev.exportCode,
    appliedAnoint: extractAnointFromXml(xml),
    costHintEx: 0.0
  )
  (true, entry, "")

proc loadChampionCostHints(repoRoot: string): Table[string, float] =
  let rp = repoRoot / "builds" / "champions_report.json"
  if not fileExists(rp): return
  try:
    let j = parseJson(readFile(rp))
    let arr = j{"champions"}
    if arr != nil and arr.kind == JArray:
      for c in arr:
        let k = c{"key"}.getStr("")
        let cost = c{"totalCostEx"}.getFloat(0.0)
        if k.len > 0: result[k] = cost
  except CatchableError:
    discard

proc addAuxSkillIfMissing(xml, skillName, gemId, skillId, label: string): string =
  if skillName.toLowerAscii() in xml.toLowerAscii(): return xml
  let marker = "</SkillSet>"
  let idx = xml.find(marker)
  if idx < 0: return xml
  let snippet = "\t\t\t<Skill enabled=\"true\" set1=\"false\" set2=\"true\" mainActiveSkill=\"1\" label=\"" & label & "\">\n" &
                "\t\t\t\t<Gem gemId=\"" & gemId & "\" skillId=\"" & skillId & "\" nameSpec=\"" & skillName & "\" level=\"20\" quality=\"20\" enabled=\"true\" count=\"1\"/>\n" &
                "\t\t\t</Skill>\n"
  xml[0 ..< idx] & snippet & xml[idx .. ^1]

proc optimizeEntry(base: BuildAuditEntry, repoRoot: string, runs: int): tuple[entry: BuildAuditEntry, mutations: seq[string]] =
  var curXml = base.xml
  var curProf = base.profile
  var curSim = base.sim
  var curCode = base.exportCode
  var log: seq[string]

  let mutPlans = @[
    ("Amulet", "alloc", ""),
    ("Body Armour", "replace", "+145 to maximum Life"),
    ("Body Armour", "replace", "130% increased Energy Shield"),
    ("Helmet", "replace", "+130 to maximum Life"),
    ("Helmet", "replace", "100% increased Energy Shield"),
    ("Weapon 2", "replace", "110% increased Energy Shield"),
    ("Weapon 1", "replace", "Allies in your Presence deal 105% increased Damage"),
    ("Boots", "replace", "35% increased Movement Speed"),
    ("Belt", "replace", "+35% to Chaos Resistance"),
    ("Ring 1", "replace", "65% increased Mana Regeneration Rate"),
    ("Ring 2", "replace", "65% increased Mana Regeneration Rate"),
    ("Helmet", "replace", "40% increased Energy Shield Recharge Rate"),
    ("Body Armour", "replace", "+30% to Chaos Resistance"),
    ("Ring 1", "replace", "+90 to maximum Energy Shield"),
    ("Ring 2", "replace", "+90 to maximum Energy Shield"),
    ("Gloves", "replace", "+135 to maximum Life"),
    ("Boots", "replace", "+135 to maximum Life"),
    ("Amulet", "replace", "60% increased Mana Regeneration Rate"),
    ("Amulet", "replace", "+110 to maximum Energy Shield"),
  ]

  # Anoints acessiveis e fortes para defesa/minions/sustain
  let candidateAnoints = @[
    "Patient Barrier",
    "Enhanced Barrier",
    "Dampening Shield",
    "Vile Mending",
    "Immaterial",
    "Insulated Treads",
    "Rapid Recharge",
    "Necrotised Flesh",
  ]

  # Carrega lista valida do anoints.json se existir
  var validAnoints: seq[string]
  let anPath = repoRoot / "data" / "anoints.json"
  if fileExists(anPath):
    try:
      let aj = parseJson(readFile(anPath))
      let mp = aj{"map"}
      if mp != nil and mp.kind == JObject:
        for k, _ in mp:
          if k.startsWith("allocates "):
            validAnoints.add(k[10 .. ^1].toLowerAscii())
    except CatchableError:
      discard

  var bestScore = curSim.gameplayRealScore
  var bestXml = curXml
  var bestProf = curProf
  var bestSim = curSim
  var bestCode = curCode

  proc tryCandidate(candXml, desc: string, allowDefOnly = false): bool =
    if candXml == bestXml: return false
    let ev = evalXmlInPoB(candXml, base.profile.name & "_opt")
    if not ev.ok: return false
    let p = profileFromEvalJson(ev.evalJ, base.profile.name, base.profile.sourcePath, base.profile.className, base.profile.ascName)
    if p.spiritUnreserved < 0.0: return false
    let s = simulateGameplay(p, runs = runs)
    # Aceita melhora de score, reducao de one-shot/OOM, ou fortalecimento defensivo ate MHP >= 5200
    let improved =
      (s.gameplayRealScore > bestScore + 0.1) or
      (s.oneShotPct + 1.0 < bestSim.oneShotPct and s.realBossDps >= bestSim.realBossDps * 0.90) or
      (s.oomBossPct + 2.0 < bestSim.oomBossPct and s.bossSurvivalPct >= bestSim.bossSurvivalPct) or
      (allowDefOnly and bestProf.maxHitPhys < 5200.0 and p.maxHitPhys >= bestProf.maxHitPhys + 80.0 and
       s.realBossDps >= bestSim.realBossDps * 0.90 and s.oneShotPct <= 5.0 and
       s.oomBossPct <= 5.0 and s.bossSurvivalPct >= 95.0)
    if improved:
      bestScore = s.gameplayRealScore
      bestXml = candXml
      bestProf = p
      bestSim = s
      bestCode = ev.exportCode
      log.add(desc)
      return true
    false

  # Se a skill depende de cadaveres sem gerador, adiciona Sacrifice no Weapon Set 2!
  if bestProf.corpseDependent and not bestProf.hasCorpseGen:
    discard tryCandidate(
      addAuxSkillIfMissing(bestXml, "Sacrifice", "Metadata/Items/Gems/SkillGemSacrifice", "SacrificePlayer", "Corpse Gen"),
      "Skill WS2: +Sacrifice (remove dependencia de cadaveres em boss)"
    )

  for (slot, op, val) in mutPlans:
    let iid = slotItemId(bestXml, slot)
    if op == "alloc":
      if bestProf.name == "best_overall" or "entropic incarnation" in extractAnointFromXml(bestXml).toLowerAscii():
        # Testa anoints mais acessiveis que aumentem MaxHitPhys sem quebrar DPS/score
        let affordAnoints = ["Patient Barrier", "Enhanced Barrier", "Dampening Shield", "Vile Mending", "Necrotised Flesh"]
        var bestAnName = ""
        var bestAnXml = ""
        var bestAnProf: GameplayProfile
        var bestAnSim: GameplaySimResult
        var bestAnCode = ""
        var bestAnMhp = bestProf.maxHitPhys
        for an in affordAnoints:
          if validAnoints.len > 0 and an.toLowerAscii() notin validAnoints: continue
          let candXml = replaceAnointInXml(bestXml, an)
          if candXml == bestXml: continue
          let ev = evalXmlInPoB(candXml, base.profile.name & "_an")
          if not ev.ok: continue
          let p = profileFromEvalJson(ev.evalJ, base.profile.name, base.profile.sourcePath, base.profile.className, base.profile.ascName)
          if p.spiritUnreserved < 0.0: continue
          let s = simulateGameplay(p, runs = runs)
          if p.maxHitPhys > bestAnMhp and s.realBossDps >= bestSim.realBossDps * 0.90 and s.gameplayRealScore >= 90.0:
            bestAnMhp = p.maxHitPhys
            bestAnName = an
            bestAnXml = candXml
            bestAnProf = p
            bestAnSim = s
            bestAnCode = ev.exportCode
        if bestAnName.len > 0:
          bestScore = bestAnSim.gameplayRealScore
          bestXml = bestAnXml
          bestProf = bestAnProf
          bestSim = bestAnSim
          bestCode = bestAnCode
          log.add("Anoint acessivel -> " & bestAnName & " (substitui Entropic Incarnation ~1510 Ex)")
    elif op == "replace":
      let key =
        if "to maximum Life" in val: "to maximum Life"
        elif "increased Energy Shield" in val: "increased Energy Shield"
        elif "to maximum Energy Shield" in val: "to maximum Energy Shield"
        elif "Movement Speed" in val: "increased Movement Speed"
        elif "Mana Regeneration" in val: "Mana Regeneration"
        elif "Recharge Rate" in val: "Recharge Rate"
        elif "Chaos Resistance" in val: "to Chaos Resistance"
        elif "Allies in your Presence" in val: "Allies in your Presence"
        else: val
      discard tryCandidate(replaceModInItem(bestXml, iid, key, val), slot & ": " & val, allowDefOnly = true)
    else:
      discard tryCandidate(appendModToItem(bestXml, iid, val), slot & ": +" & val, allowDefOnly = true)

  # Reforco focado se ainda houver ONE_SHOT_PHYS (meta: MaxHitPhys >= 5200)
  if bestSim.oneShotPct > 5.0 or bestProf.maxHitPhys < 5200.0:
    for (slot, key, modStr) in [
      ("Body Armour", "to maximum Energy Shield", "+160 to maximum Energy Shield"),
      ("Helmet", "to maximum Energy Shield", "+110 to maximum Energy Shield"),
      ("Weapon 2", "increased Energy Shield", "110% increased Energy Shield"),
      ("Gloves", "to maximum Energy Shield", "+100 to maximum Energy Shield"),
      ("Boots", "to maximum Energy Shield", "+100 to maximum Energy Shield"),
      ("Amulet", "to maximum Energy Shield", "+110 to maximum Energy Shield"),
      ("Ring 1", "to maximum Energy Shield", "+95 to maximum Energy Shield"),
      ("Ring 2", "to maximum Energy Shield", "+95 to maximum Energy Shield"),
    ]:
      let iid = slotItemId(bestXml, slot)
      discard tryCandidate(replaceModInItem(bestXml, iid, key, modStr), slot & ": " & modStr, allowDefOnly = true)
      if bestProf.maxHitPhys >= 5200.0: break

  if bestSim.oomBossPct > 5.0:
    for (slot, modStr) in [
      ("Ring 1", "80% increased Mana Regeneration Rate"),
      ("Ring 2", "80% increased Mana Regeneration Rate"),
      ("Amulet", "+120 to maximum Mana"),
    ]:
      let iid = slotItemId(bestXml, slot)
      discard tryCandidate(appendModToItem(bestXml, iid, modStr), slot & ": +" & modStr)

  var outEntry = BuildAuditEntry(
    profile: bestProf,
    sim: bestSim,
    xml: bestXml,
    exportCode: bestCode,
    appliedAnoint: extractAnointFromXml(bestXml),
    costHintEx: base.costHintEx
  )
  (outEntry, log)

proc entryToJson(e: BuildAuditEntry): JsonNode =
  var gapsArr = newJArray()
  for g in e.sim.gaps:
    gapsArr.add(%*{
      "code": g.code,
      "severity": g.severity,
      "detailPt": g.detailPt,
      "fixPt": g.fixPt
    })
  %*{
    "name": e.profile.name,
    "sourcePath": e.profile.sourcePath,
    "className": e.profile.className,
    "ascName": e.profile.ascName,
    "mainSkill": e.profile.mainSkill,
    "dpsSource": e.profile.dpsSource,
    "appliedAnoint": e.appliedAnoint,
    "costHintEx": round1(e.costHintEx),
    "pob": {
      "dps": round1(e.profile.pobDps),
      "life": round1(e.profile.life),
      "es": round1(e.profile.es),
      "armour": round1(e.profile.armour),
      "evasion": round1(e.profile.evasion),
      "blockChance": round1(e.profile.blockChance),
      "maxHitPhys": round1(e.profile.maxHitPhys),
      "maxHitChaos": round1(e.profile.maxHitChaos),
      "fireRes": round1(e.profile.fireRes),
      "coldRes": round1(e.profile.coldRes),
      "lightRes": round1(e.profile.lightRes),
      "chaosRes": round1(e.profile.chaosRes),
      "chaosInoculation": e.profile.chaosInoculation,
      "mana": round1(e.profile.mana),
      "manaCost": round1(e.profile.manaCost),
      "manaRegen": round1(e.profile.manaRegen),
      "spirit": round1(e.profile.spirit),
      "spiritUnreserved": round1(e.profile.spiritUnreserved),
      "esRecharge": round1(e.profile.esRecharge),
      "esRechargeDelay": round2(e.profile.esRechargeDelay),
      "cooldown": round2(e.profile.cooldown),
      "cooldownOrigin": e.profile.cooldownOrigin,
      "castTime": round2(e.profile.castTime),
      "moveSpeedMod": round2(e.profile.moveSpeedMod),
      "corpseDependent": e.profile.corpseDependent,
      "hasCorpseGen": e.profile.hasCorpseGen,
      "hasGrimFeast": e.profile.hasGrimFeast,
      "hasGhostDance": e.profile.hasGhostDance,
      "auxActiveCount": e.profile.auxActiveCount
    },
    "gameplay": {
      "runs": e.sim.runs,
      "mapClearSec": e.sim.mapClearSec,
      "realMapDps": e.sim.realMapDps,
      "oomMapPct": e.sim.oomMapPct,
      "mapSurvivalPct": e.sim.mapSurvivalPct,
      "realBossDps": e.sim.realBossDps,
      "pobFidelityPct": e.sim.pobFidelityPct,
      "bossTtkSec": e.sim.bossTtkSec,
      "bossSurvivalPct": e.sim.bossSurvivalPct,
      "oneShotPct": e.sim.oneShotPct,
      "oomBossPct": e.sim.oomBossPct,
      "recoverySec": e.sim.recoverySec,
      "uptimePct": e.sim.uptimePct,
      "gameplayEaseScore": e.sim.gameplayEaseScore,
      "gameplayRealScore": e.sim.gameplayRealScore,
      "verdictPt": e.sim.verdictPt,
      "gaps": gapsArr
    }
  }

proc renderReportMd(
  entries: seq[BuildAuditEntry],
  champ: BuildAuditEntry,
  hasChamp: bool,
  champBase: BuildAuditEntry,
  mutations: seq[string],
  clientSum: ClientLogSummary,
  elapsedS, meanMs, p99Ms, maxMs: float
): string =
  var lines: seq[string]
  lines.add("# Auditoria PoB2 vs Gameplay Real — PoE 2 (`1_0`)")
  lines.add("")
  lines.add("Gerado por **`gameplay_sim.exe`** (Nim 2.4+ `--mm:orc`, zero deps externas, 0% GPU, `0` chamadas GGG) acoplado ao **PoB2 v0.27.0 headless**, simulando tick-a-tick (`dt = 0,10 s`) **Mapa T15 Juiced** e **Boss Pinnacle T4** (`N = 200` lutas Monte Carlo determinísticas por build).")
  lines.add("")
  lines.add("## Por que o PoB2 (“papel”) difere da Gameplay Real")
  lines.add("")
  lines.add("1. **EHP vs One-Shot (Armadilha do Block):** o PoB2 mistura chance de Block/Evasion no EHP médio, mas se 1 slam físico de Pinnacle (`4.800`) passar pelos golpes não bloqueados com `MaxHitPhys < 4.800`, é morte instantânea (`ONE_SHOT_PHYS` / `PAPER_EHP_BLOCK_TRAP`).")
  lines.add("2. **Cooldown / Glory ignorados no DPS médio:** skills como `Hammer of the Gods` exibem um hit gigante no PoB2, mas na gameplay real têm cooldown/restrição efetiva (`COOLDOWN_DPS_MIRAGE`).")
  lines.add("3. **Sustento de Mana (`OOM_RISK`):** o PoB2 não corta o DPS quando o custo de mana por segundo supera a regeneração + leech + frasco.")
  lines.add("4. **Cast-lock & Dodge Roll (`CAST_LOCK_RISK`):** builds melee/slam lentas param de bater durante o dodge roll e travam em animação; **minions, DoT e totens mantêm 100% do DPS** enquanto você desvia.")
  lines.add("5. **Cadáveres em arena limpa (`CORPSE_ARENA_STARVATION`):** `Unearth` sem gerador de cadáver (`Sacrifice`/`Desecrate`/`Profane Ritual`) perde ramp-up inicial e uptime em boss.")
  lines.add("6. **Delay de ES Recharge (`SLOW_RECOVERY`):** qualquer hit reinicia o delay do Energy Shield; sem regen/leech/Grim Feast/Ghost Dance, a recuperação real cai.")
  lines.add("")
  lines.add("## Tabela Completa — PoB2 vs Gameplay Real (`" & $entries.len & "` builds)")
  lines.add("")
  lines.add("| Build | Classe / Skill | PoB DPS | Boss Real DPS | Fidelidade | MHP Fís | One-Shot | OOM Boss | Sobrev. Boss | Mapa (s) | Facilidade | Score Real | Gaps |")
  lines.add("| :--- | :--- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | :--- |")
  var sorted = entries
  sorted.sort(proc(a, b: BuildAuditEntry): int = cmp(b.sim.gameplayRealScore, a.sim.gameplayRealScore))
  for e in sorted:
    var gcodes: seq[string]
    for g in e.sim.gaps: gcodes.add(g.code)
    let gStr = if gcodes.len > 0: gcodes.join(", ") else: "—"
    lines.add("| `" & e.profile.name & "` | " & e.profile.ascName & " (`" & e.profile.mainSkill & "`) | " &
              $int(round(e.profile.pobDps)) & " | " & $int(round(e.sim.realBossDps)) & " | " &
              $e.sim.pobFidelityPct & "% | " & $int(round(e.profile.maxHitPhys)) & " | " &
              $e.sim.oneShotPct & "% | " & $e.sim.oomBossPct & "% | " &
              $e.sim.bossSurvivalPct & "% | " & $e.sim.mapClearSec & " | " &
              $e.sim.gameplayEaseScore & " | **" & $e.sim.gameplayRealScore & "** | " & gStr & " |")
  lines.add("")

  if hasChamp:
    lines.add("## Campeã Otimizada na Gameplay Real (`builds/gameplay_real_champion`)")
    lines.add("")
    lines.add("- **Base selecionada:** `" & champBase.profile.name & "` (`" & champ.profile.className & " / " & champ.profile.ascName & "`, skill **`" & champ.profile.mainSkill & "`**)")
    lines.add("- **Veredito:** **`" & champ.sim.verdictPt & "`**")
    lines.add("- **Anoint aplicado:** `" & (if champ.appliedAnoint.len > 0: champ.appliedAnoint else: "—") & "`")
    lines.add("- **Arquivos gerados:** `builds/gameplay_real_champion.xml` e `builds/gameplay_real_champion.pob.txt` (round-trip verificado).")
    lines.add("")
    lines.add("| Métrica | Antes (`" & champBase.profile.name & "`) | Depois (`gameplay_real_champion`) |")
    lines.add("| :--- | ---: | ---: |")
    lines.add("| PoB2 DPS | " & $int(round(champBase.profile.pobDps)) & " | **" & $int(round(champ.profile.pobDps)) & "** |")
    lines.add("| Boss Real DPS | " & $int(round(champBase.sim.realBossDps)) & " | **" & $int(round(champ.sim.realBossDps)) & "** |")
    lines.add("| Fidelidade PoB2→Gameplay | " & $champBase.sim.pobFidelityPct & "% | **" & $champ.sim.pobFidelityPct & "%** |")
    lines.add("| Vida / ES | " & $int(round(champBase.profile.life)) & " / " & $int(round(champBase.profile.es)) & " | **" & $int(round(champ.profile.life)) & " / " & $int(round(champ.profile.es)) & "** |")
    lines.add("| Max Hit Físico | " & $int(round(champBase.profile.maxHitPhys)) & " | **" & $int(round(champ.profile.maxHitPhys)) & "** |")
    lines.add("| One-Shot Pinnacle | " & $champBase.sim.oneShotPct & "% | **" & $champ.sim.oneShotPct & "%** |")
    lines.add("| OOM Boss | " & $champBase.sim.oomBossPct & "% | **" & $champ.sim.oomBossPct & "%** |")
    lines.add("| Sobrevivência Boss T4 | " & $champBase.sim.bossSurvivalPct & "% | **" & $champ.sim.bossSurvivalPct & "%** |")
    lines.add("| Clear Mapa T15 (s) | " & $champBase.sim.mapClearSec & " | **" & $champ.sim.mapClearSec & "** |")
    lines.add("| Facilidade | " & $champBase.sim.gameplayEaseScore & " | **" & $champ.sim.gameplayEaseScore & "** |")
    lines.add("| Score Real | " & $champBase.sim.gameplayRealScore & " | **" & $champ.sim.gameplayRealScore & "** |")
    lines.add("")
    if mutations.len > 0:
      lines.add("### Mutações XML validadas no PoB2 + Simulador")
      for m in mutations:
        lines.add("- " & m)
      lines.add("")
    lines.add("### Como usar agora")
    lines.add("1. Abra o Path of Building 2 → **Import/Export Build** → cole `builds/gameplay_real_champion.pob.txt` (ou abra `builds/gameplay_real_champion.xml`).")
    lines.add("2. No **Guia do Exilado**, importe o mesmo arquivo em **Seguir Build**; o **Filtro Dinâmico por Build** (`Alt+Shift+F`) se ajusta automaticamente.")
    lines.add("")

  lines.add("## Telemetria observacional (`Client.txt` local)")
  lines.add("")
  if clientSum.found:
    lines.add("- Arquivo `Client.txt` local lido (somente leitura, últimos `" & $clientSum.sampleBytes & "` bytes; **observacional — não altera os parâmetros T15/T4**).")
    lines.add("- Zonas recentes: `" & $clientSum.zonesVisited & "` · Mortes registradas: `" & $clientSum.deathsCount & "` · Tempo médio por zona: `" & $clientSum.avgZoneSec & " s`.")
    if clientSum.recentZones.len > 0:
      lines.add("- Últimas áreas: `" & clientSum.recentZones.join("`, `") & "`.")
  else:
    lines.add("- Nenhum `Client.txt` local encontrado nesta execução; usado apenas o modelo físico padrão T15/T4.")
  lines.add("")
  lines.add("## Telemetria da execução")
  lines.add("")
  lines.add("- Tempo total: **`" & $round2(elapsedS) & " s`**")
  lines.add("- Latência por build (PoB2 + 200 runs Monte Carlo): média **`" & $round1(meanMs) & " ms`** · P99 **`" & $round1(p99Ms) & " ms`** · máx **`" & $round1(maxMs) & " ms`**")
  lines.add("- Chamadas GGG: **`0`** · GPU: **`0%`** · Python: **`0`**")
  lines.add("")
  lines.join("\n")

proc main() =
  var repoRoot = "."
  var outDir = "builds"
  var singleBuild = ""
  var calibrateLog = ""
  var auditAll = false
  var doOptimize = false
  var runs = 200

  let args = commandLineParams()
  var i = 0
  while i < args.len:
    let a = args[i]
    if a == "--repo-root" and i + 1 < args.len:
      inc i; repoRoot = args[i]
    elif a == "--out" and i + 1 < args.len:
      inc i; outDir = args[i]
    elif a == "--build" and i + 1 < args.len:
      inc i; singleBuild = args[i]
    elif a == "--calibrate-log" and i + 1 < args.len:
      inc i; calibrateLog = args[i]
    elif a == "--runs" and i + 1 < args.len:
      inc i; runs = max(10, parseInt(args[i]))
    elif a == "--audit-all":
      auditAll = true
    elif a == "--optimize":
      doOptimize = true
    inc i

  let t0 = getMonoTime()
  repoRoot = absolutePath(repoRoot)
  let outAbs = if isAbsolute(outDir): outDir else: repoRoot / outDir
  createDir(outAbs)

  let pob = findPob2Installation()
  if not pob.installed:
    echo "ERROR: PoB2 nao encontrado."
    quit(1)
  if not bootPobLuaHost(gPobLuaHost, pob.pobDir, repoRoot):
    echo "ERROR: bootPobLuaHost falhou: ", gPobLuaHost.lastError
    quit(1)
  defer: shutdownPobLuaHost(gPobLuaHost)
  if not loadCustomLuaScript(gPobLuaHost, repoRoot / "lua" / "stockfish_pob_bridge.lua"):
    echo "ERROR: loadCustomLuaScript falhou: ", gPobLuaHost.lastError
    quit(1)
  let startupS = float((getMonoTime() - t0).inMicroseconds) / 1_000_000.0
  let tAudit0 = getMonoTime()

  let costHints = loadChampionCostHints(repoRoot)
  var files: seq[string]
  if singleBuild.len > 0:
    let p = if isAbsolute(singleBuild): singleBuild else: repoRoot / singleBuild
    files.add(p)
  elif auditAll or doOptimize:
    for sub in ["builds", "corpus"]:
      let d = repoRoot / sub
      if not dirExists(d): continue
      var subFiles: seq[string]
      for f in walkFiles(d / "*.xml"):
        if splitFile(f).name == "gameplay_real_champion": continue
        subFiles.add(f)
      subFiles.sort()
      for f in subFiles: files.add(f)

  if files.len == 0:
    echo "ERROR: nenhuma build XML selecionada (use --audit-all ou --build <arquivo>)."
    quit(1)

  var entries: seq[BuildAuditEntry]
  var timesMs: seq[float]
  for fp in files:
    let tb0 = getMonoTime()
    let r = auditXmlFile(repoRoot, fp, runs)
    let ms = float((getMonoTime() - tb0).inMicroseconds) / 1000.0
    if r.ok:
      var e = r.entry
      if costHints.hasKey(e.profile.name):
        e.costHintEx = costHints[e.profile.name]
      entries.add(e)
      timesMs.add(ms)
      echo "[AUDIT] ", e.profile.name, " | PoB=", int(round(e.profile.pobDps)),
           " Real=", int(round(e.sim.realBossDps)),
           " Fid=", e.sim.pobFidelityPct, "%",
           " MHP=", int(round(e.profile.maxHitPhys)),
           " 1Shot=", e.sim.oneShotPct, "%",
           " OOM=", e.sim.oomBossPct, "%",
           " Ease=", e.sim.gameplayEaseScore,
           " Score=", e.sim.gameplayRealScore,
           " (", round1(ms), " ms)"
    else:
      echo "[SKIP] ", extractFilename(fp), ": ", r.err

  if entries.len == 0:
    echo "ERROR: nenhuma build foi avaliada com sucesso."
    quit(1)

  timesMs.sort()
  var sumMs = 0.0
  for v in timesMs: sumMs += v
  let meanMs = sumMs / float(timesMs.len)
  let p99Idx = min(timesMs.len - 1, max(0, int(ceil(float(timesMs.len) * 0.99)) - 1))
  let p99Ms = timesMs[p99Idx]
  let maxMs = timesMs[timesMs.len - 1]

  let auditS = float((getMonoTime() - tAudit0).inMicroseconds) / 1_000_000.0
  let tLog0 = getMonoTime()
  let logPath = if calibrateLog.len > 0: calibrateLog else: detectClientLogPath()
  let clientSum = readClientLogTelemetry(logPath)
  let logS = float((getMonoTime() - tLog0).inMicroseconds) / 1_000_000.0
  let tOpt0 = getMonoTime()

  var hasChamp = false
  var bestBase: BuildAuditEntry
  var champEntry: BuildAuditEntry
  var champMutations: seq[string]

  if doOptimize:
    # Seleciona os top 4 candidatos faceis e fortes (exclui armadilhas extremas se houver opcao melhor)
    var ranked = entries
    ranked.sort(proc(a, b: BuildAuditEntry): int =
      let sa = a.sim.gameplayRealScore + (if a.sim.gameplayEaseScore >= 75.0: 12.0 else: 0.0) + (if a.profile.isMinion or a.profile.isDot: 6.0 else: 0.0)
      let sb = b.sim.gameplayRealScore + (if b.sim.gameplayEaseScore >= 75.0: 12.0 else: 0.0) + (if b.profile.isMinion or b.profile.isDot: 6.0 else: 0.0)
      cmp(sb, sa)
    )
    let tries = min(4, ranked.len)
    var foundPass = false
    for idx in 0 ..< tries:
      let (optE, muts) = optimizeEntry(ranked[idx], repoRoot, runs)
      let passes = optE.sim.oneShotPct <= 5.0 and optE.sim.oomBossPct <= 5.0 and optE.sim.bossSurvivalPct >= 95.0 and optE.sim.gameplayEaseScore >= 80.0
      echo "[OPT] base=", ranked[idx].profile.name, " -> Score ", ranked[idx].sim.gameplayRealScore, " => ", optE.sim.gameplayRealScore,
           " (1Shot=", optE.sim.oneShotPct, "%, OOM=", optE.sim.oomBossPct, "%, Surv=", optE.sim.bossSurvivalPct, "%, Ease=", optE.sim.gameplayEaseScore, ", pass=", passes, ")"
      if (not hasChamp) or
         (passes and not foundPass) or
         (passes == foundPass and optE.sim.gameplayRealScore > champEntry.sim.gameplayRealScore):
        hasChamp = true
        foundPass = passes
        bestBase = ranked[idx]
        champEntry = optE
        champMutations = muts

    if hasChamp:
      let xmlOut = outAbs / "gameplay_real_champion.xml"
      let codeOut = outAbs / "gameplay_real_champion.pob.txt"
      writeFile(xmlOut, champEntry.xml)
      # Garante round-trip valido do export code
      let finalCode = if champEntry.exportCode.len > 0 and isPobXml(decodePobExportCode(champEntry.exportCode)):
                        champEntry.exportCode
                      else:
                        ""
      writeFile(codeOut, finalCode)
      echo "[CHAMP] ", champEntry.profile.name, " -> gameplay_real_champion.{xml,pob.txt} codeLen=", finalCode.len,
           " Score=", champEntry.sim.gameplayRealScore, " Verdict=", champEntry.sim.verdictPt

  let optS = float((getMonoTime() - tOpt0).inMicroseconds) / 1_000_000.0
  let elapsedS = float((getMonoTime() - t0).inMicroseconds) / 1_000_000.0
  var entriesArr = newJArray()
  for e in entries:
    entriesArr.add(entryToJson(e))
  var auditJson = %*{
    "engine": "gameplay-sim-poe2-nim",
    "version": "1.0",
    "runsPerBuild": runs,
    "dtSec": 0.10,
    "elapsedS": round2(elapsedS),
    "phaseTimingsS": {
      "startup": round2(startupS),
      "auditAll": round2(auditS),
      "clientLog": round2(logS),
      "optimize": round2(optS)
    },
    "evalMeanMs": round1(meanMs),
    "evalP99Ms": round1(p99Ms),
    "evalMaxMs": round1(maxMs),
    "gggEgress": 0,
    "clientLogCalibrated": clientSum.found,
    "clientLogMode": "observational",
    "clientLogSummary": {
      "sampleBytes": clientSum.sampleBytes,
      "zonesVisited": clientSum.zonesVisited,
      "deathsCount": clientSum.deathsCount,
      "avgZoneSec": clientSum.avgZoneSec
    },
    "buildsCount": entries.len,
    "builds": entriesArr
  }
  if hasChamp:
    auditJson["champion"] = entryToJson(champEntry)
    auditJson["championBase"] = %bestBase.profile.name
    var mutArr = newJArray()
    for m in champMutations: mutArr.add(%m)
    auditJson["championMutations"] = mutArr

  writeFile(outAbs / "gameplay_audit.json", auditJson.pretty())
  writeFile(outAbs / "RELATORIO_GAMEPLAY_REAL.md", renderReportMd(entries, champEntry, hasChamp, bestBase, champMutations, clientSum, elapsedS, meanMs, p99Ms, maxMs))
  echo "GAMEPLAY_SIM_DONE builds=", entries.len, " elapsed_s=", round2(elapsedS),
       " startup_s=", round2(startupS), " audit_s=", round2(auditS), " opt_s=", round2(optS),
       " mean_ms=", round1(meanMs), " p99_ms=", round1(p99Ms), " max_ms=", round1(maxMs)

when isMainModule:
  main()
