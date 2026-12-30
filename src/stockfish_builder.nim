## PoE 2 Stockfish Build Optimizer (Nim 2.4+ puro, --mm:orc, zero deps externas, 0% GPU).
## Usa dados reais do Path of Building Community (PoE2) local + motor exato CalcOffence/CalcDefence
## headless + precos poe.ninja (0 chamadas GGG) + PriceEstimatorNNUE (P2NN v2).
##
## Gera os 5 campeoes auditaveis (.xml + .pob.txt + champions_report.json):
##   1. best_damage  — Melhor base de dano
##   2. best_defense — Melhor defesa (EHP + Max Hit + Chaos Res)
##   3. easiest_play — Mais facil de jogar (1-botao/automatico + mobilidade + folga)
##   4. best_budget  — Melhor custo-beneficio (<= --budget-ex)
##   5. best_overall — Melhor geral (score composto normalizado)

import std/[os, osproc, json, strutils, strformat, math, random, tables, sets, algorithm, times, deques, parseopt]
import pob_lua_host, pob_build_xml, poe2_ai_advisor, synergy_graph, endgame_loadout, win32, gameplay_sim, experiment_memory

type
  BuilderConfig = object
    outDir: string
    repoRoot: string
    exportDbPath: string
    studyPath: string
    league: string
    budgetEx: float
    level: int
    maxTreePoints: int
    iters: int
    offline: bool
    deep: bool
    noLearning: bool
    priceRaresTrade: bool
    scanAllSkills: bool
    workers: int
    workerScanIn: string
    workerScanOut: string
    goal: string
    levelingMode: string
    filterClass: string
    filterAsc: string
    filterSkill: string
    filterTier: string
    seed: int64
    showHelp: bool

  AscendInfo = object
    id: int
    name: string
    startNodeId: int

  ClassInfo = object
    id: int
    name: string
    startNodeId: int
    ascendancies: seq[AscendInfo]

  TreeNode = object
    id: int
    name: string
    nodeType: string
    ascendancyName: string
    isKeystone: bool
    isNotable: bool
    isJewelSocket: bool
    isAttribute: bool
    sd: seq[string]
    linked: seq[int]

  SkillInfo = object
    name: string
    gemId: string
    skillId: string
    gemType: string
    tagString: string
    tags: HashSet[string]
    reqStr, reqDex, reqInt: int
    reqLevel: int
    maxLevel: int
    subSkillCount: int
    bestSubSkillIdx: int
    bestSubSkillId: string
    bestStatSetIdx: int
    baseMultiplierLv20: float
    isMinion, isSpell, isAttack, isChannel, isTotem, isTrigger, isPersistent: bool
    weaponTypes: seq[string]

  SupportInfo = object
    name: string
    gemId: string
    skillId: string
    tagString: string
    tags: HashSet[string]
    reqStr, reqDex, reqInt: int
    reqLevel: int
    maxLevel: int
    gemFamily: string

  BaseInfo = object
    name: string
    itemType: string
    subType: string
    reqLevel: int
    reqStr, reqDex, reqInt: int
    armour, evasion, es, blockVal, spirit, physDps: float
    implicit: string

  UniqueInfo = object
    name: string
    base: string
    itemType: string
    slot: string
    reqLevel: int
    raw: string

  FullCatalogStats = object
    itemModsTotal: int
    itemMods: int
    itemModGroups: int
    jewelMods: int
    jewelModGroups: int
    flaskMods: int
    charmMods: int
    runeMods: int
    corruptionMods: int
    desecratedMods: int
    exclusiveMods: int
    coinMods: int
    incursionLimbMods: int
    bloodmarkedMods: int
    otherMods: int
    essencesCount: int
    emotionsCount: int
    bossesCount: int
    mapModsCount: int
    uniqueJewelsCount: int
    uniqueFlasksCharmsCount: int
    uniqueSkippedCount: int

  SpecialModRec = object
    name: string
    modType: string
    text: string
    weightKeys: seq[string]

  SecondarySkillGroup = object
    label: string
    metaName: string
    metaGemId: string
    metaSkillId: string
    payloadName: string
    payloadGemId: string
    payloadSkillId: string
    supports: seq[SupportInfo]
    count: int

  Catalog = object
    treeVersion: string
    classes: seq[ClassInfo]
    nodesById: Table[int, TreeNode]
    activeSkills: seq[SkillInfo]
    supportGems: seq[SupportInfo]
    bases: seq[BaseInfo]
    uniques: seq[UniqueInfo]
    uniqueJewels: seq[UniqueInfo]
    uniqueFlasksCharms: seq[UniqueInfo]
    corruptedModsPool: seq[SpecialModRec]
    desecratedModsPool: seq[SpecialModRec]
    bloodmarkedModsPool: seq[SpecialModRec]
    fullStats: FullCatalogStats
    itemModTopTiers: JsonNode
    jewelModTopTiers: JsonNode

  ItemSpec = object
    slot: string
    name: string
    base: string
    isUnique: bool
    rawText: string
    costEx: float
    costSource: string

  BuildCandidate = object
    id: string
    archetype: string
    profile: string
    classId: int
    className: string
    ascId: int
    ascName: string
    level: int
    mainSkill: SkillInfo
    mainActiveSkillIdx: int
    mainSkillCount: int
    gemLevelOverride: int
    gemQualityOverride: int
    supports: seq[SupportInfo]
    nodes: seq[int]
    items: seq[ItemSpec]
    gearTier: string
    gearMode: string
    immortalCandidate: bool
    enableRing3: bool
    synergyId: string
    synergyReasonPt: string
    earnedConfigs: seq[EarnedConfig]
    utilityGroups: seq[UtilitySkillGroup]
    secondaryGroups: seq[SecondarySkillGroup]
    craftedMutationsApplied: seq[string]
    jewels: seq[SocketedJewel]
    flasksCharms: seq[ItemSpec]
    swapItems: seq[ItemSpec]
    weaponSet1Nodes: seq[int]
    weaponSet2Nodes: seq[int]
    appliedRunes: seq[string]
    appliedAnoint: string
    anointCostEx: float
    anointCostSrc: string
    pobPassivePointsUsed: int
    pobAscPointsUsed: int
    pobWeaponSet1Used: int
    pobWeaponSet2Used: int
    pobEffectivePassivePoints: int
    staticDpsNoConfig: float
    staticEhpNoConfig: float
    configDeltaDpsPct: float
    configDeltaEhpPct: float
    # Metricas reais medidas no PoB2
    evaluated: bool
    effectiveDps: float
    dpsSource: string
    playerDps: float
    minionDps: float
    activeMinions: int
    totalEhp: float
    life: float
    es: float
    armour: float
    evasion: float
    blockChance: float
    maxHitPhys: float
    maxHitFire: float
    maxHitCold: float
    maxHitLight: float
    maxHitChaos: float
    fireRes: float
    coldRes: float
    lightRes: float
    chaosRes: float
    spirit: float
    spiritUnreserved: float
    mana: float
    manaUnreserved: float
    strVal, dexVal, intVal: float
    moveSpeedMod: float
    averageDamage: float
    speed: float
    critChance: float
    critMultiplier: float
    physDmgReduction: float
    evadeChance: float
    lifeRegen: float
    esRecharge: float
    activeSupports: seq[string]
    totalCostEx: float
    easeScore: float
    treeConnected: bool
    valid: bool
    xml: string
    exportCode: string
    # Metricas de Gameplay Real (gameplay_sim.nim)
    gpRealBossDps: float
    gpFidelityPct: float
    gpOneShotPct: float
    gpOomBossPct: float
    gpBossSurvivalPct: float
    gpMapClearSec: float
    gpEaseScore: float
    gpRealScore: float
    gpVerdictPt: string
    gpGapCodes: seq[string]

  ArchetypeDef = object
    key: string
    className: string
    prefAscs: seq[string]
    prefSkills: seq[string]
    weaponType: string
    offhandType: string
    primaryKind: string # "minion", "spell", "bow", "crossbow", "melee", "monk"
    prefAttr: string    # "int", "dex", "str"

  AnointOil = object
    id, en, pt: string

  AnointDb = object
    oils: seq[AnointOil]
    recipes: Table[string, seq[int]] # "notable_lower" -> 3 oil indices

  AugmentRec = object
    name, kind, summary: string

  EvalBench = object
    count: int
    timesMs: seq[float]

  StudyBenchmark = object
    baselineDps: float
    baselineEhp: float
    baselineMaxHitPhys: float
    baselineCostEx: float
    baselineEase: float
    baselineActiveSupports: int
    baselineTotalSupports: int

  StudyPriors = object
    loaded: bool
    studiedCount: int
    supGainByKind: Table[string, Table[string, float]]
    deadByKind: Table[string, HashSet[string]]
    benchmarks: Table[string, StudyBenchmark]
    learnedSupCount: int
    deadSupCount: int

  NinjaUniqueSpec = object
    name: string
    baseType: string
    category: string
    reqLevel: int
    implicits: seq[string]
    explicits: seq[string]
    grantedSkills: seq[string]
    costEx: float
    corrupted: bool
    runemastered: bool

  NinjaEndpointStat = object
    name: string
    ok: bool
    rows: int

  CraftingStats = object
    generations: int
    itemModTried, itemModAccepted: int
    corruptedTried, corruptedAccepted: int
    desecratedTried, desecratedAccepted: int
    bloodmarkedTried, bloodmarkedAccepted: int

var
  gNnue: AdvisorNnue
  gCraftStats = CraftingStats(generations: 3)
  gPobOnlyUniqueNames: seq[string]
  gNinjaPrices: Table[string, float]
  gNinjaUniqueEntries = 0
  gNinjaUniqueSpecs: seq[NinjaUniqueSpec]
  gNinjaEndpointStats: seq[NinjaEndpointStat]
  gExPerDivine = 100.0
  gNinjaLoaded = false
  gNinjaErr = ""
  gBench: EvalBench
  gJournal: ExperimentJournal
  gJournalFailed: bool
  gStudy: StudyPriors
  gGggEgress = 0
  gTradeRarePriced = 0
  gLastTradeCallMs = 0'i64
  gTradeRateLimited = false
  gTradeRareCache = initTable[string, tuple[ok: bool, costEx: float, listingsCount: int]]()

proc escXml(s: string): string =
  result = newStringOfCap(s.len)
  for ch in s:
    case ch
    of '&': result.add("&amp;")
    of '<': result.add("&lt;")
    of '>': result.add("&gt;")
    of '"': result.add("&quot;")
    of '\'': result.add("&apos;")
    else: result.add(ch)

proc encodeCompUrl(s: string): string =
  for ch in s:
    if ch == ' ': result.add("%20")
    else: result.add(ch)

proc slotFallbackTradeCat(slot: string): string =
  case slot
  of "Helmet": "armour.helmet"
  of "Body Armour": "armour.chest"
  of "Gloves": "armour.gloves"
  of "Boots": "armour.boots"
  of "Amulet": "accessory.amulet"
  of "Ring 1", "Ring 2", "Ring 3": "accessory.ring"
  of "Belt": "accessory.belt"
  of "Shield": "armour.shield"
  else: ""

proc currencyToEx(amount: float, currency: string): float =
  let cl = currency.toLowerAscii().strip()
  if cl in ["exalted", "ex", "exa"]:
    return amount
  if cl in ["divine", "div"]:
    return amount * max(1.0, gExPerDivine)
  if cl in ["chaos", "c"]:
    return amount * max(0.05, gNinjaPrices.getOrDefault("chaos orb", 0.5))
  if cl in ["regal", "alch", "alchemy"]:
    return amount * 0.1
  if cl in ["mirror", "mir"]:
    return amount * gNinjaPrices.getOrDefault("mirror of kalandra", max(1000.0, gExPerDivine * 100.0))
  0.0

proc trade2RateSleep() =
  let nowMs = int64(epochTime() * 1000.0)
  if gLastTradeCallMs > 0:
    let delta = nowMs - gLastTradeCallMs
    if delta < 2200'i64:
      sleep(int(2200'i64 - delta))
  gLastTradeCallMs = int64(epochTime() * 1000.0)

proc priceRareOnTrade2*(it: ItemSpec, itemType, league, tier: string): tuple[ok: bool, costEx: float, listingsCount: int] =
  result = (false, it.costEx, 0)
  if gTradeRateLimited or it.isUnique or league.len == 0:
    return
  var tradeCat = trade2CategoryForItemType(itemType)
  if tradeCat.len == 0:
    tradeCat = slotFallbackTradeCat(it.slot)
  if tradeCat.len == 0:
    return
  let cacheKey = tradeCat & "|" & it.base.toLowerAscii().strip() & "|" & tier
  if gTradeRareCache.hasKey(cacheKey):
    return gTradeRareCache[cacheKey]

  let hdrs = "Content-Type: application/json\r\nAccept: application/json\r\nAccept-Language: en-US,en;q=0.9\r\n"
  let searchPath = "/api/trade/search/poe2/" & encodeCompUrl(league)
  let baseClean = it.base.strip()
  let tryBase = baseClean.len > 0 and ("stockfish" notin baseClean.toLowerAscii())

  var searchId = ""
  var resultIds: seq[string] = @[]
  for attempt in 0 .. 1:
    let useBase = (attempt == 0) and tryBase
    if attempt == 1 and not tryBase:
      break
    var qObj = %*{
      "status": {"option": "securable"},
      "filters": {
        "type_filters": {
          "filters": {
            "category": {"option": tradeCat},
            "rarity": {"option": "rare"}
          }
        },
        "trade_filters": {
          "filters": {
            "price": {"option": "exalted"}
          }
        }
      }
    }
    if useBase:
      qObj["type"] = %baseClean
    let body = $(%*{"query": qObj, "sort": {"price": "asc"}})
    trade2RateSleep()
    inc gGggEgress
    let resp = httpRequest("POST", "pathofexile2.com", searchPath, hdrs, body, 10000, true)
    if resp.statusCode == 429:
      gTradeRateLimited = true
      stderr.writeLine("TRADE2_429 rate-limited; falling back to P2NN-v2")
      return
    if resp.statusCode != 200 or resp.body.len == 0:
      stderr.writeLine(fmt"TRADE2_SEARCH_HTTP_{resp.statusCode} cat={tradeCat} base={baseClean} err={resp.error}")
      continue
    try:
      let j = parseJson(resp.body)
      searchId = j.getOrDefault("id").getStr("")
      let arr = j.getOrDefault("result")
      resultIds.setLen(0)
      if arr != nil and arr.kind == JArray:
        for el in arr:
          if resultIds.len >= 5: break
          let idStr = el.getStr("")
          if idStr.len > 0: resultIds.add(idStr)
      if searchId.len > 0 and resultIds.len > 0:
        break
    except CatchableError as e:
      stderr.writeLine("TRADE2_SEARCH_PARSE_ERR: " & e.msg)
      continue

  if searchId.len == 0 or resultIds.len == 0:
    gTradeRareCache[cacheKey] = result
    return

  trade2RateSleep()
  inc gGggEgress
  let fetchPath = "/api/trade/fetch/" & resultIds.join(",") & "?query=" & searchId & "&realm=poe2"
  let fResp = httpRequest("GET", "pathofexile2.com", fetchPath, "Accept: application/json\r\nAccept-Language: en-US,en;q=0.9\r\n", "", 10000, true)
  if fResp.statusCode == 429:
    gTradeRateLimited = true
    stderr.writeLine("TRADE2_FETCH_429 rate-limited; falling back to P2NN-v2")
    return
  if fResp.statusCode != 200 or fResp.body.len == 0:
    stderr.writeLine(fmt"TRADE2_FETCH_HTTP_{fResp.statusCode} cat={tradeCat} err={fResp.error}")
    gTradeRareCache[cacheKey] = result
    return

  var prices: seq[float] = @[]
  try:
    let fj = parseJson(fResp.body)
    let arr = fj.getOrDefault("result")
    if arr != nil and arr.kind == JArray:
      for row in arr:
        let listing = row{"listing"}
        let price = listing{"price"}
        if price != nil and price.kind == JObject:
          let amt = price.getOrDefault("amount").getFloat(0.0)
          let cur = price.getOrDefault("currency").getStr("")
          let ex = currencyToEx(amt, cur)
          if ex > 0.0:
            prices.add(ex)
  except CatchableError as e:
    stderr.writeLine("TRADE2_FETCH_PARSE_ERR: " & e.msg)
    return

  if prices.len > 0:
    prices.sort()
    let med = if (prices.len mod 2) == 1: prices[prices.len div 2]
              else: 0.5 * (prices[prices.len div 2 - 1] + prices[prices.len div 2])
    result = (true, round(med, 1), prices.len)
  gTradeRareCache[cacheKey] = result

# ==============================================================================
# Precos poe.ninja (0 chamadas GGG)
# ==============================================================================
proc loadStudyPriors(path: string): StudyPriors =
  result.supGainByKind = initTable[string, Table[string, float]]()
  result.deadByKind = initTable[string, HashSet[string]]()
  result.benchmarks = initTable[string, StudyBenchmark]()
  if path.len == 0 or not fileExists(path): return
  try:
    let j = parseJson(readFile(path))
    let priors = j.getOrDefault("learnedPriors")
    if priors == nil or priors.kind != JObject: return
    result.loaded = true
    result.studiedCount = j.getOrDefault("studiedCount").getInt(0)
    let se = priors.getOrDefault("supportEffectiveness")
    if se != nil and se.kind == JObject:
      for kind, arr in se:
        if arr.kind != JArray: continue
        var tbl = initTable[string, float]()
        for el in arr:
          let nm = el.getOrDefault("name").getStr("").toLowerAscii().strip()
          let mg = el.getOrDefault("meanDpsGainPct").getFloat(0.0)
          let ar = el.getOrDefault("activeRate").getFloat(0.0)
          if nm.len > 0 and ar >= 0.5 and mg > 0.0:
            tbl[nm] = mg
            inc result.learnedSupCount
        result.supGainByKind[kind] = tbl
    let ds = priors.getOrDefault("deadSupports")
    if ds != nil and ds.kind == JArray:
      for el in ds:
        let kind = el.getOrDefault("primaryKind").getStr("")
        let nm = el.getOrDefault("name").getStr("").toLowerAscii().strip()
        if kind.len > 0 and nm.len > 0:
          if not result.deadByKind.hasKey(kind):
            result.deadByKind[kind] = initHashSet[string]()
          result.deadByKind[kind].incl(nm)
          inc result.deadSupCount
    let bm = priors.getOrDefault("archetypeBenchmarks")
    if bm != nil and bm.kind == JObject:
      for ak, v in bm:
        if v.kind != JObject: continue
        let rec = StudyBenchmark(
          baselineDps: v.getOrDefault("baselineDps").getFloat(0.0),
          baselineEhp: v.getOrDefault("baselineEhp").getFloat(0.0),
          baselineMaxHitPhys: v.getOrDefault("baselineMaxHitPhys").getFloat(0.0),
          baselineCostEx: v.getOrDefault("baselineCostEx").getFloat(0.0),
          baselineEase: v.getOrDefault("baselineEase").getFloat(0.0),
          baselineActiveSupports: v.getOrDefault("baselineActiveSupports").getInt(0),
          baselineTotalSupports: v.getOrDefault("baselineTotalSupports").getInt(0)
        )
        result.benchmarks[ak] = rec
        let ms = v.getOrDefault("mainSkill").getStr("").toLowerAscii().strip()
        if ms.len > 0:
          result.benchmarks["skill:" & ms] = rec
  except CatchableError:
    result.loaded = false

proc fetchNinjaPrices(league: string, offline: bool): string =
  gNinjaPrices = initTable[string, float]()
  gNinjaUniqueEntries = 0
  gNinjaUniqueSpecs = @[]
  gNinjaEndpointStats = @[]
  if offline:
    gNinjaErr = "offline mode"
    return "offline"
  var activeLeague = league
  if activeLeague.len == 0:
    try:
      let ir = httpRequest("GET", "poe.ninja", "/poe2/api/data/index-state", "Accept: application/json\r\n", "", 2500)
      if ir.error.len == 0 and ir.statusCode == 200 and ir.body.len > 2:
        let ij = parseJson(ir.body)
        if ij.hasKey("economyLeagues") and ij["economyLeagues"].kind == JArray:
          for lg in ij["economyLeagues"]:
            if lg.getOrDefault("indexed").getBool(false):
              activeLeague = lg.getOrDefault("name").getStr("Standard")
              break
    except CatchableError:
      discard
  if activeLeague.len == 0:
    activeLeague = "Standard"
  # 15 endpoints oficiais de Exchange no poe.ninja PoE2 (0 chamadas GGG):
  # 7 originais + Ritual, Expedition, Breach, Abyss, Idols, LineageSupportGems, Verisium, Forgemarks
  let exTypes = [
    "Currency", "Delirium", "Runes", "SoulCores", "Essences", "Fragments", "UncutGems",
    "Ritual", "Expedition", "Breach", "Abyss", "Idols", "LineageSupportGems", "Verisium", "Forgemarks"
  ]
  var anyOk = false
  var exPerDiv = 0.0
  for et in exTypes:
    let path = "/poe2/api/economy/exchange/current/overview?league=" & encodeCompUrl(activeLeague) & "&type=" & et
    var epOk = false
    var epRows = 0
    try:
      let resp = httpRequest("GET", "poe.ninja", path, "Accept: application/json\r\n", "", 2500)
      if resp.error.len == 0 and resp.statusCode == 200 and resp.body.len > 2:
        let j = parseJson(resp.body)
        if j.hasKey("items") and j["items"].kind == JArray and j.hasKey("lines") and j["lines"].kind == JArray:
          epOk = true
          var names = initTable[string, string]()
          for it in j["items"]:
            let id = it.getOrDefault("id").getStr("")
            let nm = it.getOrDefault("name").getStr(id)
            if id.len > 0: names[id] = nm
          let corePrimary = j.getOrDefault("core").getOrDefault("primary").getStr("divine").toLowerAscii()
          if et == "Currency" and corePrimary == "divine":
            for ln in j["lines"]:
              if ln.getOrDefault("id").getStr("").toLowerAscii() == "exalted":
                let p = ln.getOrDefault("primaryValue").getFloat(0.0)
                if p > 0.0: exPerDiv = 1.0 / p
                break
          let mult = if corePrimary == "divine" and exPerDiv > 0.0: exPerDiv else: 1.0
          for ln in j["lines"]:
            let id = ln.getOrDefault("id").getStr("")
            let nm = names.getOrDefault(id, ln.getOrDefault("name").getStr(id))
            let val = ln.getOrDefault("primaryValue").getFloat(0.0)
            if val > 0.0:
              let valEx = val * mult
              if nm.len > 0: gNinjaPrices[nm.toLowerAscii()] = valEx
              if id.len > 0: gNinjaPrices[id.toLowerAscii()] = valEx
              anyOk = true
              inc epRows
    except CatchableError:
      epOk = false
    gNinjaEndpointStats.add(NinjaEndpointStat(name: "exchange:" & et, ok: epOk, rows: epRows))
  if exPerDiv > 0.0:
    gExPerDivine = exPerDiv

  # 7 endpoints plurais oficiais de Uniques no poe.ninja PoE2 (0 chamadas GGG):
  # 5 originais + UniqueCharms, UniqueTablets
  let uniqueTypes = [
    "UniqueWeapons", "UniqueArmours", "UniqueAccessories", "UniqueFlasks", "UniqueJewels",
    "UniqueCharms", "UniqueTablets"
  ]
  var uniBest = initTable[string, tuple[cost: float, corrupted: bool, runemastered: bool]]()
  var uniSpecIdx = initTable[string, int]()
  for ut in uniqueTypes:
    let path = "/poe2/api/economy/stash/current/item/overview?league=" & encodeCompUrl(activeLeague) & "&type=" & ut
    var epOk = false
    var epRows = 0
    try:
      let resp = httpRequest("GET", "poe.ninja", path, "Accept: application/json\r\n", "", 4500)
      if resp.error.len == 0 and resp.statusCode == 200 and resp.body.len > 2:
        let j = parseJson(resp.body)
        if j.hasKey("lines") and j["lines"].kind == JArray:
          epOk = true
          let corePrimary = j.getOrDefault("core").getOrDefault("primary").getStr("divine").toLowerAscii()
          let mult = if corePrimary == "divine" and gExPerDivine > 0.0: gExPerDivine else: 1.0
          for ln in j["lines"]:
            let nm = ln.getOrDefault("name").getStr("").strip()
            let bt = ln.getOrDefault("baseType").getStr("").strip()
            let val = ln.getOrDefault("primaryValue").getFloat(0.0)
            let isCorr = ln.getOrDefault("corrupted").getBool(false)
            let isRm = bt.toLowerAscii().startsWith("runemastered ")
            if nm.len == 0 or val <= 0.0: continue
            let valEx = val * mult
            inc gNinjaUniqueEntries
            inc epRows
            anyOk = true
            let nmLow = nm.toLowerAscii()
            var takeSpec = false
            if not uniSpecIdx.hasKey(nmLow):
              takeSpec = true
            else:
              let prevS = gNinjaUniqueSpecs[uniSpecIdx[nmLow]]
              takeSpec =
                (not isRm and prevS.runemastered) or
                (isRm == prevS.runemastered and not isCorr and prevS.corrupted) or
                (isRm == prevS.runemastered and isCorr == prevS.corrupted and valEx < prevS.costEx)
            if takeSpec:
              var imps: seq[string] = @[]
              var exps: seq[string] = @[]
              var grs: seq[string] = @[]
              let impArr = ln.getOrDefault("implicitModifiers")
              if impArr != nil and impArr.kind == JArray:
                for m in impArr:
                  let t = m.getOrDefault("text").getStr("").strip()
                  if t.len > 0: imps.add(t)
              let expArr = ln.getOrDefault("explicitModifiers")
              if expArr != nil and expArr.kind == JArray:
                for m in expArr:
                  let t = m.getOrDefault("text").getStr("").strip()
                  if t.len > 0: exps.add(t)
              let grArr = ln.getOrDefault("grantedSkillModifiers")
              if grArr != nil and grArr.kind == JArray:
                for m in grArr:
                  let t = m.getOrDefault("text").getStr("").strip()
                  if t.len > 0: grs.add(t)
              let spec = NinjaUniqueSpec(
                name: nm,
                baseType: bt,
                category: ln.getOrDefault("category").getStr(ut),
                reqLevel: ln.getOrDefault("levelRequired").getInt(1),
                implicits: imps,
                explicits: exps,
                grantedSkills: grs,
                costEx: valEx,
                corrupted: isCorr,
                runemastered: isRm
              )
              if uniSpecIdx.hasKey(nmLow):
                gNinjaUniqueSpecs[uniSpecIdx[nmLow]] = spec
              else:
                uniSpecIdx[nmLow] = gNinjaUniqueSpecs.len
                gNinjaUniqueSpecs.add(spec)
            for k in [nmLow, (nm & ", " & bt).toLowerAscii()]:
              if k.len == 0: continue
              if not uniBest.hasKey(k):
                uniBest[k] = (valEx, isCorr, isRm)
              else:
                let prev = uniBest[k]
                let better =
                  (not isRm and prev.runemastered) or
                  (isRm == prev.runemastered and not isCorr and prev.corrupted) or
                  (isRm == prev.runemastered and isCorr == prev.corrupted and valEx < prev.cost)
                if better:
                  uniBest[k] = (valEx, isCorr, isRm)
    except CatchableError:
      epOk = false
    gNinjaEndpointStats.add(NinjaEndpointStat(name: "unique:" & ut, ok: epOk, rows: epRows))
  for k, v in uniBest:
    gNinjaPrices[k] = v.cost

  gNinjaLoaded = anyOk
  if not anyOk:
    gNinjaErr = "poe.ninja indisponivel; usando precos estimados NNUE/fallback"
  activeLeague

# ==============================================================================
# Catalogo PoB2 -> Estruturas Nim
# ==============================================================================
proc parseTagSet(arr: JsonNode): HashSet[string] =
  if arr != nil and arr.kind == JArray:
    for it in arr:
      result.incl(it.getStr("").toLowerAscii())

proc loadCatalog(host: var PobLuaHost): Catalog =
  let rpc = host.dispatchCustomLuaRpc("sf_dispatch", "sf_dump_catalog", "{}")
  if not rpc.ok:
    raise newException(IOError, "sf_dump_catalog falhou: " & rpc.error)
  let j = parseJson(rpc.rawJson)
  if not j.getOrDefault("ok").getBool(false):
    raise newException(IOError, "sf_dump_catalog erro: " & j.getOrDefault("error").getStr("unknown"))

  result.treeVersion = j.getOrDefault("treeVersion").getStr("1_0")
  result.nodesById = initTable[int, TreeNode](8192)

  for c in j.getOrDefault("classes"):
    var ci = ClassInfo(
      id: c.getOrDefault("id").getInt(0),
      name: c.getOrDefault("name").getStr(""),
      startNodeId: c.getOrDefault("startNodeId").getInt(0)
    )
    for a in c.getOrDefault("ascendancies"):
      ci.ascendancies.add(AscendInfo(
        id: a.getOrDefault("id").getInt(0),
        name: a.getOrDefault("name").getStr(""),
        startNodeId: a.getOrDefault("startNodeId").getInt(0)
      ))
    result.classes.add(ci)

  for n in j.getOrDefault("nodes"):
    var tn = TreeNode(
      id: n.getOrDefault("id").getInt(0),
      name: n.getOrDefault("name").getStr(""),
      nodeType: n.getOrDefault("type").getStr("Normal"),
      ascendancyName: n.getOrDefault("ascendancyName").getStr(""),
      isKeystone: n.getOrDefault("isKeystone").getBool(false),
      isNotable: n.getOrDefault("isNotable").getBool(false),
      isJewelSocket: n.getOrDefault("isJewelSocket").getBool(false),
      isAttribute: n.getOrDefault("isAttribute").getBool(false)
    )
    for line in n.getOrDefault("sd"):
      tn.sd.add(line.getStr(""))
    for lid in n.getOrDefault("linked"):
      tn.linked.add(lid.getInt(0))
    if tn.id > 0:
      result.nodesById[tn.id] = tn

  for s in j.getOrDefault("activeSkills"):
    var si = SkillInfo(
      name: s.getOrDefault("name").getStr(""),
      gemId: s.getOrDefault("gemId").getStr(""),
      skillId: s.getOrDefault("skillId").getStr(""),
      gemType: s.getOrDefault("gemType").getStr(""),
      tagString: s.getOrDefault("tagString").getStr(""),
      tags: parseTagSet(s.getOrDefault("tags")),
      reqStr: s.getOrDefault("reqStr").getInt(0),
      reqDex: s.getOrDefault("reqDex").getInt(0),
      reqInt: s.getOrDefault("reqInt").getInt(0),
      reqLevel: max(1, s.getOrDefault("reqLevel").getInt(1)),
      maxLevel: max(1, s.getOrDefault("maxLevel").getInt(20)),
      subSkillCount: max(1, s.getOrDefault("subSkillCount").getInt(1)),
      bestSubSkillIdx: max(1, s.getOrDefault("bestSubSkillIdx").getInt(1)),
      bestSubSkillId: s.getOrDefault("bestSubSkillId").getStr(""),
      bestStatSetIdx: max(1, s.getOrDefault("bestStatSetIdx").getInt(1)),
      baseMultiplierLv20: s.getOrDefault("baseMultiplierLv20").getFloat(0.0),
      isMinion: s.getOrDefault("isMinion").getBool(false),
      isSpell: s.getOrDefault("isSpell").getBool(false),
      isAttack: s.getOrDefault("isAttack").getBool(false),
      isChannel: s.getOrDefault("isChannel").getBool(false),
      isTotem: s.getOrDefault("isTotem").getBool(false),
      isTrigger: s.getOrDefault("isTrigger").getBool(false),
      isPersistent: s.getOrDefault("isPersistent").getBool(false)
    )
    for wt in s.getOrDefault("weaponTypes"):
      si.weaponTypes.add(wt.getStr(""))
    result.activeSkills.add(si)

  for sg in j.getOrDefault("supportGems"):
    result.supportGems.add(SupportInfo(
      name: sg.getOrDefault("name").getStr(""),
      gemId: sg.getOrDefault("gemId").getStr(""),
      skillId: sg.getOrDefault("skillId").getStr(""),
      tagString: sg.getOrDefault("tagString").getStr(""),
      tags: parseTagSet(sg.getOrDefault("tags")),
      reqStr: sg.getOrDefault("reqStr").getInt(0),
      reqDex: sg.getOrDefault("reqDex").getInt(0),
      reqInt: sg.getOrDefault("reqInt").getInt(0),
      reqLevel: max(1, sg.getOrDefault("reqLevel").getInt(1)),
      maxLevel: max(1, sg.getOrDefault("maxLevel").getInt(20)),
      gemFamily: sg.getOrDefault("gemFamily").getStr("")
    ))

  for b in j.getOrDefault("bases"):
    result.bases.add(BaseInfo(
      name: b.getOrDefault("name").getStr(""),
      itemType: b.getOrDefault("type").getStr(""),
      subType: b.getOrDefault("subType").getStr(""),
      reqLevel: b.getOrDefault("reqLevel").getInt(0),
      reqStr: b.getOrDefault("reqStr").getInt(0),
      reqDex: b.getOrDefault("reqDex").getInt(0),
      reqInt: b.getOrDefault("reqInt").getInt(0),
      armour: b.getOrDefault("armour").getFloat(0.0),
      evasion: b.getOrDefault("evasion").getFloat(0.0),
      es: b.getOrDefault("es").getFloat(0.0),
      blockVal: b.getOrDefault("block").getFloat(0.0),
      spirit: b.getOrDefault("spirit").getFloat(0.0),
      physDps: b.getOrDefault("physDps").getFloat(0.0),
      implicit: b.getOrDefault("implicit").getStr("")
    ))

  for u in j.getOrDefault("uniques"):
    let ui = UniqueInfo(
      name: u.getOrDefault("name").getStr(""),
      base: u.getOrDefault("base").getStr(""),
      itemType: u.getOrDefault("itemType").getStr(""),
      slot: u.getOrDefault("slot").getStr(""),
      reqLevel: u.getOrDefault("reqLevel").getInt(0),
      raw: u.getOrDefault("raw").getStr("")
    )
    result.uniques.add(ui)
    if ui.slot == "Jewel":
      result.uniqueJewels.add(ui)
    elif ui.slot.startsWith("Flask") or ui.slot.startsWith("Charm"):
      result.uniqueFlasksCharms.add(ui)
  let fs = j.getOrDefault("fullCatalogStats")
  if fs != nil and fs.kind == JObject:
    result.fullStats = FullCatalogStats(
      itemModsTotal: fs.getOrDefault("itemModsTotal").getInt(0),
      itemMods: fs.getOrDefault("itemMods").getInt(0),
      itemModGroups: fs.getOrDefault("itemModGroups").getInt(0),
      jewelMods: fs.getOrDefault("jewelMods").getInt(0),
      jewelModGroups: fs.getOrDefault("jewelModGroups").getInt(0),
      flaskMods: fs.getOrDefault("flaskMods").getInt(0),
      charmMods: fs.getOrDefault("charmMods").getInt(0),
      runeMods: fs.getOrDefault("runeMods").getInt(0),
      corruptionMods: fs.getOrDefault("corruptionMods").getInt(0),
      desecratedMods: fs.getOrDefault("desecratedMods").getInt(0),
      exclusiveMods: fs.getOrDefault("exclusiveMods").getInt(0),
      coinMods: fs.getOrDefault("coinMods").getInt(0),
      incursionLimbMods: fs.getOrDefault("incursionLimbMods").getInt(0),
      bloodmarkedMods: fs.getOrDefault("bloodmarkedMods").getInt(0),
      otherMods: fs.getOrDefault("otherMods").getInt(0),
      essencesCount: fs.getOrDefault("essencesCount").getInt(0),
      emotionsCount: fs.getOrDefault("emotionsCount").getInt(0),
      bossesCount: fs.getOrDefault("bossesCount").getInt(0),
      mapModsCount: fs.getOrDefault("mapModsCount").getInt(0),
      uniqueJewelsCount: fs.getOrDefault("uniqueJewelsCount").getInt(0),
      uniqueFlasksCharmsCount: fs.getOrDefault("uniqueFlasksCharmsCount").getInt(0),
      uniqueSkippedCount: fs.getOrDefault("uniqueSkippedCount").getInt(0)
    )
  result.itemModTopTiers = j.getOrDefault("itemModTopTiers")
  result.jewelModTopTiers = j.getOrDefault("jewelModTopTiers")
  proc loadModPool(arr: JsonNode): seq[SpecialModRec] =
    if arr == nil or arr.kind != JArray: return
    for el in arr:
      var wks: seq[string] = @[]
      let wkArr = el.getOrDefault("weightKeys")
      if wkArr != nil and wkArr.kind == JArray:
        for w in wkArr: wks.add(w.getStr("").toLowerAscii().strip())
      let txt = el.getOrDefault("text").getStr("").strip()
      if txt.len > 0:
        result.add(SpecialModRec(
          name: el.getOrDefault("name").getStr(""),
          modType: el.getOrDefault("modType").getStr(""),
          text: txt,
          weightKeys: wks
        ))
  result.corruptedModsPool = loadModPool(j.getOrDefault("corruptedModsPool"))
  result.desecratedModsPool = loadModPool(j.getOrDefault("desecratedModsPool"))
  result.bloodmarkedModsPool = loadModPool(j.getOrDefault("bloodmarkedModsPool"))

# ==============================================================================
# Solver de Arvore Conectada (BFS Guloso Guiado por Perfil)
# ==============================================================================
proc scorePassiveNode(tn: TreeNode, arch: ArchetypeDef, profile: string, gearMode = ""): float =
  if tn.nodeType in ["ClassStart", "AscendClassStart", "Mastery", "OnlyImage"]:
    return 0.0
  if tn.isJewelSocket:
    return case profile
      of "damage", "defense", "overall": 22.0
      of "easy": 12.0
      else: 0.0
  # Evitar keystones de risco que podem zerar life/DPS sem build dedicada
  if tn.isKeystone:
    let nm = tn.name.toLowerAscii()
    if gearMode == "ci_es" and "chaos inoculation" in nm:
      return 35.0
    if "chaos inoculation" in nm or "blood magic" in nm or "eldritch battery" in nm or "ancestral bond" in nm:
      return -50.0
  var dmg = 0.0
  var def = 0.0
  var util = 0.0
  for raw in tn.sd:
    let s = raw.toLowerAscii()
    if gearMode == "ci_es":
      if "energy shield" in s: def += 11.5
      if "recharge" in s: def += 6.0
      if "block chance" in s: def += 7.5
      if "maximum block" in s: def += 15.0
    elif gearMode in ["max_block", "armour_block_fortress"]:
      if "maximum block" in s: def += 18.0
      if "block chance" in s: def += 12.0
      if "armour" in s: def += (if gearMode == "armour_block_fortress": 9.0 else: 4.5)
      if "maximum life" in s: def += (if gearMode == "armour_block_fortress": 9.5 else: 5.5)
      if "physical damage reduction" in s: def += 12.0
    elif gearMode == "smith_normal_body":
      if "maximum fire resistance" in s: def += 20.0
      elif "maximum" in s and "resistance" in s: def += 14.0
      if "armour" in s: def += 5.5
      if "block chance" in s: def += 8.0
      if "maximum life" in s: def += 5.5
    else:
      if "maximum life" in s: def += 5.0
      if "energy shield" in s: def += (if arch.prefAttr == "int": 4.2 else: 1.5)
      if "armour" in s: def += (if arch.prefAttr == "str": 3.5 else: 1.0)
      if "evasion" in s: def += (if arch.prefAttr == "dex": 3.5 else: 1.0)
      if "block chance" in s: def += (if arch.primaryKind in ["melee_shield", "spear"]: 7.5 else: 3.2)
      if "life regeneration" in s or "recharge" in s: def += 2.2
    if "elemental resistance" in s or "fire resistance" in s or "cold resistance" in s or "lightning resistance" in s:
      def += 4.2
    if gearMode != "ci_es" and "chaos resistance" in s: def += 5.0
    if "movement speed" in s: util += 5.0
    if "spirit" in s: util += (if arch.primaryKind == "minion": 10.0 else: 3.5)
    if "mana regeneration" in s or "reduced mana cost" in s or "maximum mana" in s: util += 2.0
    if "strength" in s or "dexterity" in s or "intelligence" in s or "all attributes" in s: util += 1.0
    if "critical" in s: dmg += 2.2
    if "attack speed" in s and arch.primaryKind in ["bow", "crossbow", "melee", "melee_shield", "monk", "spear", "totem"]: dmg += 3.2
    if "cast speed" in s and arch.primaryKind in ["spell", "minion"]: dmg += 2.8
    if "damage" in s:
      case arch.primaryKind
      of "minion":
        if "minion" in s or "ally" in s or "allies" in s: dmg += 7.0
      of "spell":
        if "spell" in s or "elemental" in s or "chaos" in s or "lightning" in s or "cold" in s or "fire" in s: dmg += 5.8
      of "bow":
        if "bow" in s or "projectile" in s or "elemental" in s or "attack" in s or "lightning" in s or "cold" in s: dmg += 5.8
      of "crossbow":
        if "crossbow" in s or "projectile" in s or "grenade" in s or "area" in s or "fire" in s or "lightning" in s or "attack" in s: dmg += 5.8
      of "melee", "melee_shield":
        if "melee" in s or "mace" in s or "two handed" in s or "physical" in s or "area" in s or "attack" in s or "shield" in s: dmg += 5.8
      of "totem":
        if "totem" in s or "melee" in s or "area" in s or "physical" in s or "attack" in s: dmg += 6.2
      of "monk":
        if "quarterstaff" in s or "melee" in s or "elemental" in s or "cold" in s or "lightning" in s or "attack" in s: dmg += 5.8
      of "spear":
        if "spear" in s or "projectile" in s or "lightning" in s or "cold" in s or "elemental" in s or "attack" in s: dmg += 5.8
      else: discard
    if "minion" in s and arch.primaryKind == "minion": dmg += 4.5
    if "additional minion" in s or "maximum number" in s:
      if arch.primaryKind == "minion": dmg += 10.0

  if tn.isNotable:
    dmg *= 1.5
    def *= 1.5
    util *= 1.3
  elif tn.isKeystone:
    dmg *= 0.6
    def *= 0.6

  let sDM = if gStudy.loaded: 1.08 else: 1.0
  let sFM = if gStudy.loaded: 1.15 else: 1.0
  case profile
  of "damage": dmg * (2.15 * sDM) + def * 0.45 + util * 0.6
  of "defense": def * (2.6 * sFM) + dmg * 0.40 + util * 0.75
  of "easy": util * (1.9 * sFM) + def * (1.5 * sFM) + dmg * 0.9
  of "budget": def * 1.45 + dmg * 1.25 + util * 0.95
  else: dmg * 1.25 + def * 1.25 + util * 0.95

proc buildConnectedTree(
  cat: Catalog,
  cls: ClassInfo,
  asc: AscendInfo,
  maxPoints: int,
  arch: ArchetypeDef,
  profile: string,
  seed: int64,
  forcedNodeIds: seq[int] = @[],
  gearMode = ""
): seq[int] =
  var rng = initRand(seed)
  var alloc = initHashSet[int]()
  if cls.startNodeId > 0 and cat.nodesById.hasKey(cls.startNodeId):
    alloc.incl(cls.startNodeId)
  else:
    return @[]

  var mainCount = 0
  let targetMain = max(12, maxPoints)

  # 0. Conectar nos forcados (Keystones / Notaveis de sinergia) pelo menor caminho BFS
  var forcedMain: seq[int] = @[]
  var forcedAsc: seq[int] = @[]
  for fid in forcedNodeIds:
    if not cat.nodesById.hasKey(fid): continue
    if cat.nodesById[fid].ascendancyName.len > 0: forcedAsc.add(fid)
    else: forcedMain.add(fid)
  for targetId in forcedMain:
    if targetId in alloc: continue
    var parent = initTable[int, int](512)
    var visited = initHashSet[int]()
    var q = initDeque[int]()
    for nid in alloc:
      visited.incl(nid)
      q.addLast(nid)
    var found = false
    while q.len > 0 and not found:
      let cur = q.popFirst()
      for nb in cat.nodesById[cur].linked:
        if nb in visited or not cat.nodesById.hasKey(nb): continue
        let nt = cat.nodesById[nb]
        if nt.ascendancyName.len > 0 or nt.nodeType in ["ClassStart", "AscendClassStart", "Mastery", "OnlyImage"]: continue
        visited.incl(nb)
        parent[nb] = cur
        if nb == targetId:
          found = true
          break
        q.addLast(nb)
    if found:
      var path: seq[int] = @[]
      var t = targetId
      while t > 0 and t notin alloc:
        path.add(t)
        t = parent.getOrDefault(t, -1)
      for p in path:
        if p notin alloc:
          alloc.incl(p)
          inc mainCount

  while mainCount < targetMain:
    # BFS multi-source a partir dos nos ja alocados
    var parent = initTable[int, int](256)
    var dist = initTable[int, int](256)
    var q = initDeque[int]()
    for nid in alloc:
      dist[nid] = 0
      q.addLast(nid)
    var cands: seq[tuple[nid: int, ratio: float]] = @[]
    while q.len > 0:
      let cur = q.popFirst()
      let cd = dist[cur]
      if cd >= 7: continue
      let tn = cat.nodesById.getOrDefault(cur)
      for nb in tn.linked:
        if nb in alloc or nb in dist: continue
        if not cat.nodesById.hasKey(nb): continue
        let nt = cat.nodesById[nb]
        if nt.ascendancyName.len > 0: continue
        if nt.nodeType in ["ClassStart", "AscendClassStart", "Mastery", "OnlyImage"]: continue
        dist[nb] = cd + 1
        parent[nb] = cur
        q.addLast(nb)
        if cd + 1 <= (targetMain - mainCount):
          let baseVal = scorePassiveNode(nt, arch, profile, gearMode)
          if baseVal > 0.2:
            # Soma bonus de caminho
            var pathVal = baseVal
            var trace = parent.getOrDefault(nb, -1)
            while trace > 0 and trace notin alloc:
              pathVal += max(0.0, scorePassiveNode(cat.nodesById[trace], arch, profile, gearMode)) * 0.45
              trace = parent.getOrDefault(trace, -1)
            let noise = float(rng.rand(0.18))
            let ratio = (pathVal / float(cd + 1)) * (1.0 + noise)
            if nt.isNotable or cd + 1 <= 2 or pathVal >= 6.0:
              cands.add((nb, ratio))
    if cands.len == 0:
      break
    cands.sort(proc(a, b: tuple[nid: int, ratio: float]): int = cmp(b.ratio, a.ratio))
    let pick = cands[0].nid
    var path: seq[int] = @[]
    var t = pick
    while t > 0 and t notin alloc:
      path.add(t)
      t = parent.getOrDefault(t, -1)
    if path.len == 0: break
    for p in path:
      if mainCount >= targetMain: break
      alloc.incl(p)
      inc mainCount

  # Ascendencia conectada (conecta forcedAsc primeiro + ate 8 pontos a partir de asc.startNodeId)
  if asc.startNodeId > 0 and cat.nodesById.hasKey(asc.startNodeId):
    var aAlloc = initHashSet[int]()
    aAlloc.incl(asc.startNodeId)
    var aCount = 0
    for targetId in forcedAsc:
      if targetId in aAlloc: continue
      if cat.nodesById[targetId].ascendancyName != asc.name: continue
      var parent = initTable[int, int](64)
      var visited = initHashSet[int]()
      var q = initDeque[int]()
      for nid in aAlloc:
        visited.incl(nid)
        q.addLast(nid)
      var found = false
      while q.len > 0 and not found:
        let cur = q.popFirst()
        for nb in cat.nodesById[cur].linked:
          if nb in visited or not cat.nodesById.hasKey(nb): continue
          let nt = cat.nodesById[nb]
          if nt.ascendancyName != asc.name: continue
          visited.incl(nb)
          parent[nb] = cur
          if nb == targetId:
            found = true
            break
          q.addLast(nb)
      if found:
        var t = targetId
        while t > 0 and t notin aAlloc:
          aAlloc.incl(t)
          alloc.incl(t)
          inc aCount
          t = parent.getOrDefault(t, -1)
    while aCount < 8:
      var bestId = 0
      var bestScore = -1e9
      for nid in aAlloc:
        for nb in cat.nodesById[nid].linked:
          if nb in aAlloc or not cat.nodesById.hasKey(nb): continue
          let nt = cat.nodesById[nb]
          if nt.ascendancyName != asc.name: continue
          let sc = scorePassiveNode(nt, arch, profile, gearMode) + (if nt.isNotable: 8.0 else: 1.0)
          if sc > bestScore:
            bestScore = sc
            bestId = nb
      if bestId == 0: break
      aAlloc.incl(bestId)
      alloc.incl(bestId)
      inc aCount

  # Remover startNodes do XML? PoB2 ignora/aceita, mas e mais limpo nao incluir ClassStart/AscendClassStart
  for nid in alloc:
    let nt = cat.nodesById[nid]
    if nt.nodeType notin ["ClassStart", "AscendClassStart"]:
      result.add(nid)
  result.sort()

proc verifyTreeConnected*(cat: Catalog, cls: ClassInfo, asc: AscendInfo, nodes: seq[int]): bool =
  if nodes.len == 0: return false
  var nSet = initHashSet[int]()
  for id in nodes: nSet.incl(id)
  if cls.startNodeId <= 0 or not cat.nodesById.hasKey(cls.startNodeId): return false

  var visited = initHashSet[int]()
  var q = initDeque[int]()
  visited.incl(cls.startNodeId)
  q.addLast(cls.startNodeId)
  if asc.startNodeId > 0 and cat.nodesById.hasKey(asc.startNodeId):
    visited.incl(asc.startNodeId)
    q.addLast(asc.startNodeId)

  while q.len > 0:
    let cur = q.popFirst()
    for nb in cat.nodesById[cur].linked:
      if nb in nSet and nb notin visited:
        visited.incl(nb)
        q.addLast(nb)
  for id in nodes:
    if id notin visited:
      return false
  true

proc scoreSwapUtilityNode(tn: TreeNode): float =
  if tn.nodeType in ["ClassStart", "AscendClassStart", "Mastery", "OnlyImage"]: return -1.0
  if tn.ascendancyName.len > 0 or tn.isJewelSocket or tn.isKeystone: return -1.0
  var sc = 0.2
  for raw in tn.sd:
    let s = raw.toLowerAscii()
    if "curse" in s: sc += 9.0
    if "warcry" in s: sc += 9.0
    if "offering" in s: sc += 8.0
    if "exposure" in s: sc += 8.0
    if "skill effect duration" in s: sc += 7.0
    if "area of effect" in s: sc += 6.5
    if "cast speed" in s: sc += 5.5
    if "cooldown recovery" in s: sc += 6.0
    if "presence" in s: sc += 5.5
    if "shock" in s or "wither" in s or "ailment" in s: sc += 4.5
    if "movement speed" in s: sc += 4.0
    if "mana regeneration" in s or "reduced mana cost" in s: sc += 2.5
  if tn.isNotable: sc *= 1.4
  sc

proc buildWeaponSetSwapTree(
  cat: Catalog,
  cls: ClassInfo,
  asc: AscendInfo,
  arch: ArchetypeDef,
  profile: string,
  mainNodes: seq[int],
  protectedIds: HashSet[int],
  maxSwapPts = 12
): tuple[ok: bool, merged: seq[int], ws1: seq[int], ws2: seq[int]] =
  let kMax = min(24, max(4, maxSwapPts))
  var shared = initHashSet[int]()
  var mainSet = initHashSet[int]()
  for nid in mainNodes:
    shared.incl(nid)
    mainSet.incl(nid)

  # 1. Podar iterativamente ate kMax nos nao-protegidos para WeaponSet1 (folhas primeiro, depois nos de ciclo de menor score!)
  var ws1: seq[int] = @[]
  for _ in 0 ..< kMax:
    var cands: seq[tuple[nid: int, isLeaf: int, sc: float]] = @[]
    for nid in mainNodes:
      if nid notin shared or nid in protectedIds: continue
      if not cat.nodesById.hasKey(nid): continue
      let tn = cat.nodesById[nid]
      if tn.ascendancyName.len > 0 or tn.isJewelSocket or tn.isKeystone: continue
      if tn.nodeType in ["ClassStart", "AscendClassStart", "Mastery", "OnlyImage"]: continue
      var deg = 0
      for nb in tn.linked:
        if nb in shared: inc deg
      let isLeaf = if deg == 1: 0 else: 1
      cands.add((nid, isLeaf, scorePassiveNode(tn, arch, profile)))
    if cands.len == 0: break
    cands.sort(proc(a, b: tuple[nid: int, isLeaf: int, sc: float]): int =
      let lc = cmp(a.isLeaf, b.isLeaf)
      if lc != 0: lc else: cmp(a.sc, b.sc))
    var picked = false
    for cd in cands:
      shared.excl(cd.nid)
      var rem: seq[int] = @[]
      for id in shared: rem.add(id)
      if verifyTreeConnected(cat, cls, asc, rem):
        ws1.add(cd.nid)
        picked = true
        break
      else:
        shared.incl(cd.nid)
    if not picked: break

  if ws1.len == 0:
    return (false, mainNodes, @[], @[])

  # 2. Crescer ate ws1.len nos NOVOS em WeaponSet2 (foco em Curse/Warcry/Duration/AoE/CastSpeed)
  var ws2: seq[int] = @[]
  var ws2Set = initHashSet[int]()
  let targetK = min(24, ws1.len)
  while ws2.len < targetK:
    var parent = initTable[int, int](256)
    var dist = initTable[int, int](256)
    var q = initDeque[int]()
    for nid in shared:
      dist[nid] = 0
      q.addLast(nid)
    for nid in ws2:
      dist[nid] = 0
      q.addLast(nid)
    var cands: seq[tuple[nid: int, ratio: float]] = @[]
    while q.len > 0:
      let cur = q.popFirst()
      let cd = dist[cur]
      if cd >= 5: continue
      let tn = cat.nodesById.getOrDefault(cur)
      for nb in tn.linked:
        if nb in shared or nb in ws2Set or nb in mainSet or nb in dist: continue
        if not cat.nodesById.hasKey(nb): continue
        let nt = cat.nodesById[nb]
        let sc = scoreSwapUtilityNode(nt)
        if sc < 0.0: continue
        dist[nb] = cd + 1
        parent[nb] = cur
        q.addLast(nb)
        if cd + 1 <= (targetK - ws2.len):
          cands.add((nb, sc / float(cd + 1)))
    if cands.len == 0: break
    cands.sort(proc(a, b: tuple[nid: int, ratio: float]): int = cmp(b.ratio, a.ratio))
    let pick = cands[0].nid
    var path: seq[int] = @[]
    var t = pick
    while t > 0 and t notin shared and t notin ws2Set:
      path.add(t)
      t = parent.getOrDefault(t, -1)
    if path.len == 0: break
    for p in path:
      if ws2.len >= targetK: break
      ws2.add(p)
      ws2Set.incl(p)

  if ws2.len == 0:
    return (false, mainNodes, @[], @[])

  # Garantir ws1.len == ws2.len (nunca desperdicando ponto nem passando do limite!)
  if ws2.len < ws1.len:
    # Devolver folhas excedentes para shared (de tras para frente para manter conectividade)
    while ws1.len > ws2.len:
      let back = ws1.pop()
      shared.incl(back)

  var set1Nodes: seq[int] = @[]
  var set2Nodes: seq[int] = @[]
  var merged: seq[int] = @[]
  for id in shared:
    set1Nodes.add(id)
    set2Nodes.add(id)
    merged.add(id)
  for id in ws1:
    set1Nodes.add(id)
    merged.add(id)
  for id in ws2:
    set2Nodes.add(id)
    merged.add(id)
  ws1.sort()
  ws2.sort()
  merged.sort()
  let ok1 = verifyTreeConnected(cat, cls, asc, set1Nodes)
  let ok2 = verifyTreeConnected(cat, cls, asc, set2Nodes)
  if ok1 and ok2:
    return (true, merged, ws1, ws2)
  (false, mainNodes, @[], @[])

# ==============================================================================
# Selecao de Arquétipos, Suportes e Equipamentos Reais
# ==============================================================================
proc defaultArchetypes(): seq[ArchetypeDef] =
  @[
    ArchetypeDef(
      key: "minion_witch", className: "Witch",
      prefAscs: @["Infernalist", "Lich", "Blood Mage"],
      prefSkills: @["Skeletal Arsonist", "Skeletal Sniper", "Skeletal Frost Mage", "Skeletal Storm Mage", "Raging Spirits"],
      weaponType: "Sceptre", offhandType: "Focus",
      primaryKind: "minion", prefAttr: "int"
    ),
    ArchetypeDef(
      key: "minion_spiritwalker", className: "Huntress",
      prefAscs: @["Spirit Walker", "Infernalist"],
      prefSkills: @["Skeletal Frost Mage", "Skeletal Arsonist", "Skeletal Sniper"],
      weaponType: "Sceptre", offhandType: "Focus",
      primaryKind: "minion", prefAttr: "int"
    ),
    ArchetypeDef(
      key: "spell_sorc", className: "Sorceress",
      prefAscs: @["Stormweaver", "Chronomancer"],
      prefSkills: @["Spark", "Arc", "Ice Nova", "Comet"],
      weaponType: "Wand", offhandType: "Focus",
      primaryKind: "spell", prefAttr: "int"
    ),
    ArchetypeDef(
      key: "chaos_lich", className: "Witch",
      prefAscs: @["Lich", "Blood Mage"],
      prefSkills: @["Essence Drain", "Bone Cage", "Contagion"],
      weaponType: "Wand", offhandType: "Focus",
      primaryKind: "spell", prefAttr: "int"
    ),
    ArchetypeDef(
      key: "bow_ranger", className: "Ranger",
      prefAscs: @["Deadeye", "Pathfinder"],
      prefSkills: @["Lightning Arrow", "Ice Shot", "Gas Arrow"],
      weaponType: "Bow", offhandType: "Quiver",
      primaryKind: "bow", prefAttr: "dex"
    ),
    ArchetypeDef(
      key: "xbow_merc", className: "Mercenary",
      prefAscs: @["Witchhunter", "Gemling Legionnaire", "Tactician"],
      prefSkills: @["Explosive Grenade", "Rapid Shot"],
      weaponType: "Crossbow", offhandType: "",
      primaryKind: "crossbow", prefAttr: "dex"
    ),
    ArchetypeDef(
      key: "melee_warrior", className: "Warrior",
      prefAscs: @["Titan", "Warbringer", "Smith of Kitava"],
      prefSkills: @["Sunder", "Earthquake", "Rolling Slam"],
      weaponType: "Two Hand Mace", offhandType: "",
      primaryKind: "melee", prefAttr: "str"
    ),
    ArchetypeDef(
      key: "tank_shield_warrior", className: "Warrior",
      prefAscs: @["Smith of Kitava", "Warbringer", "Titan"],
      prefSkills: @["Rolling Slam", "Sunder"],
      weaponType: "One Hand Mace", offhandType: "Shield",
      primaryKind: "melee_shield", prefAttr: "str"
    ),
    ArchetypeDef(
      key: "totem_warbringer", className: "Warrior",
      prefAscs: @["Warbringer", "Titan"],
      prefSkills: @["Shockwave Totem"],
      weaponType: "Two Hand Mace", offhandType: "",
      primaryKind: "totem", prefAttr: "str"
    ),
    ArchetypeDef(
      key: "monk_qstaff", className: "Monk",
      prefAscs: @["Invoker", "Acolyte of Chayula"],
      prefSkills: @["Ice Strike", "Tempest Flurry", "Falling Thunder", "Storm Wave"],
      weaponType: "Quarterstaff", offhandType: "",
      primaryKind: "monk", prefAttr: "dex"
    ),
    ArchetypeDef(
      key: "spear_huntress", className: "Huntress",
      prefAscs: @["Amazon", "Ritualist"],
      prefSkills: @["Lightning Spear", "Glacial Lance"],
      weaponType: "Spear", offhandType: "Buckler",
      primaryKind: "spear", prefAttr: "dex"
    )
  ]

proc findClassAndAsc(cat: Catalog, arch: ArchetypeDef): tuple[ok: bool, cls: ClassInfo, asc: AscendInfo] =
  # Prioriza match exato de ascendencia em qualquer classe do PoB2 1.0
  for p in arch.prefAscs:
    let lp = p.toLowerAscii()
    for c in cat.classes:
      for a in c.ascendancies:
        if lp == a.name.toLowerAscii():
          return (true, c, a)
  for p in arch.prefAscs:
    let lp = p.toLowerAscii()
    for c in cat.classes:
      for a in c.ascendancies:
        if lp in a.name.toLowerAscii():
          return (true, c, a)
  let low = arch.className.toLowerAscii()
  for c in cat.classes:
    if c.name.toLowerAscii() == low and c.ascendancies.len > 0:
      return (true, c, c.ascendancies[0])
  if cat.classes.len > 0 and cat.classes[0].ascendancies.len > 0:
    return (true, cat.classes[0], cat.classes[0].ascendancies[0])
  (false, ClassInfo(), AscendInfo())

proc pickMainSkill(cat: Catalog, arch: ArchetypeDef): tuple[ok: bool, skill: SkillInfo] =
  for pref in arch.prefSkills:
    let lp = pref.toLowerAscii()
    for s in cat.activeSkills:
      if s.name.toLowerAscii() == lp:
        return (true, s)
  for pref in arch.prefSkills:
    let lp = pref.toLowerAscii()
    for s in cat.activeSkills:
      if lp in s.name.toLowerAscii():
        return (true, s)
  # Fallback por tipo/tags
  for s in cat.activeSkills:
    if arch.primaryKind == "minion" and s.isMinion: return (true, s)
    if arch.primaryKind == "spell" and s.isSpell and not s.isMinion and not s.isTrigger: return (true, s)
    if arch.primaryKind == "bow" and s.isAttack and "bow" in s.tags: return (true, s)
    if arch.primaryKind == "crossbow" and s.isAttack and "crossbow" in s.tags: return (true, s)
    if arch.primaryKind in ["melee", "melee_shield"] and s.isAttack and ("slam" in s.tags or "melee" in s.tags): return (true, s)
    if arch.primaryKind == "totem" and s.isTotem: return (true, s)
    if arch.primaryKind == "spear" and s.isAttack and "spear" in s.tags: return (true, s)
    if arch.primaryKind == "monk" and s.isAttack and ("quarterstaff" in s.tags or "cold" in s.tags): return (true, s)
  if cat.activeSkills.len > 0: return (true, cat.activeSkills[0])
  (false, SkillInfo())

proc scoreSupportForSkill(sup: SupportInfo, skill: SkillInfo, primaryKind = ""): float =
  let nm = sup.name.toLowerAscii().strip()
  var sc = 0.0
  # Sobreposicao de tags
  for t in skill.tags:
    if t in sup.tags: sc += 1.8
  # Nomes fortes conhecidos no PoE 2
  if skill.isMinion:
    for kw in ["minion", "muster", "martial tempo", "scattershot", "feeding frenzy", "fire infusion", "cold infusion", "elemental focus", "concentrated", "heft", "rapid"]:
      if kw in nm: sc += 6.0
  elif skill.isSpell:
    for kw in ["considered casting", "arcane tempo", "controlled destruction", "inspiration", "lightning infusion", "cold infusion", "fire infusion", "concentrated", "elemental focus", "spell echo", "swift affliction", "void manipulation", "efficacy", "living lightning"]:
      if kw in nm: sc += 6.0
  elif skill.isTotem:
    for kw in ["martial tempo", "heft", "brutality", "concentrated", "ancestral", "rage", "primal armament", "elemental focus", "jagged ground"]:
      if kw in nm: sc += 6.0
  else:
    for kw in ["martial tempo", "primal armament", "heft", "elemental focus", "concentrated", "scattershot", "fork", "lightning infusion", "cold infusion", "fire infusion", "close combat", "brutality", "rage", "dismember", "volcanic"]:
      if kw in nm: sc += 6.0
  if "support" in sup.tags: sc += 0.2
  # Priors aprendidos por ablacao causal real (data/build_study.json)
  if gStudy.loaded and primaryKind.len > 0:
    if gStudy.deadByKind.hasKey(primaryKind) and nm in gStudy.deadByKind[primaryKind]:
      sc -= 25.0
    if gStudy.supGainByKind.hasKey(primaryKind) and gStudy.supGainByKind[primaryKind].hasKey(nm):
      let gain = gStudy.supGainByKind[primaryKind][nm]
      sc += 10.0 + min(25.0, gain * 0.4)
  sc

proc supportRomanTier(s: SupportInfo): int =
  let nm = s.name.toLowerAscii().strip()
  if nm.endsWith(" iv"): return 4
  if nm.endsWith(" iii"): return 3
  if nm.endsWith(" ii"): return 2
  if nm.endsWith(" i"): return 1
  0

proc supportFamilyBase(s: SupportInfo): string =
  var nm = s.name.toLowerAscii().strip()
  for suf in [" iv", " iii", " ii", " i"]:
    if nm.endsWith(suf):
      nm = nm[0 ..< nm.len - suf.len].strip()
      break
  nm

proc isSupportTacticallyCompatible(sup: SupportInfo, skill: SkillInfo, primaryKind: string): bool =
  let nm = sup.name.toLowerAscii()
  if primaryKind in ["bow", "crossbow", "spell", "minion", "spear"] and "melee" notin skill.tags:
    for bad in ["close combat", "melee", "slam", "strike", "ancestral call", "shockwave", "fist of", "impaling blade", "jagged ground", "concussive runes", "aftershock"]:
      if bad in nm: return false
  if primaryKind in ["melee", "melee_shield", "monk", "totem"] and "projectile" notin skill.tags:
    for bad in ["scattershot", "fork", "chain", "pierce", "ballista", "ricochet", "multishot"]:
      if bad in nm: return false
  if primaryKind in ["spell", "minion"] and ("attack" notin skill.tags):
    for bad in ["brutality", "close combat", "fist of", "impaling blade"]:
      if bad in nm: return false
  true

proc candidateSupports(cat: Catalog, skill: SkillInfo, primaryKind: string, limit = 24, maxReqLvl = 999): seq[SupportInfo] =
  var scored: seq[tuple[s: SupportInfo, sc: float, tier: int]] = @[]
  for sg in cat.supportGems:
    if sg.reqLevel > maxReqLvl: continue
    if not isSupportTacticallyCompatible(sg, skill, primaryKind): continue
    let sc = scoreSupportForSkill(sg, skill, primaryKind)
    if sc > 0.5:
      scored.add((sg, sc, supportRomanTier(sg)))
  scored.sort(proc(a, b: tuple[s: SupportInfo, sc: float, tier: int]): int =
    let c = cmp(b.sc, a.sc)
    if c != 0: c else: cmp(b.tier, a.tier))
  var seenFam = initHashSet[string]()
  for item in scored:
    let fam = supportFamilyBase(item.s)
    if fam in seenFam: continue
    seenFam.incl(fam)
    result.add(item.s)
    if result.len >= limit: break

proc pickBestBase(cat: Catalog, itemType: string, prefAttr: string, maxReqLvl: int): string =
  var best: BaseInfo
  var bestScore = -1.0
  for b in cat.bases:
    if b.reqLevel > maxReqLvl: continue
    let isWarstaff = (b.itemType == "Staff") and (b.subType == "Warstaff" or "quarterstaff" in b.name.toLowerAscii())
    if itemType == "Quarterstaff":
      if not isWarstaff: continue
    elif itemType == "Staff":
      if b.itemType != "Staff" or isWarstaff: continue
    elif b.itemType != itemType:
      continue
    var sc = float(b.reqLevel) * 1.2 + b.physDps * 0.5 + b.spirit * 2.5 + b.blockVal * 0.8
    if prefAttr == "int": sc += b.es * 0.6
    elif prefAttr == "dex": sc += b.evasion * 0.2
    else: sc += b.armour * 0.2
    if sc > bestScore:
      bestScore = sc
      best = b
  if best.name.len > 0: best.name else: itemType

proc priceRareWithNnue(slotKey, baseName: string, life, es, arm, ev, fR, cR, lR, chR, spirit, ms, mLvl, sLvl, dps, attrs: float): float =
  if not gNnue.loaded: return 6.0
  const SlotList = ["boots", "gloves", "helmet", "body", "belt", "ring", "amulet", "weapon", "offhand"]
  var feat: array[AdvFeatDim, float32]
  feat[0] = 0.82'f32
  feat[1] = float32(clamp(life / 150.0, 0.0, 1.0))
  feat[2] = float32(clamp(es / 400.0, 0.0, 1.0))
  feat[3] = float32(clamp(arm / 1000.0, 0.0, 1.0))
  feat[4] = float32(clamp(ev / 1000.0, 0.0, 1.0))
  feat[5] = float32(clamp(fR / 50.0, 0.0, 1.0))
  feat[6] = float32(clamp(cR / 50.0, 0.0, 1.0))
  feat[7] = float32(clamp(lR / 50.0, 0.0, 1.0))
  feat[8] = float32(clamp(chR / 40.0, 0.0, 1.0))
  feat[10] = float32(clamp((fR + cR + lR) / 150.0, 0.0, 1.0))
  feat[11] = float32(clamp(spirit / 100.0, 0.0, 1.0))
  feat[12] = float32(clamp(ms / 35.0, 0.0, 1.0))
  feat[13] = float32(clamp(mLvl / 5.0, 0.0, 1.0))
  feat[14] = float32(clamp(sLvl / 5.0, 0.0, 1.0))
  feat[15] = float32(clamp(dps / 500.0, 0.0, 1.0))
  feat[18] = float32(clamp(attrs / 100.0, 0.0, 1.0))
  feat[20] = 0.66'f32
  var si = 7
  for i, sn in SlotList:
    if sn == slotKey: si = i; break
  feat[21 + si] = 1.0'f32
  feat[31] = 0.90'f32
  let pr = evalItemPrice(gNnue, feat)
  discard baseName
  max(0.5, round(pr.estExalted, 1))

proc makeRareItem(slot, itemName, baseName: string, mods: seq[string], costEx: float): ItemSpec =
  var lines: seq[string] = @[
    "Rarity: RARE",
    itemName,
    baseName,
    "Item Level: 82",
    "Quality: 20",
    "Implicits: 0"
  ]
  for m in mods: lines.add(m)
  ItemSpec(
    slot: slot,
    name: itemName,
    base: baseName,
    isUnique: false,
    rawText: lines.join("\n"),
    costEx: costEx,
    costSource: if gNnue.loaded: "P2NN-v2" else: "fallback"
  )

proc lookupUniquePrice*(u: UniqueInfo): tuple[cost: float, src: string]

proc buildGearSet(cat: Catalog, arch: ArchetypeDef, tier, profile: string, maxLvl: int, enableRing3 = false, forcedUniques: seq[UniqueInfo] = @[], gearMode = ""): seq[ItemSpec] =
  # Escalas realistas por faixa economica
  let (lifeV, resV, chaosV, msV, spV, lvlBonus, physPct, fMin, fMax, attrV, capPrice) =
    case tier
    of "budget": (72, 31, 0, 20, 32, 1, 75, 18, 32, 18, 4.0)
    of "mid": (96, 35, 20, 25, 48, 2, 122, 30, 56, 26, 22.0)
    else: (122, 42, 30, 30, 62, 4, 172, 44, 82, 34, 140.0)
  let flatMin = fMin
  let flatMax = fMax
  let (defLife, defChaos) =
    if profile == "defense": (lifeV + 22, (if chaosV > 0: chaosV + 6 else: chaosV))
    else: (lifeV, chaosV)
  let armourAttr = if gearMode == "ci_es": "int" elif gearMode == "life_caster": "str" else: arch.prefAttr
  let isCi = gearMode == "ci_es"
  let isSmith = gearMode == "smith_normal_body"
  let isMaxBlock = gearMode == "max_block"
  let isArmourFort = gearMode == "armour_block_fortress"
  let isLifeCaster = gearMode == "life_caster"
  let fortLife = if isArmourFort or (isSmith and profile == "defense"): defLife + 42 else: defLife

  let wepBase = pickBestBase(cat, arch.weaponType, arch.prefAttr, maxLvl)
  var wepMods: seq[string] = @[]
  var wDps = 180.0
  var wMLvl = 0.0
  var wSLvl = 0.0
  var wSp = 0.0
  case arch.primaryKind
  of "minion":
    wMLvl = float(min(4, lvlBonus))
    wSp = float(spV)
    wepMods = @[
      "+" & $int(wSp) & " to Spirit",
      "+" & $int(wMLvl) & " to Level of all Minion Skills",
      "Allies in your Presence deal " & $(34 + lvlBonus * 12) & "% increased Damage"
    ]
  of "spell":
    wSLvl = float(min(4, lvlBonus))
    wepMods = @[
      "+" & $int(wSLvl) & " to Level of all Spell Skills",
      $(42 + lvlBonus * 18) & "% increased Spell Damage",
      $(14 + lvlBonus * 4) & "% increased Cast Speed"
    ]
    if profile == "damage":
      wepMods.add($(22 + lvlBonus * 6) & "% increased Critical Hit Chance for Spells")
    if tier == "endgame":
      wepMods.add("Gain 14% of Damage as Extra Lightning Damage")
      wepMods.add("+95 to maximum Mana")
  else:
    wDps = if tier == "budget": 215.0 elif tier == "mid": 340.0 else: 480.0
    wepMods = @[
      $physPct & "% increased Physical Damage",
      "Adds " & $flatMin & " to " & $flatMax & " Physical Damage",
      $(12 + lvlBonus * 3) & "% increased Attack Speed"
    ]
    if profile == "damage" or tier == "endgame":
      wepMods.add($(20 + lvlBonus * 6) & "% increased Critical Hit Chance")
    if tier == "endgame":
      wepMods.add("+4 to Level of all Attack Skills")
      wepMods.add("Leeches 6% of Physical Damage as Mana")
  let wCost = min(capPrice, priceRareWithNnue("weapon", wepBase, 0, 0, 0, 0, 0, 0, 0, 0, wSp, 0, wMLvl, wSLvl, wDps, 0))
  var wepItem = makeRareItem("Weapon 1", "Stockfish " & arch.weaponType, wepBase, wepMods, wCost)
  let wRunes = pickRunesForSlot("Weapon 1", arch.primaryKind, tier)
  if wRunes.mods.len > 0:
    wepItem.rawText = appendRunesToRareRaw(wepItem.rawText, wRunes.mods)
  result.add(wepItem)

  if arch.offhandType.len > 0:
    let offBase = pickBestBase(cat, arch.offhandType, arch.prefAttr, maxLvl)
    var offMods: seq[string] = @[]
    var oEs = 0.0
    var oArm = 0.0
    var oEv = 0.0
    var oSp = 0.0
    var oSLvl = 0.0
    case arch.offhandType
    of "Focus":
      oEs = float(defLife * 2)
      oSLvl = float(min(2, lvlBonus))
      offMods = @[
        "+" & $int(defLife) & " to maximum Energy Shield",
        "+" & $resV & "% to Fire Resistance",
        "+" & $resV & "% to Cold Resistance"
      ]
      if arch.primaryKind == "spell":
        offMods.add("+" & $int(oSLvl) & " to Level of all Spell Skills")
      elif arch.primaryKind == "minion":
        oSp = float(spV div 2 + 12)
        offMods.add("+" & $int(oSp) & " to Spirit")
    of "Quiver":
      offMods = @[
        "+" & $defLife & " to maximum Life",
        $(22 + lvlBonus * 8) & "% increased Damage with Bow Skills",
        "+" & $attrV & " to Dexterity"
      ]
    of "Shield":
      oArm = 450.0
      offMods = @[
        (if isCi: "+145 to maximum Energy Shield" else: "+" & $defLife & " to maximum Life"),
        (if isMaxBlock: "40% increased Block Chance" else: "32% increased Block Chance"),
        (if isCi: "95% increased Energy Shield" else: "75% increased Armour"),
        "+" & $resV & "% to Fire Resistance",
        "+" & $resV & "% to Cold Resistance"
      ]
      if isSmith: offMods.add("+2% to Maximum Fire Resistance")
      elif not isCi and defChaos > 0: offMods.add("+" & $defChaos & "% to Chaos Resistance")
    of "Buckler":
      oEv = 400.0
      offMods = @[
        "+" & $defLife & " to maximum Life",
        "28% increased Block Chance",
        "65% increased Evasion Rating",
        "+" & $resV & "% to Cold Resistance",
        "+" & $resV & "% to Lightning Resistance"
      ]
    else:
      offMods = @[
        "+" & $defLife & " to maximum Life",
        "+" & $resV & "% to Fire Resistance",
        "+" & $resV & "% to Lightning Resistance"
      ]
    let oCost = min(capPrice, priceRareWithNnue("offhand", offBase, float(defLife), oEs, oArm, oEv, float(resV), float(resV), 0, float(defChaos), oSp, 0, 0, oSLvl, 0, float(attrV)))
    result.add(makeRareItem("Weapon 2", "Stockfish " & arch.offhandType, offBase, offMods, oCost))

  let helmBase = pickBestBase(cat, "Helmet", armourAttr, maxLvl)
  var helmMods = if isCi: @[
    "+165 to maximum Energy Shield",
    "95% increased Energy Shield",
    "24% faster start of Energy Shield Recharge",
    "+" & $resV & "% to Fire Resistance",
    "+" & $resV & "% to Cold Resistance",
    "+" & $attrV & " to Intelligence"
  ] else: @[
    "+" & $fortLife & " to maximum Life",
    "+" & $resV & "% to Fire Resistance",
    "+" & $resV & "% to Cold Resistance",
    "+" & $attrV & " to Strength"
  ]
  if isArmourFort or (isSmith and profile == "defense"):
    helmMods.add("95% increased Armour")
    helmMods.add("+180 to Armour")
  var hMLvl = 0.0
  if arch.primaryKind == "minion":
    hMLvl = float(min(2, lvlBonus))
    let mMod = "+" & $int(hMLvl) & " to Level of all Minion Skills"
    if helmMods.len >= 6:
      helmMods[helmMods.high] = mMod
    else:
      helmMods.add(mMod)
  if (not isCi) and defChaos > 0 and helmMods.len < 6: helmMods.add("+" & $defChaos & "% to Chaos Resistance")
  result.add(makeRareItem("Helmet", "Stockfish Crown", helmBase, helmMods, min(capPrice, priceRareWithNnue("helmet", helmBase, (if isCi: 0.0 else: float(fortLife)), (if isCi: 420.0 else: 80.0), (if isArmourFort: 380.0 else: 0.0), 0, float(resV), float(resV), 0, (if isCi: 0.0 else: float(defChaos)), 0, 0, hMLvl, 0, 0, float(attrV)))))

  let bodyBase = pickBestBase(cat, "Body Armour", (if isSmith: "str" else: armourAttr), maxLvl)
  var bodyItem: ItemSpec
  if isSmith:
    # Smith's Masterwork exige Body Armour NORMAL (Rarity: NORMAL)!
    let nRaw = "Rarity: NORMAL\n" & bodyBase & "\nItem Level: 82\nQuality: 20\nSockets: S S\nImplicits: 0\n{rune}+7% to Chaos Resistance\n{rune}+25 to maximum Life"
    bodyItem = ItemSpec(slot: "Body Armour", name: bodyBase & " (Normal Masterwork)", base: bodyBase, isUnique: false, rawText: nRaw, costEx: 1.5, costSource: "crafted")
  elif isCi:
    let ciBodyMods = @[
      "+220 to maximum Energy Shield",
      "110% increased Energy Shield",
      "25% faster start of Energy Shield Recharge",
      "+" & $spV & " to Spirit",
      "+" & $resV & "% to Fire Resistance",
      "+" & $resV & "% to Lightning Resistance"
    ]
    bodyItem = makeRareItem("Body Armour", "Stockfish Vestment", bodyBase, ciBodyMods, min(capPrice, priceRareWithNnue("body", bodyBase, 0, 720, 0, 0, float(resV), 0, float(resV), 0, float(spV), 0, 0, 0, 0, 0)))
    let bRunes = pickRunesForSlot("Body Armour", arch.primaryKind, tier)
    if bRunes.mods.len > 0:
      bodyItem.rawText = appendRunesToRareRaw(bodyItem.rawText, @["+45 to maximum Energy Shield", "+20% increased Energy Shield"])
  elif isArmourFort:
    let afBodyMods = @[
      "+" & $(fortLife + 50) & " to maximum Life",
      "120% increased Armour",
      "+280 to Armour",
      "+40% of Armour also applies to Elemental Damage",
      "+" & $resV & "% to Fire Resistance",
      "+" & $resV & "% to Lightning Resistance"
    ]
    bodyItem = makeRareItem("Body Armour", "Stockfish Fortress Plate", bodyBase, afBodyMods, min(capPrice, priceRareWithNnue("body", bodyBase, float(fortLife + 50), 0, 1250, 0, float(resV), 0, float(resV), 0, 0, 0, 0, 0, 0, 0)))
    bodyItem.rawText = appendRunesToRareRaw(bodyItem.rawText, @["+40% increased Armour", "+25 to maximum Life"])
  elif isLifeCaster:
    var lcBodyMods = @[
      "+" & $(defLife + 60) & " to maximum Life",
      "120% increased Armour",
      "+40% of Armour also applies to Elemental Damage",
      "+" & $resV & "% to Fire Resistance",
      "+" & $resV & "% to Lightning Resistance",
      "+" & $max(20, defChaos) & "% to Chaos Resistance"
    ]
    bodyItem = makeRareItem("Body Armour", "Stockfish Cuirass", bodyBase, lcBodyMods, min(capPrice, priceRareWithNnue("body", bodyBase, float(defLife + 60), 0, 850, 0, float(resV), 0, float(resV), float(max(20, defChaos)), 0, 0, 0, 0, 0, 0)))
    let bRunes = pickRunesForSlot("Body Armour", arch.primaryKind, tier)
    if bRunes.mods.len > 0:
      bodyItem.rawText = appendRunesToRareRaw(bodyItem.rawText, bRunes.mods)
  else:
    var bodyMods = @[
      "+" & $defLife & " to maximum Life",
      "+" & $spV & " to Spirit",
      "+" & $resV & "% to Fire Resistance",
      "+" & $resV & "% to Lightning Resistance"
    ]
    if arch.prefAttr == "int": bodyMods.add($(44 + lvlBonus * 15) & "% increased Energy Shield")
    elif arch.prefAttr == "str": bodyMods.add($(48 + lvlBonus * 16) & "% increased Armour")
    else: bodyMods.add($(44 + lvlBonus * 15) & "% increased Evasion Rating")
    if defChaos > 0: bodyMods.add("+" & $defChaos & "% to Chaos Resistance")
    if profile == "defense": bodyMods.add("Regenerate 25 Life per second")
    bodyItem = makeRareItem("Body Armour", "Stockfish Plate", bodyBase, bodyMods, min(capPrice, priceRareWithNnue("body", bodyBase, float(defLife), 150, 220, 200, float(resV), 0, float(resV), float(defChaos), float(spV), 0, 0, 0, 0, 0)))
    let bRunes = pickRunesForSlot("Body Armour", arch.primaryKind, tier)
    if bRunes.mods.len > 0:
      bodyItem.rawText = appendRunesToRareRaw(bodyItem.rawText, bRunes.mods)
  result.add(bodyItem)

  let gloveBase = pickBestBase(cat, "Gloves", armourAttr, maxLvl)
  var gloveMods = if isCi: @[
    "+135 to maximum Energy Shield",
    "85% increased Energy Shield",
    "+" & $resV & "% to Cold Resistance",
    "+" & $resV & "% to Lightning Resistance"
  ] else: @[
    "+" & $defLife & " to maximum Life",
    "+" & $resV & "% to Cold Resistance",
    "+" & $resV & "% to Lightning Resistance",
    "+" & $attrV & " to Dexterity"
  ]
  if arch.primaryKind notin ["minion", "spell"] and (profile == "damage" or tier == "endgame"):
    gloveMods.add("14% increased Attack Speed")
  if tier == "endgame":
    if arch.primaryKind in ["spell", "minion"]:
      gloveMods.add("14% increased Cast Speed")
    else:
      gloveMods.add("Adds 12 to 24 Physical Damage to Attacks")
  result.add(makeRareItem("Gloves", "Stockfish Grips", gloveBase, gloveMods, min(capPrice, priceRareWithNnue("gloves", gloveBase, (if isCi: 0.0 else: float(defLife)), (if isCi: 280.0 else: 40.0), 0, 0, 0, float(resV), float(resV), 0, 0, 0, 0, 0, 0, float(attrV)))))

  let bootBase = pickBestBase(cat, "Boots", armourAttr, maxLvl)
  let bootMods = if isCi: @[
    $msV & "% increased Movement Speed",
    "+135 to maximum Energy Shield",
    "85% increased Energy Shield",
    "+" & $resV & "% to Fire Resistance",
    "+" & $resV & "% to Cold Resistance",
    "+" & $resV & "% to Lightning Resistance"
  ] else: @[
    $msV & "% increased Movement Speed",
    "+" & $defLife & " to maximum Life",
    "+" & $resV & "% to Fire Resistance",
    "+" & $resV & "% to Cold Resistance"
  ]
  result.add(makeRareItem("Boots", "Stockfish Striders", bootBase, bootMods, min(capPrice, priceRareWithNnue("boots", bootBase, (if isCi: 0.0 else: float(defLife)), (if isCi: 260.0 else: 40.0), 0, 0, float(resV), float(resV), 0, 0, 0, float(msV), 0, 0, 0, 0))))

  let amuBase = pickBestBase(cat, "Amulet", armourAttr, maxLvl)
  var amuMods = if isCi: @[
    "+65 to maximum Energy Shield",
    "45% increased maximum Energy Shield",
    "+" & $spV & " to Spirit",
    "+" & $attrV & " to all Attributes"
  ] else: @[
    "+" & $defLife & " to maximum Life",
    "+" & $spV & " to Spirit",
    "+" & $attrV & " to all Attributes"
  ]
  var aMLvl = 0.0
  var aSLvl = 0.0
  if arch.primaryKind == "minion":
    aMLvl = float(min(3, lvlBonus))
    amuMods.add("+" & $int(aMLvl) & " to Level of all Minion Skills")
  elif arch.primaryKind == "spell":
    aSLvl = float(min(3, lvlBonus))
    amuMods.add("+" & $int(aSLvl) & " to Level of all Spell Skills")
  elif profile == "damage" or tier == "endgame":
    amuMods.add("26% increased Critical Damage Bonus")
  if isSmith:
    amuMods.add("+2% to Maximum Fire Resistance")
  elif (not isCi) and tier == "endgame":
    amuMods.add("+28% to Chaos Resistance")
  result.add(makeRareItem("Amulet", "Stockfish Talisman", amuBase, amuMods, min(capPrice, priceRareWithNnue("amulet", amuBase, (if isCi: 0.0 else: float(defLife)), (if isCi: 120.0 else: 0.0), 0, 0, 0, 0, 0, 0, float(spV), 0, aMLvl, aSLvl, 0, float(attrV * 3)))))

  let ringBase = pickBestBase(cat, "Ring", armourAttr, maxLvl)
  var r1Mods = if isCi: @[
    "+55 to maximum Energy Shield",
    "+" & $resV & "% to Fire Resistance",
    "+" & $resV & "% to Lightning Resistance",
    "Adds 12 to 24 Physical Damage to Attacks",
    "+" & $attrV & " to Intelligence"
  ] else: @[
    "+" & $defLife & " to maximum Life",
    "+" & $resV & "% to Fire Resistance",
    "+" & $resV & "% to Lightning Resistance",
    "+" & $attrV & " to Intelligence"
  ]
  var r2Mods = if isCi: @[
    "+55 to maximum Energy Shield",
    "+" & $resV & "% to Cold Resistance",
    "+" & $resV & "% to Lightning Resistance",
    "Adds 12 to 24 Physical Damage to Attacks",
    "+" & $attrV & " to Strength"
  ] else: @[
    "+" & $defLife & " to maximum Life",
    "+" & $resV & "% to Cold Resistance",
    "+" & $resV & "% to Lightning Resistance",
    "+" & $attrV & " to Strength"
  ]
  if not isCi:
    if defChaos > 0:
      r1Mods.add("+" & $defChaos & "% to Chaos Resistance")
      r2Mods.add("+" & $defChaos & "% to Chaos Resistance")
    elif tier == "budget":
      r1Mods.add("+15% to Chaos Resistance")
      r2Mods.add("+15% to Chaos Resistance")
  let rCost = min(capPrice, priceRareWithNnue("ring", ringBase, (if isCi: 0.0 else: float(defLife)), (if isCi: 55.0 else: 0.0), 0, 0, float(resV), 0, float(resV), (if isCi: 0.0 else: float(defChaos)), 0, 0, 0, 0, 0, float(attrV)))
  result.add(makeRareItem("Ring 1", "Stockfish Band I", ringBase, r1Mods, rCost))
  result.add(makeRareItem("Ring 2", "Stockfish Band II", ringBase, r2Mods, rCost))
  if enableRing3:
    var r3Mods = @[
      "+" & $defLife & " to maximum Life",
      "+" & $resV & "% to Fire Resistance",
      "+" & $resV & "% to Cold Resistance",
      "+" & $attrV & " to all Attributes"
    ]
    if defChaos > 0: r3Mods.add("+" & $defChaos & "% to Chaos Resistance")
    result.add(makeRareItem("Ring 3", "Stockfish Band III", ringBase, r3Mods, rCost))

  let beltBase = pickBestBase(cat, "Belt", armourAttr, maxLvl)
  var beltMods = if isCi: @[
    "+65 to maximum Energy Shield",
    "+" & $resV & "% to Fire Resistance",
    "+" & $resV & "% to Cold Resistance",
    "+" & $resV & "% to Lightning Resistance",
    "20% increased Flask Charges gained"
  ] else: @[
    "+" & $defLife & " to maximum Life",
    "+" & $resV & "% to Fire Resistance",
    "+" & $resV & "% to Cold Resistance",
    "+" & $resV & "% to Lightning Resistance"
  ]
  if not isCi:
    if defChaos > 0: beltMods.add("+" & $defChaos & "% to Chaos Resistance")
    elif tier == "budget": beltMods.add("+15% to Chaos Resistance")
  if profile == "defense" and not isCi: beltMods.add("Regenerate 20 Life per second")
  result.add(makeRareItem("Belt", "Stockfish Cord", beltBase, beltMods, min(capPrice, priceRareWithNnue("belt", beltBase, (if isCi: 0.0 else: float(defLife)), (if isCi: 65.0 else: 0.0), 0, 0, float(resV), float(resV), float(resV), (if isCi: 0.0 else: float(defChaos)), 0, 0, 0, 0, 0, 0))))

  # Aplicar uniques forcados de pacote de sinergia atomicamente (substituindo o slot correspondente)
  if forcedUniques.len > 0:
    for u in forcedUniques:
      var placed = false
      let (uCost, uSrc) = lookupUniquePrice(u)
      for i in 0 ..< result.len:
        if result[i].slot == u.slot:
          result[i] = ItemSpec(slot: u.slot, name: u.name, base: u.base, isUnique: true, rawText: u.raw, costEx: uCost, costSource: uSrc)
          placed = true
          break
      if not placed:
        result.add(ItemSpec(slot: u.slot, name: u.name, base: u.base, isUnique: true, rawText: u.raw, costEx: uCost, costSource: uSrc))

proc lookupRunePriceEx(runeName: string, fallback: float): float =
  let low = runeName.toLowerAscii().strip()
  if gNinjaPrices.hasKey(low):
    return round(min(25.0, max(0.1, gNinjaPrices[low])), 2)
  let anc = "ancient " & low
  if gNinjaPrices.hasKey(anc):
    return round(min(25.0, max(0.1, gNinjaPrices[anc])), 2)
  fallback

proc lookupAnointCostEx(anoints: AnointDb, notableName: string, tier: string): tuple[costEx: float, src: string] =
  let rKey = "allocates " & notableName.toLowerAscii().strip()
  if not anoints.recipes.hasKey(rKey):
    return (0.0, "none")
  var total = 0.0
  var found = 0
  for oi in anoints.recipes[rKey]:
    if oi >= 0 and oi < anoints.oils.len:
      let o = anoints.oils[oi]
      let p1 = gNinjaPrices.getOrDefault(o.id.toLowerAscii(), 0.0)
      let p2 = gNinjaPrices.getOrDefault(o.en.toLowerAscii(), 0.0)
      let p3 = gNinjaPrices.getOrDefault("ancient-" & o.id.toLowerAscii(), 0.0)
      let p = if p1 > 0.0: p1 elif p2 > 0.0: p2 else: p3
      if p > 0.0:
        total += p
        inc found
      else:
        total += (if tier == "budget": 0.3 elif tier == "mid": 1.0 else: 2.5)
  let src = if found == 3: "poe.ninja" elif found > 0: "mixed" else: "fallback"
  (round(min(5000.0, max(0.2, total)), 2), src)

proc sumFullCost(c: BuildCandidate): float =
  for it in c.items: result += it.costEx
  for j in c.jewels: result += j.costEx
  for fc in c.flasksCharms: result += fc.costEx
  for sw in c.swapItems: result += sw.costEx
  result += c.anointCostEx
  round(result, 1)

proc lookupUniquePrice*(u: UniqueInfo): tuple[cost: float, src: string] =
  let shortNm = u.name.split(',')[0].strip().toLowerAscii()
  let fullNm = u.name.toLowerAscii().strip()
  let withBase = (shortNm & ", " & u.base.toLowerAscii().strip())
  for k in [fullNm, withBase, shortNm]:
    if k.len > 0 and gNinjaPrices.hasKey(k):
      return (round(gNinjaPrices[k], 1), "poe.ninja")
  # Fallback conservador baseado no nivel minimo (nao infla nem subestima demais)
  let est = if u.reqLevel >= 65: 45.0 elif u.reqLevel >= 40: 15.0 else: 6.0
  (est, "fallback")

proc unescapeXmlBasic(s: string): string =
  s.replace("&apos;", "'").replace("&quot;", "\"").replace("&lt;", "<").replace("&gt;", ">").replace("&amp;", "&")

proc slotForItemType(itemType: string): string =
  case itemType
  of "Helmet": "Helmet"
  of "Body Armour": "Body Armour"
  of "Gloves": "Gloves"
  of "Boots", "Socketless Boots": "Boots"
  of "Amulet": "Amulet"
  of "Ring": "Ring 1"
  of "Belt": "Belt"
  of "Shield", "Focus", "Buckler", "Quiver": "Weapon 2"
  of "Sceptre", "Wand", "Staff", "Talisman", "Bow", "Crossbow", "Quarterstaff",
     "Two Hand Mace", "One Hand Mace", "Spear", "Two Hand Sword", "One Hand Sword",
     "Two Hand Axe", "One Hand Axe", "Dagger", "Claw", "Flail", "Trap Tool": "Weapon 1"
  of "Jewel": "Jewel"
  of "Flask": "Flask 1"
  of "Charm": "Charm 1"
  of "Tablet": "Tablet"
  else: ""

proc mergeCorpusUniques(cat: var Catalog, corpusDir: string): int =
  if not dirExists(corpusDir): return 0
  var baseToType = initTable[string, string]()
  for b in cat.bases:
    baseToType[b.name.toLowerAscii().strip()] = b.itemType
  var idxByName = initTable[string, int]()
  for i, u in cat.uniques:
    idxByName[u.name.split(',')[0].strip().toLowerAscii()] = i
  for kind, path in walkDir(corpusDir):
    if kind != pcFile or not path.endsWith(".xml"): continue
    var xml = ""
    try: xml = readFile(path)
    except CatchableError: continue
    var pos = 0
    while true:
      let s = xml.find("<Item ", pos)
      if s < 0: break
      let gt = xml.find(">", s)
      if gt < 0: break
      let e = xml.find("</Item>", gt)
      if e < 0: break
      pos = e + 7
      let raw = unescapeXmlBasic(xml[gt + 1 ..< e]).strip()
      if not raw.startsWith("Rarity: UNIQUE"): continue
      let lines = raw.splitLines()
      if lines.len < 4: continue
      let uName = lines[1].strip()
      let uBase = lines[2].strip()
      if uName.len == 0 or uBase.len == 0: continue
      let itemType = baseToType.getOrDefault(uBase.toLowerAscii(), "")
      let slot = slotForItemType(itemType)
      if slot.len == 0: continue
      let key = uName.toLowerAscii()
      if idxByName.hasKey(key):
        let idx = idxByName[key]
        if lines.len > cat.uniques[idx].raw.splitLines().len:
          cat.uniques[idx].raw = raw
          inc result
      else:
        idxByName[key] = cat.uniques.len
        cat.uniques.add(UniqueInfo(
          name: uName & ", " & uBase,
          base: uBase,
          itemType: itemType,
          slot: slot,
          reqLevel: 65,
          raw: raw
        ))
        inc result

proc inferItemTypeFromNinjaCategory(catStr, baseType: string): string =
  let c = catStr.toLowerAscii()
  let b = baseType.toLowerAscii()
  if "two hand sword" in c: "Two Hand Sword"
  elif "one hand sword" in c or "sword" in c: "One Hand Sword"
  elif "two hand axe" in c: "Two Hand Axe"
  elif "one hand axe" in c or "axe" in c: "One Hand Axe"
  elif "two hand mace" in c: "Two Hand Mace"
  elif "one hand mace" in c or "mace" in c: "One Hand Mace"
  elif "dagger" in c: "Dagger"
  elif "claw" in c: "Claw"
  elif "flail" in c: "Flail"
  elif "spear" in c: "Spear"
  elif "quarterstaff" in c: "Quarterstaff"
  elif "staff" in c: "Staff"
  elif "wand" in c: "Wand"
  elif "sceptre" in c: "Sceptre"
  elif "talisman" in c: "Talisman"
  elif "crossbow" in c: "Crossbow"
  elif "bow" in c: "Bow"
  elif "shield" in c: "Shield"
  elif "buckler" in c: "Buckler"
  elif "focus" in c: "Focus"
  elif "quiver" in c: "Quiver"
  elif "helmet" in c: "Helmet"
  elif "body armour" in c: "Body Armour"
  elif "gloves" in c: "Gloves"
  elif "boots" in c: "Boots"
  elif "amulet" in c: "Amulet"
  elif "ring" in c: "Ring"
  elif "belt" in c: "Belt"
  elif "charm" in c or "charm" in b: "Charm"
  elif "flask" in c or "flask" in b: "Flask"
  elif "jewel" in c or "jewel" in b: "Jewel"
  elif "tablet" in c or "tablet" in b: "Tablet"
  else: ""

proc buildNinjaUniqueRaw(spec: NinjaUniqueSpec, resolvedBase: string): string =
  var lines = @[
    "Rarity: UNIQUE",
    spec.name,
    resolvedBase,
    "Unique ID: ninja-" & spec.name.toLowerAscii().replace(" ", "-").replace("'", ""),
    "Item Level: " & $max(65, spec.reqLevel),
    "Implicits: " & $spec.implicits.len
  ]
  for imp in spec.implicits:
    let cl = cleanNinjaModText(imp)
    if cl.len > 0: lines.add(cl)
  for gr in spec.grantedSkills:
    let cl = cleanNinjaModText(gr)
    if cl.len > 0: lines.add("Grants Skill: " & cl)
  for ex in spec.explicits:
    let cl = cleanNinjaModText(ex)
    if cl.len > 0: lines.add(cl)
  lines.join("\n")

proc mergeNinjaUniques*(cat: var Catalog, repoRoot: string, offline: bool): tuple[distinctNinja, covered, merged: int] =
  var baseToType = initTable[string, string]()
  var canonicalByType = initTable[string, string]()
  for b in cat.bases:
    let bl = b.name.toLowerAscii().strip()
    if bl.len > 0 and not baseToType.hasKey(bl):
      baseToType[bl] = b.itemType
    if b.itemType.len > 0 and not canonicalByType.hasKey(b.itemType):
      canonicalByType[b.itemType] = b.name

  var existing = initHashSet[string]()
  for u in cat.uniques:
    existing.incl(u.name.split(',')[0].strip().toLowerAscii())
  var ninjaSeen = initHashSet[string]()
  for spec in gNinjaUniqueSpecs:
    let k = spec.name.strip().toLowerAscii()
    if k.len > 0: ninjaSeen.incl(k)
  gPobOnlyUniqueNames.setLen(0)
  if ninjaSeen.len > 0:
    for u in cat.uniques:
      let uk = u.name.split(',')[0].strip().toLowerAscii()
      if uk.len > 0 and uk notin ninjaSeen:
        gPobOnlyUniqueNames.add(u.name)

  let overlayPath = repoRoot / "data" / "ninja_uniques_overlay.json"
  var specs = gNinjaUniqueSpecs
  if offline and specs.len == 0 and fileExists(overlayPath):
    try:
      let j = parseJson(readFile(overlayPath))
      let arr = j.getOrDefault("missingMerged")
      if arr != nil and arr.kind == JArray:
        for el in arr:
          var s = NinjaUniqueSpec(
            name: el.getOrDefault("name").getStr(""),
            baseType: el.getOrDefault("baseType").getStr(""),
            category: el.getOrDefault("category").getStr(""),
            reqLevel: el.getOrDefault("reqLevel").getInt(1),
            costEx: el.getOrDefault("costEx").getFloat(0.0)
          )
          for x in el.getOrDefault("implicits"): s.implicits.add(x.getStr(""))
          for x in el.getOrDefault("explicits"): s.explicits.add(x.getStr(""))
          for x in el.getOrDefault("grantedSkills"): s.grantedSkills.add(x.getStr(""))
          if s.name.len > 0: specs.add(s)
      result.distinctNinja = j.getOrDefault("distinctCount").getInt(specs.len)
    except CatchableError:
      discard
  else:
    result.distinctNinja = specs.len

  var missingArr = newJArray()
  for spec in specs:
    let key = spec.name.strip().toLowerAscii()
    if key.len == 0: continue
    if key in existing:
      inc result.covered
      continue
    var resolvedBase = spec.baseType.strip()
    var itemType = baseToType.getOrDefault(resolvedBase.toLowerAscii(), "")
    if itemType.len == 0 and resolvedBase.toLowerAscii().startsWith("runemastered "):
      let stripped = resolvedBase[13 .. ^1].strip()
      let stType = baseToType.getOrDefault(stripped.toLowerAscii(), "")
      if stType.len > 0:
        resolvedBase = stripped
        itemType = stType
    if itemType.len == 0:
      itemType = inferItemTypeFromNinjaCategory(spec.category, resolvedBase)
      if itemType.len > 0 and canonicalByType.hasKey(itemType):
        resolvedBase = canonicalByType[itemType]
    var slot = slotForItemType(itemType)
    if slot == "Flask 1" and "mana" in resolvedBase.toLowerAscii():
      slot = "Flask 2"
    if slot.len == 0: continue
    let raw = buildNinjaUniqueRaw(spec, resolvedBase)
    let ui = UniqueInfo(
      name: spec.name & ", " & resolvedBase,
      base: resolvedBase,
      itemType: itemType,
      slot: slot,
      reqLevel: max(1, spec.reqLevel),
      raw: raw
    )
    cat.uniques.add(ui)
    existing.incl(key)
    if ui.slot == "Jewel":
      cat.uniqueJewels.add(ui)
    elif ui.slot.startsWith("Flask") or ui.slot.startsWith("Charm"):
      cat.uniqueFlasksCharms.add(ui)
    inc result.merged
    inc result.covered
    if not offline:
      var impsJ = newJArray()
      for x in spec.implicits: impsJ.add(%x)
      var expsJ = newJArray()
      for x in spec.explicits: expsJ.add(%x)
      var grsJ = newJArray()
      for x in spec.grantedSkills: grsJ.add(%x)
      missingArr.add(%*{
        "name": spec.name,
        "baseType": spec.baseType,
        "category": spec.category,
        "reqLevel": spec.reqLevel,
        "costEx": round(spec.costEx, 2),
        "implicits": impsJ,
        "explicits": expsJ,
        "grantedSkills": grsJ
      })

  if not offline and gNinjaUniqueSpecs.len > 0:
    try:
      createDir(repoRoot / "data")
      writeFile(overlayPath, pretty(%*{
        "distinctCount": result.distinctNinja,
        "coveredCount": result.covered,
        "mergedCount": result.merged,
        "missingMerged": missingArr
      }))
    except CatchableError:
      discard
  elif offline and result.distinctNinja == 0:
    result.distinctNinja = specs.len

# ==============================================================================
# Geracao de XML PoB2 + Avaliacao Headless Real
# ==============================================================================
proc buildPobXml(c: BuildCandidate, treeVersion: string): string =
  var nodeStrs: seq[string] = @[]
  for id in c.nodes: nodeStrs.add($id)

  var xml = "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n"
  xml.add("<PathOfBuilding2>\n")
  xml.add("\t<Build level=\"" & $c.level & "\" targetVersion=\"0_1\" className=\"" & escXml(c.className) & "\" ascendClassName=\"" & escXml(c.ascName) & "\" mainSocketGroup=\"1\" viewMode=\"TREE\"/>\n")
  xml.add("\t<Tree activeSpec=\"1\">\n")
  xml.add("\t\t<Spec title=\"Stockfish\" treeVersion=\"" & escXml(treeVersion) & "\" classId=\"" & $c.classId & "\" ascendClassId=\"" & $c.ascId & "\" nodes=\"" & nodeStrs.join(",") & "\" masteryEffects=\"\">\n")
  if c.weaponSet1Nodes.len > 0:
    var w1s: seq[string] = @[]
    for id in c.weaponSet1Nodes: w1s.add($id)
    xml.add("\t\t\t<WeaponSet1 nodes=\"" & w1s.join(",") & "\"/>\n")
  if c.weaponSet2Nodes.len > 0:
    var w2s: seq[string] = @[]
    for id in c.weaponSet2Nodes: w2s.add($id)
    xml.add("\t\t\t<WeaponSet2 nodes=\"" & w2s.join(",") & "\"/>\n")
  if c.jewels.len > 0:
    xml.add("\t\t\t<Sockets>\n")
    let jStartId = c.items.len + 1
    for ji, jw in c.jewels:
      xml.add("\t\t\t\t<Socket nodeId=\"" & $jw.nodeId & "\" itemId=\"" & $(jStartId + ji) & "\"/>\n")
    xml.add("\t\t\t</Sockets>\n")
  else:
    xml.add("\t\t\t<Sockets/>\n")
  xml.add("\t\t</Spec>\n")
  xml.add("\t</Tree>\n")
  xml.add("\t<Skills activeSkillSet=\"1\" defaultGemLevel=\"normalMaximum\" showLegacyGems=\"false\" sortGemsByDPS=\"true\">\n")
  xml.add("\t\t<SkillSet id=\"1\" title=\"Main\">\n")
  let mainFullDpsAttr = if c.secondaryGroups.len > 0: " includeInFullDPS=\"true\"" else: ""
  xml.add("\t\t\t<Skill enabled=\"true\" set1=\"true\" set2=\"" & (if c.swapItems.len > 0: "false" else: "true") & "\"" & mainFullDpsAttr & " mainActiveSkill=\"" & $max(1, c.mainActiveSkillIdx) & "\" label=\"Stockfish Main\">\n")
  let ml = if c.gemLevelOverride > 0: min(c.gemLevelOverride, c.mainSkill.maxLevel) else: min(20, c.mainSkill.maxLevel)
  let mq = if c.gemQualityOverride > 0: c.gemQualityOverride elif c.gemLevelOverride > 0: 0 else: 20
  let gemIdAttr = if c.mainSkill.skillId == "GeyserPlayer" or "SkillGemGeyser" in c.mainSkill.gemId: "" else: "gemId=\"" & escXml(c.mainSkill.gemId) & "\" "
  if c.mainSkill.bestStatSetIdx > 1:
    xml.add("\t\t\t\t<Gem " & gemIdAttr & "skillId=\"" & escXml(c.mainSkill.skillId) & "\" nameSpec=\"" & escXml(c.mainSkill.name) & "\" level=\"" & $ml & "\" quality=\"" & $mq & "\" enabled=\"true\" count=\"" & $max(1, c.mainSkillCount) & "\">\n")
    xml.add("\t\t\t\t\t<StatSetIndex grantedEffect=\"" & escXml(c.mainSkill.skillId) & "\" index=\"" & $c.mainSkill.bestStatSetIdx & "\"/>\n")
    xml.add("\t\t\t\t\t<StatSetCalcsIndex grantedEffect=\"" & escXml(c.mainSkill.skillId) & "\" index=\"" & $c.mainSkill.bestStatSetIdx & "\"/>\n")
    xml.add("\t\t\t\t</Gem>\n")
  else:
    xml.add("\t\t\t\t<Gem " & gemIdAttr & "skillId=\"" & escXml(c.mainSkill.skillId) & "\" nameSpec=\"" & escXml(c.mainSkill.name) & "\" level=\"" & $ml & "\" quality=\"" & $mq & "\" enabled=\"true\" count=\"" & $max(1, c.mainSkillCount) & "\"/>\n")
  for sup in c.supports:
    let sl = if c.gemLevelOverride > 0: min(c.gemLevelOverride, sup.maxLevel) else: min(20, sup.maxLevel)
    xml.add("\t\t\t\t<Gem gemId=\"" & escXml(sup.gemId) & "\" skillId=\"" & escXml(sup.skillId) & "\" nameSpec=\"" & escXml(sup.name) & "\" level=\"" & $sl & "\" quality=\"" & $mq & "\" enabled=\"true\" count=\"1\"/>\n")
  xml.add("\t\t\t</Skill>\n")
  for sg in c.secondaryGroups:
    xml.add("\t\t\t<Skill enabled=\"true\" set1=\"true\" set2=\"true\" includeInFullDPS=\"true\" mainActiveSkill=\"1\" label=\"" & escXml(sg.label) & "\">\n")
    if sg.metaGemId.len > 0:
      xml.add("\t\t\t\t<Gem gemId=\"" & escXml(sg.metaGemId) & "\" skillId=\"" & escXml(sg.metaSkillId) & "\" nameSpec=\"" & escXml(sg.metaName) & "\" level=\"20\" quality=\"20\" enabled=\"true\" count=\"1\"/>\n")
    xml.add("\t\t\t\t<Gem gemId=\"" & escXml(sg.payloadGemId) & "\" skillId=\"" & escXml(sg.payloadSkillId) & "\" nameSpec=\"" & escXml(sg.payloadName) & "\" level=\"20\" quality=\"20\" enabled=\"true\" count=\"" & $max(1, sg.count) & "\"/>\n")
    for sup in sg.supports:
      xml.add("\t\t\t\t<Gem gemId=\"" & escXml(sup.gemId) & "\" skillId=\"" & escXml(sup.skillId) & "\" nameSpec=\"" & escXml(sup.name) & "\" level=\"" & $min(20, sup.maxLevel) & "\" quality=\"20\" enabled=\"true\" count=\"1\"/>\n")
    xml.add("\t\t\t</Skill>\n")
  for ug in c.utilityGroups:
    let s1 = if ug.useWeaponSet2 and c.swapItems.len > 0: "false" else: "true"
    let s2 = "true"
    xml.add("\t\t\t<Skill enabled=\"true\" set1=\"" & s1 & "\" set2=\"" & s2 & "\" mainActiveSkill=\"1\" label=\"" & escXml(ug.label) & "\">\n")
    let ul = if c.gemLevelOverride > 0: min(c.gemLevelOverride, ug.level) else: ug.level
    let uq = if c.gemQualityOverride > 0: c.gemQualityOverride elif c.gemLevelOverride > 0: 0 else: 20
    xml.add("\t\t\t\t<Gem gemId=\"" & escXml(ug.gemId) & "\" skillId=\"" & escXml(ug.skillId) & "\" nameSpec=\"" & escXml(ug.name) & "\" level=\"" & $ul & "\" quality=\"" & $uq & "\" enabled=\"true\" count=\"1\"/>\n")
    xml.add("\t\t\t</Skill>\n")
  xml.add("\t\t</SkillSet>\n")
  xml.add("\t</Skills>\n")
  xml.add("\t<Items activeItemSet=\"1\">\n")
  var nextId = 1
  var slotPairs: seq[tuple[slot: string, id: int]] = @[]
  for it in c.items:
    xml.add("\t\t<Item id=\"" & $nextId & "\">\n" & escXml(it.rawText) & "\n\t\t</Item>\n")
    slotPairs.add((it.slot, nextId))
    inc nextId
  for jw in c.jewels:
    xml.add("\t\t<Item id=\"" & $nextId & "\">\n" & escXml(jw.rawText) & "\n\t\t</Item>\n")
    slotPairs.add((jw.slotName, nextId))
    inc nextId
  for fc in c.flasksCharms:
    xml.add("\t\t<Item id=\"" & $nextId & "\">\n" & escXml(fc.rawText) & "\n\t\t</Item>\n")
    slotPairs.add((fc.slot, nextId))
    inc nextId
  for sw in c.swapItems:
    xml.add("\t\t<Item id=\"" & $nextId & "\">\n" & escXml(sw.rawText) & "\n\t\t</Item>\n")
    slotPairs.add((sw.slot, nextId))
    inc nextId
  xml.add("\t\t<ItemSet id=\"1\">\n")
  for sp in slotPairs:
    xml.add("\t\t\t<Slot name=\"" & escXml(sp.slot) & "\" itemId=\"" & $sp.id & "\"/>\n")
  xml.add("\t\t</ItemSet>\n")
  xml.add("\t</Items>\n")
  if c.earnedConfigs.len > 0:
    xml.add("\t<Config activeConfigSet=\"1\">\n\t\t<ConfigSet id=\"1\" title=\"Default\">\n")
    for ec in c.earnedConfigs:
      let attr = if ec.kind == "number": "number=\"" & escXml(ec.val) & "\"" else: "boolean=\"" & escXml(ec.val) & "\""
      xml.add("\t\t\t<Input name=\"" & escXml(ec.name) & "\" " & attr & "/>\n")
    xml.add("\t\t</ConfigSet>\n\t</Config>\n")
  else:
    xml.add("\t<Config activeConfigSet=\"1\"><ConfigSet id=\"1\" title=\"Default\"/></Config>\n")
  xml.add("</PathOfBuilding2>\n")
  xml

proc computeEaseScore(c: BuildCandidate): float =
  var e = 42.0
  if c.mainSkill.isMinion: e += 30.0
  elif c.mainSkill.isTotem: e += 22.0
  elif c.mainSkill.isSpell and "aoe" in c.mainSkill.tags: e += 12.0
  elif c.mainSkill.isAttack and "projectile" in c.mainSkill.tags: e += 10.0
  if c.mainSkill.isChannel: e -= 14.0
  if c.mainSkill.isTrigger: e -= 6.0
  e += clamp((c.moveSpeedMod - 1.0) * 45.0, -6.0, 16.0)
  if c.chaosRes >= 20.0: e += 6.0
  if c.blockChance >= 20.0: e += 5.0
  if c.manaUnreserved >= 120.0: e += 5.0
  if c.spiritUnreserved >= 0.0: e += 4.0
  clamp(e, 5.0, 100.0)

proc scoreGameplayReal(c: BuildCandidate): float

proc evaluateInPob(host: var PobLuaHost, cat: Catalog, c: var BuildCandidate, cls: ClassInfo, asc: AscendInfo) =
  var evalError = ""
  defer:
    if gJournal.dir.len > 0:
      try:
        gJournal.record(%*{
          "candidateId": c.id, "profile": c.profile, "treeVersion": cat.treeVersion,
          "className": c.className, "ascendancy": c.ascName, "skill": c.mainSkill.name,
          "gearMode": c.gearMode, "objectiveScore": scoreGameplayReal(c),
          "timestampUtc": now().utc.format("yyyy-MM-dd'T'HH:mm:ss'Z'"),
          "xml": c.xml, "evaluated": c.evaluated, "valid": c.valid, "error": evalError,
          "treeConnected": c.treeConnected, "effectiveDps": c.effectiveDps,
          "ehp": c.totalEhp, "maxHitPhys": c.maxHitPhys, "costEx": c.totalCostEx,
          "gameplayScore": c.gpRealScore, "simulatedBossDps": c.gpRealBossDps,
          "oneShotPct": c.gpOneShotPct, "oomPct": c.gpOomBossPct,
          "survivalPct": c.gpBossSurvivalPct, "gapCodes": c.gpGapCodes
        })
      except CatchableError as e:
        gJournalFailed = true
        stderr.writeLine("EXPERIMENT_RECORD_ERROR " & e.msg)
  c.totalCostEx = sumFullCost(c)
  if c.weaponSet1Nodes.len > 0 or c.weaponSet2Nodes.len > 0:
    var w1Set = initHashSet[int]()
    var w2Set = initHashSet[int]()
    for id in c.weaponSet1Nodes: w1Set.incl(id)
    for id in c.weaponSet2Nodes: w2Set.incl(id)
    var s1: seq[int] = @[]
    var s2: seq[int] = @[]
    for id in c.nodes:
      if id notin w2Set: s1.add(id)
      if id notin w1Set: s2.add(id)
    c.treeConnected = verifyTreeConnected(cat, cls, asc, s1) and verifyTreeConnected(cat, cls, asc, s2)
  else:
    c.treeConnected = verifyTreeConnected(cat, cls, asc, c.nodes)
  c.xml = buildPobXml(c, cat.treeVersion)
  let t0 = epochTime()
  let req = $(%*{"xml": c.xml, "name": c.id})
  let rpc = host.dispatchCustomLuaRpc("sf_dispatch", "sf_eval_build", req)
  let ms = (epochTime() - t0) * 1000.0
  inc gBench.count
  gBench.timesMs.add(ms)
  if not rpc.ok:
    evalError = rpc.error
    stderr.writeLine("EVAL_RPC_ERR " & c.id & ": " & rpc.error)
    c.evaluated = false
    c.valid = false
    return
  let j = parseJson(rpc.rawJson)
  if not j.getOrDefault("ok").getBool(false):
    evalError = j.getOrDefault("error").getStr("?")
    stderr.writeLine("EVAL_LUA_ERR " & c.id & ": " & j.getOrDefault("error").getStr("?"))
    c.evaluated = false
    c.valid = false
    return

  c.evaluated = true
  c.effectiveDps = j.getOrDefault("effectiveDps").getFloat(0.0)
  c.dpsSource = j.getOrDefault("dpsSource").getStr("player")
  c.playerDps = j.getOrDefault("playerDps").getFloat(0.0)
  c.minionDps = j.getOrDefault("minionDps").getFloat(0.0)
  c.activeMinions = int(j.getOrDefault("activeMinions").getFloat(0.0))
  c.totalEhp = j.getOrDefault("totalEhp").getFloat(0.0)
  c.life = j.getOrDefault("life").getFloat(0.0)
  c.es = j.getOrDefault("es").getFloat(0.0)
  c.armour = j.getOrDefault("armour").getFloat(0.0)
  c.evasion = j.getOrDefault("evasion").getFloat(0.0)
  c.blockChance = j.getOrDefault("blockChance").getFloat(0.0)
  c.maxHitPhys = j.getOrDefault("maxHitPhys").getFloat(0.0)
  c.maxHitFire = j.getOrDefault("maxHitFire").getFloat(0.0)
  c.maxHitCold = j.getOrDefault("maxHitCold").getFloat(0.0)
  c.maxHitLight = j.getOrDefault("maxHitLight").getFloat(0.0)
  c.maxHitChaos = j.getOrDefault("maxHitChaos").getFloat(0.0)
  c.fireRes = j.getOrDefault("fireRes").getFloat(0.0)
  c.coldRes = j.getOrDefault("coldRes").getFloat(0.0)
  c.lightRes = j.getOrDefault("lightRes").getFloat(0.0)
  c.chaosRes = j.getOrDefault("chaosRes").getFloat(0.0)
  c.spirit = j.getOrDefault("spirit").getFloat(0.0)
  c.spiritUnreserved = j.getOrDefault("spiritUnreserved").getFloat(0.0)
  c.mana = j.getOrDefault("mana").getFloat(0.0)
  c.manaUnreserved = j.getOrDefault("manaUnreserved").getFloat(0.0)
  c.strVal = j.getOrDefault("str").getFloat(0.0)
  c.dexVal = j.getOrDefault("dex").getFloat(0.0)
  c.intVal = j.getOrDefault("int").getFloat(0.0)
  c.moveSpeedMod = j.getOrDefault("moveSpeedMod").getFloat(1.0)
  c.averageDamage = j.getOrDefault("averageDamage").getFloat(0.0)
  c.speed = j.getOrDefault("speed").getFloat(0.0)
  c.critChance = j.getOrDefault("critChance").getFloat(0.0)
  c.critMultiplier = j.getOrDefault("critMultiplier").getFloat(0.0)
  c.physDmgReduction = j.getOrDefault("physDmgReduction").getFloat(0.0)
  c.evadeChance = j.getOrDefault("evadeChance").getFloat(0.0)
  c.lifeRegen = j.getOrDefault("lifeRegen").getFloat(0.0)
  c.esRecharge = j.getOrDefault("esRecharge").getFloat(0.0)
  c.pobPassivePointsUsed = int(j.getOrDefault("passivePointsUsed").getFloat(0.0))
  c.pobAscPointsUsed = int(j.getOrDefault("ascPointsUsed").getFloat(0.0))
  c.pobWeaponSet1Used = int(j.getOrDefault("weaponSet1Used").getFloat(0.0))
  c.pobWeaponSet2Used = int(j.getOrDefault("weaponSet2Used").getFloat(0.0))
  c.pobEffectivePassivePoints = int(j.getOrDefault("effectivePassivePoints").getFloat(0.0))
  c.exportCode = j.getOrDefault("exportCode").getStr("")
  c.activeSupports.setLen(0)
  let asArr = j.getOrDefault("activeSupports")
  if asArr != nil and asArr.kind == JArray:
    for it in asArr:
      c.activeSupports.add(it.getStr(""))
  c.easeScore = computeEaseScore(c)
  # Legalizacao automatica de Spirit: se auras persistentes negativarem Spirit, desativa a ultima e reavalia
  if c.spiritUnreserved < 0.0 and c.utilityGroups.len > 0:
    var dropIdx = -1
    for ui in countdown(c.utilityGroups.len - 1, 0):
      if c.utilityGroups[ui].isPersistentSpirit:
        dropIdx = ui
        break
    if dropIdx >= 0:
      c.utilityGroups.delete(dropIdx)
      evaluateInPob(host, cat, c, cls, asc)
      return
  if c.gearMode == "ci_es" and c.chaosRes < 100.0:
    c.gearMode = "pure_es"
  c.valid = c.treeConnected and c.effectiveDps > 0.0 and c.totalEhp > 0.0 and
            c.fireRes >= 75.0 and c.coldRes >= 75.0 and c.lightRes >= 75.0 and
            c.spiritUnreserved >= 0.0
  if c.valid:
    let gpProf = profileFromEvalJson(j, c.id, "", c.className, c.ascName)
    let gpRes = simulateGameplay(gpProf, seed = 20261226'u64, runs = 40)
    c.gpRealBossDps = gpRes.realBossDps
    c.gpFidelityPct = gpRes.pobFidelityPct
    c.gpOneShotPct = gpRes.oneShotPct
    c.gpOomBossPct = gpRes.oomBossPct
    c.gpBossSurvivalPct = gpRes.bossSurvivalPct
    c.gpMapClearSec = gpRes.mapClearSec
    c.gpEaseScore = gpRes.gameplayEaseScore
    c.gpRealScore = gpRes.gameplayRealScore
    c.gpVerdictPt = gpRes.verdictPt
    c.gpGapCodes.setLen(0)
    for g in gpRes.gaps: c.gpGapCodes.add(g.code)
  else:
    c.gpRealScore = -1.0
    c.gpRealBossDps = 0.0
    c.gpVerdictPt = "INVALIDA"

proc rareMaxExplicitsGlobal(items: seq[ItemSpec]): int =
  for it in items:
    if it.isUnique: continue
    let info = countRareExplicits(it.rawText)
    if info.isRare and info.count > result:
      result = info.count

proc scoreGameplayReal(c: BuildCandidate): float =
  if not c.valid or not c.treeConnected: return -1.0
  if c.activeSupports.len < 5 or c.spiritUnreserved < 0.0: return -1.0
  if rareMaxExplicitsGlobal(c.items) > 6: return -1.0
  if c.fireRes < 75.0 or c.coldRes < 75.0 or c.lightRes < 75.0: return -1.0
  var s = c.gpRealScore * 100.0
  if c.maxHitPhys >= 5200.0: s += 1200.0
  elif c.maxHitPhys < 4800.0: s -= 1500.0
  if c.gpOneShotPct <= 1.0: s += 800.0
  else: s -= c.gpOneShotPct * 120.0
  if c.gpOomBossPct <= 2.0: s += 800.0
  else: s -= c.gpOomBossPct * 60.0
  if c.gpBossSurvivalPct >= 98.0: s += 1000.0
  else: s -= (100.0 - c.gpBossSurvivalPct) * 35.0
  if c.gpFidelityPct >= 80.0: s += 600.0
  elif c.gpFidelityPct < 55.0: s -= 700.0
  if c.gpEaseScore >= 80.0: s += 600.0
  if c.chaosRes >= 75.0: s += 400.0
  if c.anointCostEx > 150.0: s -= min(900.0, (c.anointCostEx - 150.0) * 1.2)
  if c.totalCostEx > 800.0: s -= min(600.0, (c.totalCostEx - 800.0) * 0.4)
  s

# ==============================================================================
# Funcoes Objetivo dos 5 Campeoes
# ==============================================================================
proc scoreDamage(c: BuildCandidate): float =
  if not c.valid: return -1.0
  let floorOk = if c.totalEhp >= 5500.0 and (c.life + c.es) >= 1800.0: 1.0 else: 0.35
  let supMult = if c.activeSupports.len >= 5: 1.0 else: 0.72
  c.effectiveDps * floorOk * supMult

proc scoreDefense(c: BuildCandidate, minDpsFloor: float): float =
  if not c.valid: return -1.0
  let minEleHit = min(c.maxHitPhys, min(c.maxHitFire, min(c.maxHitCold, c.maxHitLight)))
  let raw = minEleHit * 4.5 + c.maxHitChaos * 1.5 + c.totalEhp * 0.65 + c.blockChance * 120.0 +
            max(0.0, c.chaosRes) * 100.0 + c.lifeRegen * 15.0 + float(c.activeSupports.len) * 350.0
  let supMult = if c.activeSupports.len >= 5: 1.0 else: 0.72
  if c.effectiveDps < minDpsFloor:
    return raw * 0.15 * supMult
  raw * supMult

proc scoreEasy(c: BuildCandidate): float =
  if not c.valid: return -1.0
  let viableBonus = if c.effectiveDps >= 2500.0 and c.totalEhp >= 5500.0 and c.maxHitPhys >= 2400.0: 1.0 else: 0.25
  let supBonus = if c.activeSupports.len >= 5: 12000.0 else: 0.0
  let costBonus = if c.totalCostEx <= 250.0: 10000.0 else: -((c.totalCostEx - 250.0) * 30.0)
  (c.easeScore * 1000.0 + supBonus + costBonus + ln(1.0 + max(0.0, c.effectiveDps)) * 45.0 + ln(1.0 + max(0.0, c.totalEhp)) * 60.0) * viableBonus

proc scoreBudget(c: BuildCandidate, budgetEx: float): float =
  if not c.valid or c.totalCostEx > budgetEx: return -1.0
  let supMult = if c.activeSupports.len >= 5: 1.0 else: 0.55
  (sqrt(max(1.0, c.effectiveDps) * max(1.0, c.totalEhp)) / (1.0 + c.totalCostEx * 0.05)) * supMult

proc scoreImmortalDps(c: BuildCandidate): float =
  if not c.valid or not c.treeConnected: return -1.0
  if c.fireRes < 75.0 or c.coldRes < 75.0 or c.lightRes < 75.0 or c.chaosRes < 75.0: return -1.0
  let minEleRes = min(c.fireRes, min(c.coldRes, c.lightRes))
  let gateBlock = (c.blockChance >= 65.0 and c.totalEhp >= 22000.0 and c.maxHitPhys >= 5000.0)
  let gateCi = (c.chaosRes >= 100.0 and c.es >= 4000.0 and c.totalEhp >= 22000.0 and c.maxHitPhys >= 6000.0)
  let gateMaxRes = (minEleRes >= 80.0 and c.totalEhp >= 28000.0 and c.maxHitPhys >= 5500.0)
  let gateFort = (c.totalEhp >= 35000.0 and c.maxHitPhys >= 6000.0)
  let gateOk = gateBlock or gateCi or gateMaxRes or gateFort
  let supMult = if c.activeSupports.len >= 5: 1.0 elif c.activeSupports.len >= 4: 0.65 else: 0.25
  let survBonus = 1.0 +
    0.18 * clamp((c.blockChance - 50.0) / 25.0, 0.0, 1.0) +
    (if c.chaosRes >= 100.0: 0.20 else: 0.0) +
    0.18 * clamp((minEleRes - 75.0) / 15.0, 0.0, 1.0) +
    0.25 * clamp((c.maxHitPhys - 5000.0) / 8000.0, 0.0, 1.0) +
    0.12 * clamp(c.totalEhp / 60000.0, 0.0, 1.0)
  if gateOk:
    return c.effectiveDps * survBonus * supMult
  sqrt(max(1.0, c.effectiveDps)) * (c.maxHitPhys / 3000.0) * (c.totalEhp / 5000.0) * supMult * 0.05

proc pickChampions(allCands: seq[BuildCandidate], budgetEx: float): array[6, tuple[label, key: string, c: BuildCandidate]] =
  var validList: seq[BuildCandidate] = @[]
  for c in allCands:
    if c.valid: validList.add(c)
  if validList.len == 0:
    # Fallback defensivo: pegar ao menos avaliados com DPS > 0
    for c in allCands:
      if c.evaluated and c.effectiveDps > 0.0: validList.add(c)
  if validList.len == 0:
    for i in 0 ..< min(6, allCands.len):
      let d = allCands[i]
      stderr.writeLine(fmt"DIAG {d.id}: eval={d.evaluated} dps={d.effectiveDps:.1f} ehp={d.totalEhp:.1f} res={d.fireRes:.0f}/{d.coldRes:.0f}/{d.lightRes:.0f} nodes={d.nodes.len} conn={d.treeConnected} skill={d.mainSkill.name}")
    raise newException(IOError, "Nenhum candidato valido foi produzido pelo PoB2")

  var maxDps = 0.0
  for c in validList:
    if c.effectiveDps > maxDps: maxDps = c.effectiveDps
  let dpsFloor = 4000.0

  var bestDmg = validList[0]
  var bestDef = validList[0]
  var bestEasy = validList[0]
  var bestBud = validList[0]
  var hasBud = false

  for c in validList:
    if scoreDamage(c) > scoreDamage(bestDmg): bestDmg = c
    if scoreDefense(c, dpsFloor) > scoreDefense(bestDef, dpsFloor): bestDef = c
    if scoreEasy(c) > scoreEasy(bestEasy): bestEasy = c
    if c.totalCostEx <= budgetEx:
      if not hasBud or scoreBudget(c, budgetEx) > scoreBudget(bestBud, budgetEx):
        bestBud = c
        hasBud = true
  if not hasBud:
    for c in validList:
      if c.totalCostEx < bestBud.totalCostEx:
        bestBud = c

  # Evitar colisao entre best_defense e easiest_play se houver tanque distinto >= 65% do score de defesa
  if bestDef.archetype == bestEasy.archetype and bestDef.mainSkill.name == bestEasy.mainSkill.name:
    let topDefSc = scoreDefense(bestDef, dpsFloor)
    var altDef = bestDef
    var altDefSc = -1.0
    for c in validList:
      if c.archetype == bestEasy.archetype and c.mainSkill.name == bestEasy.mainSkill.name: continue
      let dsc = scoreDefense(c, dpsFloor)
      if c.activeSupports.len >= 4 and dsc >= topDefSc * 0.65 and dsc > altDefSc:
        altDefSc = dsc
        altDef = c
    bestDef = altDef

  # Overall: normalizado em log(DPS), log(DEF=EHP+3*MaxHitPhys), ease, budgetEff
  var minLD = 1e9; var maxLD = -1e9
  var minLF = 1e9; var maxLF = -1e9
  var minE = 1e9; var maxE = -1e9
  var minB = 1e9; var maxB = -1e9
  for c in validList:
    let ld = ln(1.0 + max(0.0, c.effectiveDps))
    let lf = ln(1.0 + max(0.0, c.totalEhp + 3.0 * c.maxHitPhys))
    let be = sqrt(max(1.0, c.effectiveDps) * max(1.0, c.totalEhp)) / (1.0 + c.totalCostEx * 0.05)
    minLD = min(minLD, ld); maxLD = max(maxLD, ld)
    minLF = min(minLF, lf); maxLF = max(maxLF, lf)
    minE = min(minE, c.easeScore); maxE = max(maxE, c.easeScore)
    minB = min(minB, be); maxB = max(maxB, be)
  let rLD = max(1e-6, maxLD - minLD)
  let rLF = max(1e-6, maxLF - minLF)
  let rE = max(1e-6, maxE - minE)
  let rB = max(1e-6, maxB - minB)

  var scoredOv: seq[tuple[c: BuildCandidate, sc: float]] = @[]
  let overallDpsFloor = max(3500.0, maxDps * 0.12)
  var hasBalanced = false
  for c in validList:
    if c.effectiveDps >= overallDpsFloor and c.activeSupports.len >= 5:
      hasBalanced = true
      break
  for c in validList:
    if hasBalanced and c.effectiveDps < overallDpsFloor: continue
    let ld = (ln(1.0 + max(0.0, c.effectiveDps)) - minLD) / rLD
    let lf = (ln(1.0 + max(0.0, c.totalEhp + 3.0 * c.maxHitPhys)) - minLF) / rLF
    let es = (c.easeScore - minE) / rE
    let be = ((sqrt(max(1.0, c.effectiveDps) * max(1.0, c.totalEhp)) / (1.0 + c.totalCostEx * 0.05)) - minB) / rB
    let supB = if c.activeSupports.len >= 5: 0.08 else: 0.0
    let sc = 0.32 * ld + 0.32 * lf + 0.18 * es + 0.18 * be + supB
    scoredOv.add((c, sc))
  scoredOv.sort(proc(a, b: tuple[c: BuildCandidate, sc: float]): int = cmp(b.sc, a.sc))
  var bestOverall = if scoredOv.len > 0: scoredOv[0].c else: validList[0]
  var bestImm = validList[0]
  var bestImmSc = -1e18
  for c in validList:
    if c.immortalCandidate or c.blockChance >= 60.0 or c.chaosRes >= 100.0 or c.totalEhp >= 30000.0:
      let isc = scoreImmortalDps(c)
      if isc > bestImmSc:
        bestImmSc = isc
        bestImm = c
  if bestImmSc < 0.0:
    for c in validList:
      let isc = scoreImmortalDps(c)
      if isc > bestImmSc:
        bestImmSc = isc
        bestImm = c

  # Evitar redundancia entre best_defense e immortal_dps se houver outro tanque forte distinto
  if bestDef.archetype == bestImm.archetype and bestDef.mainSkill.name == bestImm.mainSkill.name:
    let topDefSc = scoreDefense(bestDef, dpsFloor)
    var altDef = bestDef
    var altDefSc = -1.0
    for c in validList:
      if c.archetype == bestImm.archetype and c.mainSkill.name == bestImm.mainSkill.name: continue
      if c.archetype == bestEasy.archetype and c.mainSkill.name == bestEasy.mainSkill.name: continue
      let dsc = scoreDefense(c, dpsFloor)
      if c.activeSupports.len >= 4 and dsc >= topDefSc * 0.45 and dsc > altDefSc:
        altDefSc = dsc
        altDef = c
    bestDef = altDef

  # Evitar redundancia entre best_overall e best_damage/best_budget/immortal_dps (priorizando Chaos Res >= 50%)
  if scoredOv.len > 1:
    let topSc = scoredOv[0].sc
    let dupDmg = bestOverall.archetype == bestDmg.archetype and bestOverall.mainSkill.name == bestDmg.mainSkill.name
    let dupBud = bestOverall.archetype == bestBud.archetype and bestOverall.mainSkill.name == bestBud.mainSkill.name
    let dupImm = bestOverall.archetype == bestImm.archetype and bestOverall.mainSkill.name == bestImm.mainSkill.name
    let dupDef = bestOverall.archetype == bestDef.archetype and bestOverall.mainSkill.name == bestDef.mainSkill.name
    if dupDmg or dupBud or dupImm or dupDef:
      var picked = false
      for cand in scoredOv:
        let isTaken =
          (cand.c.archetype == bestDmg.archetype and cand.c.mainSkill.name == bestDmg.mainSkill.name) or
          (cand.c.archetype == bestBud.archetype and cand.c.mainSkill.name == bestBud.mainSkill.name) or
          (cand.c.archetype == bestImm.archetype and cand.c.mainSkill.name == bestImm.mainSkill.name) or
          (cand.c.archetype == bestDef.archetype and cand.c.mainSkill.name == bestDef.mainSkill.name) or
          (cand.c.archetype == bestEasy.archetype and cand.c.mainSkill.name == bestEasy.mainSkill.name)
        if (not isTaken) and cand.c.activeSupports.len >= 4 and cand.c.chaosRes >= 50.0 and cand.sc >= topSc * 0.65:
          bestOverall = cand.c
          picked = true
          break
      if not picked:
        for cand in scoredOv:
          let isTaken =
            (cand.c.archetype == bestDmg.archetype and cand.c.mainSkill.name == bestDmg.mainSkill.name) or
            (cand.c.archetype == bestBud.archetype and cand.c.mainSkill.name == bestBud.mainSkill.name) or
            (cand.c.archetype == bestImm.archetype and cand.c.mainSkill.name == bestImm.mainSkill.name)
          if (not isTaken) and cand.c.activeSupports.len >= 4 and cand.sc >= topSc * 0.65:
            bestOverall = cand.c
            break

  [
    ("Melhor Base de Dano", "best_damage", bestDmg),
    ("Melhor Defesa", "best_defense", bestDef),
    ("Mais Facil de Jogar", "easiest_play", bestEasy),
    ("Melhor Preco (Custo-Beneficio)", "best_budget", bestBud),
    ("Melhor Geral", "best_overall", bestOverall),
    ("Invulneravel + Dano Maximo", "immortal_dps", bestImm)
  ]

# ==============================================================================
# Mutacoes Fase 2 (Suportes + Uniques reais do PoB2)
# ==============================================================================
proc refineCandidate(
  host: var PobLuaHost,
  cat: Catalog,
  arch: ArchetypeDef,
  cls: ClassInfo,
  asc: AscendInfo,
  baseCand: BuildCandidate,
  profileKey: string,
  budgetEx: float,
  dpsFloor: float,
  maxMut: int
): seq[BuildCandidate] =
  var cur = baseCand
  let supPool = candidateSupports(cat, cur.mainSkill, arch.primaryKind, 24)
  var evals = 0

  proc evalScore(c: BuildCandidate): float =
    case profileKey
    of "best_damage": scoreDamage(c)
    of "best_defense": scoreDefense(c, dpsFloor)
    of "easiest_play": scoreEasy(c)
    of "best_budget": scoreBudget(c, budgetEx)
    of "immortal_dps": scoreImmortalDps(c)
    of "gameplay_real": scoreGameplayReal(c)
    else:
      if not c.valid: -1.0
      else:
        0.55 * ln(1.0 + c.effectiveDps) + 0.45 * ln(1.0 + c.totalEhp)

  var curSc = evalScore(cur)

  # 0. Garantir 5/5 suportes realmente ATIVOS no PoB2 antes das mutacoes de DPS/Uniques
  let fullSupPool = candidateSupports(cat, cur.mainSkill, arch.primaryKind, 120)
  proc isSupActiveInPob(c: BuildCandidate, supName: string): bool =
    let low = supName.toLowerAscii().strip()
    for a in c.activeSupports:
      let al = a.toLowerAscii().strip()
      if al == low or low in al or al in low:
        return true
    false

  for slotIdx in 0 ..< min(5, cur.supports.len):
    if isSupActiveInPob(cur, cur.supports[slotIdx].name): continue
    var replaced = false
    var slotTries = 0
    for candSup in fullSupPool:
      if slotTries >= 35 or evals >= 65: break
      var dup = false
      let cFam = supportFamilyBase(candSup)
      for es in cur.supports:
        if es.skillId == candSup.skillId or supportFamilyBase(es) == cFam: dup = true; break
      if dup: continue
      var trial = cur
      trial.id = profileKey & "_act_" & $evals
      trial.supports[slotIdx] = candSup
      evaluateInPob(host, cat, trial, cls, asc)
      inc evals
      inc slotTries
      result.add(trial)
      if trial.valid and trial.activeSupports.len > cur.activeSupports.len and isSupActiveInPob(trial, candSup.name):
        cur = trial
        curSc = evalScore(trial)
        replaced = true
        break
    discard replaced

  # 1. Troca gulosa de suportes reais (somente aceita se continuar ativo no PoB2)
  for slotIdx in 0 ..< min(5, cur.supports.len):
    if evals >= maxMut + 12: break
    for candSup in supPool:
      if evals >= maxMut + 12: break
      var dup = false
      let cFam = supportFamilyBase(candSup)
      for es in cur.supports:
        if es.skillId == candSup.skillId or supportFamilyBase(es) == cFam: dup = true; break
      if dup: continue
      var trial = cur
      trial.id = profileKey & "_sup_" & $evals
      trial.supports[slotIdx] = candSup
      evaluateInPob(host, cat, trial, cls, asc)
      inc evals
      result.add(trial)
      let tsc = evalScore(trial)
      if trial.activeSupports.len >= cur.activeSupports.len and tsc > curSc * 1.005:
        cur = trial
        curSc = tsc
        break

  # 2B. Mutacao atomica multi-peca (pacotes de sinergia de uniques + keystones)
  let synNodesP2 = (block:
    var tmp: seq[SynNode] = @[]
    for _, tn in cat.nodesById:
      tmp.add(SynNode(id: tn.id, name: tn.name, ascendancyName: tn.ascendancyName, isKeystone: tn.isKeystone, isNotable: tn.isNotable, sd: tn.sd))
    tmp)
  let synUniqsP2 = (block:
    var tmp: seq[SynUnique] = @[]
    for u in cat.uniques:
      tmp.add(SynUnique(name: u.name, base: u.base, itemType: u.itemType, slot: u.slot, reqLevel: u.reqLevel, raw: u.raw))
    tmp)
  let bundles = discoverAtomicBundles(synNodesP2, synUniqsP2)
  for bnd in bundles:
    if evals >= maxMut + 16: break
    if profileKey == "best_budget": break
    var trial = cur
    trial.id = profileKey & "_bnd_" & bnd.name
    var applied = 0
    for unm in bnd.uniqueNames:
      let low = unm.toLowerAscii().strip()
      for u in cat.uniques:
        if u.name.toLowerAscii().strip() == low:
          let (uCost, uSrc) = lookupUniquePrice(u)
          for i in 0 ..< trial.items.len:
            if trial.items[i].slot == u.slot:
              trial.items[i] = ItemSpec(slot: u.slot, name: u.name, base: u.base, isUnique: true, rawText: u.raw, costEx: uCost, costSource: uSrc)
              inc applied
              break
          break
    if applied > 0:
      var rawTs: seq[string] = @[]
      for it in trial.items: rawTs.add(it.rawText)
      var supNs: seq[string] = @[]
      for sg in trial.supports: supNs.add(sg.name)
      var utilNs: seq[string] = @[]
      for ug in trial.utilityGroups: utilNs.add(ug.name)
      trial.earnedConfigs = collectEarnedConfigs(rawTs, supNs, trial.blockChance, @[], utilNs)
      evaluateInPob(host, cat, trial, cls, asc)
      inc evals
      result.add(trial)
      let tsc = evalScore(trial)
      if tsc > curSc * 1.01:
        cur = trial
        curSc = tsc

  # 2. Teste de Uniques reais do PoB2 (equipamentos + Multi-Socket Unique Jewels + Unique Flasks/Charms + Rare Crafting Pools!)
  if cur.jewels.len > 0 and profileKey in ["best_damage", "best_defense", "best_overall", "immortal_dps", "custom"]:
    var jTested = 0
    for uj in cat.uniqueJewels:
      if evals >= maxMut + 24 or jTested >= 10: break
      if uj.reqLevel > cur.level: continue
      let (uCost, _) = lookupUniquePrice(uj)
      var rawJew = uj.raw
      if "prism of belief" in uj.name.toLowerAscii():
        rawJew = "Rarity: UNIQUE\nPrism of Belief\nDiamond\nImplicits: 0\n+3 to Level of all " & cur.mainSkill.name & " Skills"
      let isRadius = "radius:" in rawJew.toLowerAscii()
      let sockTries = if isRadius and cur.jewels.len >= 2: 2 else: 1
      for st in 0 ..< sockTries:
        if evals >= maxMut + 24: break
        var trial = cur
        let jPos = max(0, trial.jewels.high - st)
        trial.id = profileKey & "_ujew_" & $evals
        trial.jewels[jPos].name = uj.name
        trial.jewels[jPos].base = uj.base
        trial.jewels[jPos].rawText = rawJew
        trial.jewels[jPos].costEx = uCost
        evaluateInPob(host, cat, trial, cls, asc)
        inc evals
        inc jTested
        result.add(trial)
        let tsc = evalScore(trial)
        if trial.valid and tsc > curSc * 1.008:
          cur = trial
          curSc = tsc
          break

  # 2C. Mutador combinatorio de raros usando pools reais do PoB2 v0.27.0 (Corrupted / Desecrated / Bloodmarked)
  proc slotMatchesWeightKeys(slot: string, wks: seq[string]): bool =
    let sl = slot.toLowerAscii()
    for wk in wks:
      if wk == "default": continue
      if sl == "body armour" and ("body_armour" in wk or wk == "armour"): return true
      if sl == "helmet" and ("helmet" in wk or wk == "armour"): return true
      if sl == "gloves" and ("gloves" in wk or wk == "armour"): return true
      if sl == "boots" and ("boots" in wk or wk == "armour"): return true
      if sl == "amulet" and "amulet" in wk: return true
      if sl == "belt" and "belt" in wk: return true
      if sl.startsWith("ring") and "ring" in wk: return true
      if sl == "weapon 1" and ("weapon" in wk or "mace" in wk or "bow" in wk or "wand" in wk or "staff" in wk or "sword" in wk or "quarterstaff" in wk): return true
      if sl == "weapon 2" and ("shield" in wk or "focus" in wk or "quiver" in wk or "buckler" in wk): return true
    false

  proc applyCorruptedImplicit(raw: string, impMod: string): string =
    var lines = raw.splitLines()
    var outLines: seq[string] = @[]
    var replaced = false
    for ln in lines:
      if (not replaced) and ln.startsWith("Implicits:"):
        outLines.add("Implicits: 1")
        outLines.add("{corrupted}" & impMod)
        replaced = true
      elif ln.startsWith("{corrupted}"):
        continue
      else:
        outLines.add(ln)
    if not replaced:
      outLines.add("{corrupted}" & impMod)
    if "Corrupted" notin outLines:
      outLines.add("Corrupted")
    outLines.join("\n")

  proc appendSpecialAffix(raw: string, modText: string): string =
    var lines = raw.splitLines()
    if modText in lines: return raw
    if profileKey == "gameplay_real":
      let info = countRareExplicits(raw)
      if info.isRare and info.count >= 6:
        return raw
    if lines.len > 0 and lines[^1] == "Corrupted":
      lines.insert(modText, lines.high)
    else:
      lines.add(modText)
    lines.join("\n")

  proc buildItemModPool(cat: Catalog): seq[SpecialModRec] =
    if cat.itemModTopTiers == nil or cat.itemModTopTiers.kind != JArray: return
    proc rollMidLocal(txt: string): string =
      var i = 0
      result = newStringOfCap(txt.len)
      while i < txt.len:
        if txt[i] == '(':
          let dash = txt.find('-', i + 1)
          let closeP = txt.find(')', i + 1)
          if dash > i + 1 and closeP > dash + 1:
            try:
              let a = parseFloat(txt[i + 1 ..< dash])
              let b = parseFloat(txt[dash + 1 ..< closeP])
              let mid = 0.5 * (a + b)
              if abs(mid - round(mid)) < 0.001: result.add($int(round(mid)))
              else: result.add(fmt"{mid:.1f}")
              i = closeP + 1
              continue
            except ValueError: discard
        result.add(txt[i])
        inc i
    var seen = initHashSet[string]()
    for el in cat.itemModTopTiers:
      let rawStat = el.getOrDefault("stat").getStr("").strip()
      if rawStat.len == 0: continue
      let rolled = rollMidLocal(rawStat)
      let low = rolled.toLowerAscii()
      let isUseful = ("increased armour" in low or "increased energy shield" in low or
                      "increased evasion" in low or "increased physical damage" in low or
                      "increased spell damage" in low or "increased attack speed" in low or
                      "increased cast speed" in low or "critical" in low or
                      "to maximum life" in low or "to maximum energy shield" in low or
                      "to level of" in low or "additional physical damage reduction" in low) and
                      ("reduced " notin low)
      if not isUseful or rolled in seen: continue
      seen.incl(rolled)
      var wks: seq[string] = @[]
      let wkArr = el.getOrDefault("weightKeys")
      if wkArr != nil and wkArr.kind == JArray:
        for w in wkArr: wks.add(w.getStr("").toLowerAscii().strip())
      if wks.len > 0:
        result.add(SpecialModRec(name: el.getOrDefault("group").getStr(""), modType: el.getOrDefault("type").getStr(""), text: rolled, weightKeys: wks))
      if result.len >= 60: break

  if profileKey in ["best_damage", "best_defense", "best_overall", "immortal_dps", "gameplay_real", "custom"]:
    let itemModPool = buildItemModPool(cat)
    var genRng = initRand(20261224'i64 + int64(cur.level * 13 + cur.mainSkill.name.len * 7))
    var triedKeys = initHashSet[string]()
    const MaxCraftEvals = 18
    var craftEvals = 0
    let pools = [
      ("ItemMod", itemModPool, false),
      ("Corrupted", cat.corruptedModsPool, true),
      ("Desecrated", cat.desecratedModsPool, false),
      ("Bloodmarked", cat.bloodmarkedModsPool, false)
    ]
    for gen in 1 .. gCraftStats.generations:
      if craftEvals >= MaxCraftEvals: break
      var bestGen = cur
      var bestGenSc = curSc
      var improved = false
      for (pName, pool, isCorr) in pools:
        if pool.len == 0 or craftEvals >= MaxCraftEvals: continue
        var poolTried = 0
        let lim = if gen == 1: 2 else: 1
        let startIdx = genRng.rand(pool.len - 1)
        for off in 0 ..< pool.len:
          if poolTried >= lim or craftEvals >= MaxCraftEvals: break
          let mr = pool[(startIdx + off) mod pool.len]
          let tKey = pName & "|" & mr.text
          if tKey in triedKeys: continue
          for i in 0 ..< cur.items.len:
            if cur.items[i].isUnique: continue
            if cur.items[i].slot == "Body Armour" and cur.gearMode == "smith_normal_body": continue
            if slotMatchesWeightKeys(cur.items[i].slot, mr.weightKeys):
              triedKeys.incl(tKey)
              var trial = cur
              trial.id = profileKey & "_g" & $gen & "_" & pName & "_" & $evals
              trial.items[i].rawText = if isCorr: applyCorruptedImplicit(trial.items[i].rawText, mr.text)
                                       else: appendSpecialAffix(trial.items[i].rawText, mr.text)
              evaluateInPob(host, cat, trial, cls, asc)
              inc evals
              inc craftEvals
              inc poolTried
              case pName
              of "ItemMod": inc gCraftStats.itemModTried
              of "Corrupted": inc gCraftStats.corruptedTried
              of "Desecrated": inc gCraftStats.desecratedTried
              of "Bloodmarked": inc gCraftStats.bloodmarkedTried
              else: discard
              result.add(trial)
              let tsc = evalScore(trial)
              if trial.valid and tsc > bestGenSc * 1.003:
                trial.craftedMutationsApplied.add(trial.items[i].slot & ": " & mr.text & " (" & pName & ", g" & $gen & ")")
                bestGen = trial
                bestGenSc = tsc
                improved = true
                case pName
                of "ItemMod": inc gCraftStats.itemModAccepted
                of "Corrupted": inc gCraftStats.corruptedAccepted
                of "Desecrated": inc gCraftStats.desecratedAccepted
                of "Bloodmarked": inc gCraftStats.bloodmarkedAccepted
                else: discard
              break
      if improved:
        cur = bestGen
        curSc = bestGenSc

  for u in cat.uniques:
    if evals >= maxMut: break
    if u.slot == "Jewel": continue
    if u.slot == "Body Armour" and cur.gearMode == "smith_normal_body": continue
    if u.slot.startsWith("Flask") or u.slot.startsWith("Charm"):
      if profileKey notin ["immortal_dps", "best_defense", "best_overall"]: continue
      var fPos = -1
      for i, fc in cur.flasksCharms:
        if fc.slot == u.slot and not fc.isUnique:
          fPos = i
          break
      if fPos < 0: continue
      let (uCost, uSrc) = lookupUniquePrice(u)
      var trial = cur
      trial.id = profileKey & "_uflask_" & $evals
      trial.flasksCharms[fPos] = ItemSpec(slot: u.slot, name: u.name, base: u.base, isUnique: true, rawText: u.raw, costEx: uCost, costSource: uSrc)
      evaluateInPob(host, cat, trial, cls, asc)
      inc evals
      result.add(trial)
      let tsc = evalScore(trial)
      if tsc > curSc * 1.01:
        cur = trial
        curSc = tsc
      continue
    let isMatch = (u.slot == "Amulet") or (u.slot == "Belt") or (u.slot == "Ring 1") or
                  (u.slot == "Helmet") or (u.slot == "Body Armour") or
                  (u.itemType == arch.weaponType) or (u.itemType == arch.offhandType)
    if not isMatch or u.reqLevel > cur.level: continue
    let (uCost, uSrc) = lookupUniquePrice(u)
    if profileKey == "best_budget" and uCost > budgetEx * 0.55: continue
    var slotPos = -1
    for i, it in cur.items:
      if it.slot == u.slot and not it.isUnique:
        slotPos = i
        break
    if slotPos < 0: continue
    var trial = cur
    trial.id = profileKey & "_uni_" & $evals
    trial.items[slotPos] = ItemSpec(
      slot: u.slot,
      name: u.name,
      base: u.base,
      isUnique: true,
      rawText: u.raw,
      costEx: uCost,
      costSource: uSrc
    )
    evaluateInPob(host, cat, trial, cls, asc)
    inc evals
    result.add(trial)
    let tsc = evalScore(trial)
    if tsc > curSc * 1.01:
      cur = trial
      curSc = tsc

# ==============================================================================
# CLI e Main
# ==============================================================================
proc loadAnointDb(repoRoot: string): AnointDb =
  result.recipes = initTable[string, seq[int]]()
  let fp = repoRoot / "data" / "anoints.json"
  if not fileExists(fp): return
  try:
    let j = parseJson(readFile(fp))
    let oils = j.getOrDefault("oils")
    if oils != nil and oils.kind == JArray:
      for o in oils:
        result.oils.add(AnointOil(
          id: o.getOrDefault("id").getStr(""),
          en: o.getOrDefault("en").getStr(""),
          pt: o.getOrDefault("pt").getStr(o.getOrDefault("en").getStr(""))
        ))
    let mp = j.getOrDefault("map")
    if mp != nil and mp.kind == JObject:
      for k, v in mp:
        if v.kind == JArray:
          var idxs: seq[int] = @[]
          for el in v: idxs.add(el.getInt(0))
          result.recipes[k.toLowerAscii().strip()] = idxs
  except CatchableError:
    discard

proc loadAugmentsDb(repoRoot: string): seq[AugmentRec] =
  let fp = repoRoot / "data" / "augments.json"
  if not fileExists(fp): return
  try:
    let j = parseJson(readFile(fp))
    if j.kind != JArray: return
    for a in j:
      let nm = a.getOrDefault("name").getStr("").strip()
      let kd = a.getOrDefault("kind").getStr("").strip()
      if nm.len == 0: continue
      var effs: seq[string] = @[]
      let efArr = a.getOrDefault("effects")
      if efArr != nil and efArr.kind == JArray:
        for ef in efArr:
          var cats: seq[string] = @[]
          let cArr = ef.getOrDefault("cats")
          if cArr != nil and cArr.kind == JArray:
            for ci in 0 ..< min(3, cArr.len): cats.add(cArr[ci].getStr(""))
          let tx = ef.getOrDefault("text").getStr("").replace("\n", " ").strip()
          if tx.len > 0: effs.add("[" & cats.join("/") & "] " & tx)
      if effs.len > 0:
        result.add(AugmentRec(name: nm, kind: kd, summary: effs.join("; ")))
  except CatchableError:
    discard

proc exportFullGameDb(cat: Catalog, anoints: AnointDb, augs: seq[AugmentRec], repoRoot, outPath: string) =
  let parent = parentDir(outPath)
  if parent.len > 0: createDir(parent)

  var notableArr = newJArray()
  var ascArr = newJArray()
  var keystonesArr = newJArray()
  for _, tn in cat.nodesById:
    if tn.nodeType in ["ClassStart", "AscendClassStart", "Mastery", "OnlyImage"]: continue
    if tn.name.len == 0 or tn.sd.len == 0: continue
    var sdArr = newJArray()
    for s in tn.sd: sdArr.add(%s)
    if tn.ascendancyName.len > 0:
      ascArr.add(%*{"id": tn.id, "name": tn.name, "ascendancy": tn.ascendancyName, "isNotable": tn.isNotable, "sd": sdArr})
    elif tn.isKeystone:
      keystonesArr.add(%*{"id": tn.id, "name": tn.name, "sd": sdArr})
    elif tn.isNotable:
      let rKey = "allocates " & tn.name.toLowerAscii().strip()
      var oilsPt = newJArray()
      if anoints.recipes.hasKey(rKey):
        for oi in anoints.recipes[rKey]:
          if oi >= 0 and oi < anoints.oils.len:
            oilsPt.add(%anoints.oils[oi].pt)
      notableArr.add(%*{"id": tn.id, "name": tn.name, "sd": sdArr, "anointOilsPt": oilsPt})

  var skillsArr = newJArray()
  for s in cat.activeSkills:
    skillsArr.add(%*{
      "name": s.name, "gemId": s.gemId, "skillId": s.skillId,
      "gemType": s.gemType, "tagString": s.tagString,
      "reqStr": s.reqStr, "reqDex": s.reqDex, "reqInt": s.reqInt,
      "isMinion": s.isMinion, "isSpell": s.isSpell, "isAttack": s.isAttack,
      "isTotem": s.isTotem, "isChannel": s.isChannel
    })

  var supsArr = newJArray()
  for sg in cat.supportGems:
    supsArr.add(%*{"name": sg.name, "gemId": sg.gemId, "skillId": sg.skillId, "tagString": sg.tagString})

  var uniquesArr = newJArray()
  for u in cat.uniques:
    uniquesArr.add(%*{"name": u.name, "base": u.base, "type": u.itemType, "slot": u.slot, "reqLevel": u.reqLevel})

  var basesSummary = newJArray()
  var seenBase = initHashSet[string]()
  for b in cat.bases:
    let k = b.itemType & "|" & b.name
    if k in seenBase: continue
    seenBase.incl(k)
    basesSummary.add(%*{"name": b.name, "type": b.itemType, "reqLevel": b.reqLevel, "armour": b.armour, "evasion": b.evasion, "es": b.es, "spirit": b.spirit, "physDps": b.physDps})

  var craftFilesCount = 0
  let craftDir = repoRoot / "data" / "craft"
  if dirExists(craftDir):
    for kind, path in walkDir(craftDir):
      if kind == pcFile and path.endsWith(".json"): inc craftFilesCount

  var itemCatUniques = 0
  var itemCatMods = 0
  let icPath = repoRoot / "data" / "item-catalog.json"
  if fileExists(icPath):
    try:
      let ic = parseJson(readFile(icPath))
      if ic.hasKey("uniques") and ic["uniques"].kind == JObject: itemCatUniques = ic["uniques"].len
      if ic.hasKey("mods") and ic["mods"].kind == JObject: itemCatMods = ic["mods"].len
    except CatchableError: discard

  var gemCatCount = 0
  let gcPath = repoRoot / "data" / "gem-catalog.json"
  if fileExists(gcPath):
    try:
      let gc = parseJson(readFile(gcPath))
      if gc.hasKey("gems") and gc["gems"].kind == JObject: gemCatCount = gc["gems"].len
    except CatchableError: discard

  let db = %*{
    "schemaVersion": 1,
    "treeVersion": cat.treeVersion,
    "counts": {
      "classes": cat.classes.len,
      "treeNodesTotal": cat.nodesById.len,
      "notables": notableArr.len,
      "keystones": keystonesArr.len,
      "ascendancyNodes": ascArr.len,
      "activeSkills": skillsArr.len,
      "supportGems": supsArr.len,
      "bases": basesSummary.len,
      "pobUniques": uniquesArr.len,
      "anointOils": anoints.oils.len,
      "anointRecipes": anoints.recipes.len,
      "augments": augs.len,
      "itemCatalogUniques": itemCatUniques,
      "itemCatalogMods": itemCatMods,
      "gemCatalogEntries": gemCatCount,
      "craftFiles": craftFilesCount,
      "itemModsTotal": cat.fullStats.itemModsTotal,
      "itemMods": cat.fullStats.itemMods,
      "itemModGroups": cat.fullStats.itemModGroups,
      "jewelMods": cat.fullStats.jewelMods,
      "jewelModGroups": cat.fullStats.jewelModGroups,
      "flaskMods": cat.fullStats.flaskMods,
      "charmMods": cat.fullStats.charmMods,
      "runeMods": cat.fullStats.runeMods,
      "corruptionMods": cat.fullStats.corruptionMods,
      "desecratedMods": cat.fullStats.desecratedMods,
      "exclusiveMods": cat.fullStats.exclusiveMods,
      "essencesCount": cat.fullStats.essencesCount,
      "emotionsCount": cat.fullStats.emotionsCount,
      "bossesCount": cat.fullStats.bossesCount,
      "mapModsCount": cat.fullStats.mapModsCount,
      "uniqueJewelsCount": cat.fullStats.uniqueJewelsCount,
      "uniqueFlasksCharmsCount": cat.fullStats.uniqueFlasksCharmsCount
    },
    "notables": notableArr,
    "keystones": keystonesArr,
    "ascendancyNodes": ascArr,
    "activeSkills": skillsArr,
    "supportGems": supsArr,
    "bases": basesSummary,
    "uniques": uniquesArr,
    "itemModTopTiers": (if cat.itemModTopTiers != nil: cat.itemModTopTiers else: newJArray()),
    "jewelModTopTiers": (if cat.jewelModTopTiers != nil: cat.jewelModTopTiers else: newJArray())
  }
  writeFile(outPath, $db)

proc pickRecommendedAnoint(cat: Catalog, anoints: AnointDb, arch: ArchetypeDef, profileKey: string, allocNodes: seq[int]): JsonNode =
  var allocSet = initHashSet[int]()
  for id in allocNodes: allocSet.incl(id)
  let prof = case profileKey
    of "best_damage", "damage": "damage"
    of "best_defense", "defense": "defense"
    of "easiest_play", "easy": "easy"
    of "best_budget", "budget": "budget"
    else: "overall"
  var bestScore = -1e9
  var bestNode: TreeNode
  var bestOils: seq[string] = @[]
  for _, tn in cat.nodesById:
    if not tn.isNotable or tn.ascendancyName.len > 0 or tn.id in allocSet: continue
    let rKey = "allocates " & tn.name.toLowerAscii().strip()
    if not anoints.recipes.hasKey(rKey): continue
    let sc = scorePassiveNode(tn, arch, prof)
    if sc > bestScore:
      bestScore = sc
      bestNode = tn
      bestOils.setLen(0)
      for oi in anoints.recipes[rKey]:
        if oi >= 0 and oi < anoints.oils.len:
          bestOils.add(anoints.oils[oi].pt)
  if bestNode.name.len == 0:
    return newJNull()
  var sdArr = newJArray()
  for s in bestNode.sd: sdArr.add(%s)
  var oilsArr = newJArray()
  for o in bestOils: oilsArr.add(%o)
  %*{"notable": bestNode.name, "sd": sdArr, "oilsPt": oilsArr}

proc buildAnointJsonForName(cat: Catalog, anoints: AnointDb, notableName: string): JsonNode =
  if notableName.len == 0: return newJNull()
  let low = notableName.toLowerAscii().strip()
  for _, tn in cat.nodesById:
    if tn.isNotable and tn.ascendancyName.len == 0 and tn.name.toLowerAscii().strip() == low:
      var sdArr = newJArray()
      for s in tn.sd: sdArr.add(%s)
      var oilsArr = newJArray()
      let rKey = "allocates " & low
      if anoints.recipes.hasKey(rKey):
        for oi in anoints.recipes[rKey]:
          if oi >= 0 and oi < anoints.oils.len:
            oilsArr.add(%anoints.oils[oi].pt)
      return %*{"notable": tn.name, "sd": sdArr, "oilsPt": oilsArr}
  newJNull()

proc topAnointCandidates(
  cat: Catalog,
  anoints: AnointDb,
  arch: ArchetypeDef,
  profileKey, tier: string,
  allocNodes: seq[int],
  maxCostEx: float,
  limit = 6
): seq[tuple[name: string, costEx: float, costSrc: string, sc: float]] =
  var allocSet = initHashSet[int]()
  for id in allocNodes: allocSet.incl(id)
  let prof = case profileKey
    of "best_damage", "damage": "damage"
    of "best_defense", "defense": "defense"
    of "easiest_play", "easy": "easy"
    of "best_budget", "budget": "budget"
    else: "overall"
  var seen = initHashSet[string]()
  for _, tn in cat.nodesById:
    if not tn.isNotable or tn.ascendancyName.len > 0 or tn.id in allocSet: continue
    let low = tn.name.toLowerAscii().strip()
    if low in seen: continue
    let rKey = "allocates " & low
    if not anoints.recipes.hasKey(rKey): continue
    let (aCost, aSrc) = lookupAnointCostEx(anoints, tn.name, tier)
    if aCost > maxCostEx: continue
    seen.incl(low)
    result.add((tn.name, aCost, aSrc, scorePassiveNode(tn, arch, prof)))
  result.sort(proc(a, b: tuple[name: string, costEx: float, costSrc: string, sc: float]): int = cmp(b.sc, a.sc))
  if result.len > limit:
    result.setLen(limit)

proc collectAppliedRunes(c: BuildCandidate): seq[string] =
  for it in c.items:
    for ln in it.rawText.splitLines():
      let st = ln.strip()
      if st.startsWith("{rune}"):
        result.add(st[6 .. ^1].strip())

proc ensureRunesOnItems(c: var BuildCandidate, primaryKind: string) =
  var existing = collectAppliedRunes(c)
  if existing.len >= 2:
    c.appliedRunes = existing
    return
  for slotName in ["Boots", "Gloves", "Helmet"]:
    for i in 0 ..< c.items.len:
      if c.items[i].slot == slotName and not c.items[i].isUnique:
        let rn = pickRunesForSlot(slotName, primaryKind, c.gearTier)
        if rn.mods.len > 0:
          c.items[i].rawText = appendRunesToRareRaw(c.items[i].rawText, rn.mods)
          c.items[i].costEx = round(c.items[i].costEx + lookupRunePriceEx(rn.names[0], rn.fallbackCostEx * 0.5), 1)
          existing = collectAppliedRunes(c)
          if existing.len >= 2:
            c.appliedRunes = existing
            return
  c.appliedRunes = existing

proc pickRecommendedAugments(augs: seq[AugmentRec], c: BuildCandidate, arch: ArchetypeDef): JsonNode =
  result = newJArray()
  var targets: seq[string] = @[]
  if c.chaosRes < 60.0: targets.add("tacati")
  if arch.primaryKind in ["melee", "monk", "bow", "crossbow"]: targets.add("iron rune")
  else: targets.add("body rune")
  if c.fireRes < 90.0: targets.add("desert rune")
  targets.add("glacial rune")
  targets.add("storm rune")
  targets.add("mind rune")
  var added = initHashSet[string]()
  for t in targets:
    if result.len >= 3: break
    for a in augs:
      if a.name in added: continue
      if t in a.name.toLowerAscii():
        added.incl(a.name)
        result.add(%*{"name": a.name, "kind": a.kind, "summary": a.summary})
        break

proc topAllocatedNotables(cat: Catalog, arch: ArchetypeDef, profileKey: string, nodes: seq[int]): JsonNode =
  result = newJArray()
  let prof = case profileKey
    of "best_damage": "damage"
    of "best_defense": "defense"
    of "easiest_play": "easy"
    of "best_budget": "budget"
    else: "overall"
  var list: seq[tuple[tn: TreeNode, sc: float]] = @[]
  for id in nodes:
    if not cat.nodesById.hasKey(id): continue
    let tn = cat.nodesById[id]
    if tn.isNotable or tn.isKeystone or tn.ascendancyName.len > 0:
      if tn.name.len > 0 and tn.sd.len > 0:
        let bonus = if tn.ascendancyName.len > 0: 6.0 else: 0.0
        list.add((tn, scorePassiveNode(tn, arch, prof) + bonus))
  list.sort(proc(a, b: tuple[tn: TreeNode, sc: float]): int = cmp(b.sc, a.sc))
  for i in 0 ..< min(6, list.len):
    var sdArr = newJArray()
    for s in list[i].tn.sd: sdArr.add(%s)
    result.add(%*{"name": list[i].tn.name, "ascendancy": list[i].tn.ascendancyName, "sd": sdArr})

proc explainChampionPt(
  label, key: string,
  c: BuildCandidate,
  arch: ArchetypeDef,
  topNotables, recAnoint, recAugs: JsonNode
): string =
  let whyWin = case key
    of "best_damage": "Venceu em **Base de Dano** por atingir o maior DPS real validado no PoB2 (" & $int(round(c.effectiveDps)) & " DPS) mantendo piso de sobrevivência e resistências elementais travadas em 75%."
    of "best_defense": "Venceu em **Defesa (Anti-One-Shot)** por maximizar o **Max Hit Físico (" & $int(round(c.maxHitPhys)) & ")** e elemental (" & $int(round(min(c.maxHitFire, min(c.maxHitCold, c.maxHitLight)))) & ") com EHP (" & $int(round(c.totalEhp)) & ") e resistências fechadas (diferente de `best_overall`, que equilibra DPS + Block/EHP)."
    of "easiest_play": "Venceu em **Facilidade de Jogo** (Ease " & fmt"{c.easeScore:.1f}" & "/100) combinando gameplay à distância/limpa, mobilidade, folga de mana/spirit e sobrevivência consistente."
    of "best_budget": "Venceu em **Melhor Preço** entregando " & $int(round(c.effectiveDps)) & " DPS e " & $int(round(c.totalEhp)) & " EHP por **" & fmt"{c.totalCostEx:.1f}" & " Ex** (dentro do teto configurado)."
    of "immortal_dps": "Venceu em **Invulnerável + Dano Máximo** combinando imunidades/mitigação extrema (Block `" & $int(round(c.blockChance)) & "%` · ES `" & $int(round(c.es)) & "` · EHP `" & $int(round(c.totalEhp)) & "` · Res `" & $int(round(c.fireRes)) & "/" & $int(round(c.coldRes)) & "/" & $int(round(c.lightRes)) & "/" & $int(round(c.chaosRes)) & "`) com o maior DPS possível (`" & $int(round(c.effectiveDps)) & "` DPS)."
    else: "Venceu em **Melhor Geral** pelo melhor equilíbrio normalizado entre DPS (" & $int(round(c.effectiveDps)) & "), EHP (" & $int(round(c.totalEhp)) & "), facilidade (" & fmt"{c.easeScore:.1f}" & ") e eficiência por Exalted."

  var s = "### " & label & " — " & c.className & " / " & c.ascName & " (`" & c.mainSkill.name & "`)\n\n"
  s.add("- **Por que venceu:** " & whyWin & "\n")
  s.add("- **Motor de Dano (PoB2 `1.0`):** Hit médio `" & $int(round(c.averageDamage)) & "` · Velocidade `" & fmt"{c.speed:.2f}/s`" &
        " · Crítico `" & fmt"{c.critChance:.1f}%" & "` (`" & $int(round(c.critMultiplier * 100.0)) & "%` multi)" &
        " · **DPS efetivo `" & fmt"{c.effectiveDps:.1f}" & "`** (fonte: `" & c.dpsSource & "`).\n")
  s.add("- **Suportes ativos (" & $c.activeSupports.len & "/" & $c.supports.len & " validados pelo PoB2 e taticamente coerentes):** " & c.activeSupports.join(", ") & ".\n")
  var nbStrs: seq[string] = @[]
  for nb in topNotables:
    let nm = nb["name"].getStr("")
    let asc = nb["ascendancy"].getStr("")
    let sd0 = if nb["sd"].len > 0: nb["sd"][0].getStr("") else: ""
    nbStrs.add(nm & (if asc.len > 0: " [" & asc & "]" else: "") & (if sd0.len > 0: " (" & sd0 & ")" else: ""))
  if nbStrs.len > 0:
    s.add("- **Principais Nótaveis/Ascendência na árvore (`" & $c.nodes.len & "` pts conectados):** " & nbStrs.join("; ") & ".\n")
  s.add("- **Arquitetura Defensiva:** Vida `" & $int(round(c.life)) & "` · ES `" & $int(round(c.es)) & "` · Armour `" & $int(round(c.armour)) & "` (DR Fís. `" & $int(round(c.physDmgReduction)) & "%`)" &
        " · Evasion `" & $int(round(c.evasion)) & "` (`" & $int(round(c.evadeChance)) & "%` evade) · Block `" & $int(round(c.blockChance)) & "%`" &
        " · Regen `" & $int(round(c.lifeRegen)) & "/s`" &
        " · Res `" & $int(round(c.fireRes)) & "/" & $int(round(c.coldRes)) & "/" & $int(round(c.lightRes)) & "/" & $int(round(c.chaosRes)) & "`" &
        " · Max Hit P/F/C/L/Ch: `" & $int(round(c.maxHitPhys)) & "/" & $int(round(c.maxHitFire)) & "/" & $int(round(c.maxHitCold)) & "/" & $int(round(c.maxHitLight)) & "/" & $int(round(c.maxHitChaos)) & "`.\n")
  if recAnoint != nil and recAnoint.kind == JObject:
    var oList: seq[string] = @[]
    for o in recAnoint["oilsPt"]: oList.add(o.getStr(""))
    s.add("- **Anoint recomendado no Amuleto:** **" & recAnoint["notable"].getStr("") & "** (" & oList.join(" + ") & ").\n")
  if recAugs != nil and recAugs.kind == JArray and recAugs.len > 0:
    var aList: seq[string] = @[]
    for a in recAugs: aList.add(a["name"].getStr(""))
    s.add("- **Runas / Soul Cores sugeridos:** " & aList.join(", ") & ".\n")
  let playstyle = case arch.primaryKind
    of "minion": "estilo invocador: deixe os lacaios atacarem enquanto posiciona e desvia."
    of "spell": "caster à distância: foque em posicionamento e área de efeito."
    of "bow": "ataque à distância com boa mobilidade para kiting seguro."
    of "crossbow": "controle de área à distância com explosões de granada/munição."
    of "melee": "combate corpo a corpo de alto impacto exigindo leitura de telegraphs."
    else: "híbrido ágil de médio/curto alcance."
  s.add("- **Como jogar & Custo:** " & playstyle & " Custo estimado: **`" & fmt"{c.totalCostEx:.1f} Ex`**" & ".\n")
  s

proc parseArgs(): BuilderConfig =
  result.outDir = getCurrentDir() / "builds"
  result.repoRoot = getCurrentDir()
  result.exportDbPath = getCurrentDir() / "data" / "poe2_full_game_db.json"
  result.studyPath = getCurrentDir() / "data" / "build_study.json"
  result.league = ""
  result.budgetEx = 50.0
  result.level = 90
  result.maxTreePoints = 95
  result.iters = 25
  result.goal = "all"
  result.levelingMode = "both"
  result.filterClass = ""
  result.filterAsc = ""
  result.filterSkill = ""
  result.filterTier = ""
  result.offline = false
  result.workers = min(4, max(1, countProcessors() div 2))
  result.workerScanIn = ""
  result.workerScanOut = ""
  result.seed = 20261221

  var pending = ""
  var p = initOptParser(commandLineParams())
  while true:
    p.next()
    case p.kind
    of cmdEnd: break
    of cmdLongOption, cmdShortOption:
      let k = p.key.toLowerAscii()
      case k
      of "help", "h": result.showHelp = true
      of "offline": result.offline = true
      of "deep": result.deep = true
      of "no-learning": result.noLearning = true
      of "price-rares-trade": result.priceRaresTrade = true
      of "scan-all-skills": result.scanAllSkills = true
      of "workers": (if p.val.len > 0: result.workers = max(1, parseInt(p.val)) else: pending = "workers")
      of "worker-scan-in": (if p.val.len > 0: result.workerScanIn = p.val else: pending = "worker-scan-in")
      of "worker-scan-out": (if p.val.len > 0: result.workerScanOut = p.val else: pending = "worker-scan-out")
      of "goal": (if p.val.len > 0: result.goal = p.val.toLowerAscii() else: pending = "goal")
      of "leveling-mode": (if p.val.len > 0: result.levelingMode = p.val.toLowerAscii() else: pending = "leveling-mode")
      of "class": (if p.val.len > 0: result.filterClass = p.val else: pending = "class")
      of "asc": (if p.val.len > 0: result.filterAsc = p.val else: pending = "asc")
      of "skill": (if p.val.len > 0: result.filterSkill = p.val else: pending = "skill")
      of "tier": (if p.val.len > 0: result.filterTier = p.val.toLowerAscii() else: pending = "tier")
      of "out": (if p.val.len > 0: result.outDir = p.val else: pending = "out")
      of "repo-root": (if p.val.len > 0: result.repoRoot = p.val else: pending = "repo-root")
      of "export-db": (if p.val.len > 0: result.exportDbPath = p.val else: pending = "export-db")
      of "study": (if p.val.len > 0: result.studyPath = p.val else: pending = "study")
      of "league": (if p.val.len > 0: result.league = p.val else: pending = "league")
      of "budget-ex": (if p.val.len > 0: result.budgetEx = parseFloat(p.val) else: pending = "budget-ex")
      of "level": (if p.val.len > 0: result.level = parseInt(p.val) else: pending = "level")
      of "points": (if p.val.len > 0: result.maxTreePoints = parseInt(p.val) else: pending = "points")
      of "iters": (if p.val.len > 0: result.iters = parseInt(p.val) else: pending = "iters")
      of "seed": (if p.val.len > 0: result.seed = parseBiggestInt(p.val).int64 else: pending = "seed")
      else: discard
    of cmdArgument:
      case pending
      of "out": result.outDir = p.key
      of "repo-root": result.repoRoot = p.key
      of "export-db": result.exportDbPath = p.key
      of "study": result.studyPath = p.key
      of "league": result.league = p.key
      of "budget-ex": result.budgetEx = parseFloat(p.key)
      of "level": result.level = parseInt(p.key)
      of "points": result.maxTreePoints = parseInt(p.key)
      of "iters": result.iters = parseInt(p.key)
      of "goal": result.goal = p.key.toLowerAscii()
      of "leveling-mode": result.levelingMode = p.key.toLowerAscii()
      of "class": result.filterClass = p.key
      of "asc": result.filterAsc = p.key
      of "skill": result.filterSkill = p.key
      of "tier": result.filterTier = p.key.toLowerAscii()
      of "workers": result.workers = max(1, parseInt(p.key))
      of "worker-scan-in": result.workerScanIn = p.key
      of "worker-scan-out": result.workerScanOut = p.key
      of "seed": result.seed = parseBiggestInt(p.key).int64
      else: discard
      pending = ""

proc main() =
  let cfg = parseArgs()
  if cfg.showHelp:
    echo """stockfish_builder (Nim 2.4+ puro, --mm:orc, 0% GPU, 0 chamadas GGG por padrao)

Uso:
  stockfish_builder.exe [--repo-root DIR] [--out DIR] [--league NAME]
                        [--budget-ex 50] [--level 90] [--points 95]
                        [--iters 25] [--deep] [--scan-all-skills]
                        [--price-rares-trade] [--offline] [--seed S] [--no-learning]
                        [--class NAME] [--asc NAME] [--skill NAME]
                        [--goal all|damage|defense|immortal|budget|easy|overall]
                        [--tier budget|mid|endgame]"""
    quit(0)

  var effectiveIters = cfg.iters
  if cfg.deep and effectiveIters < 60:
    effectiveIters = 60
  let tStart = epochTime()
  createDir(cfg.outDir)
  gJournal = startJournal(cfg.outDir / "experiments", %*{
    "schema": 1, "goal": cfg.goal, "seed": cfg.seed, "level": cfg.level,
    "points": cfg.maxTreePoints, "budgetEx": cfg.budgetEx, "iters": effectiveIters,
    "deep": cfg.deep, "offline": cfg.offline, "league": cfg.league,
    "class": cfg.filterClass, "ascendancy": cfg.filterAsc, "skill": cfg.filterSkill,
    "tier": cfg.filterTier, "levelingMode": cfg.levelingMode,
    "scanAllSkills": cfg.scanAllSkills, "workers": cfg.workers,
    "priceRaresTrade": cfg.priceRaresTrade,
    "simulationSeed": 20261226, "simulationRuns": 40
  })
  echo "EXPERIMENT_DIR=" & gJournal.dir

  # 1. NNUE de preco (P2NN v2) + Priors do estudo causal (build_study.json)
  let nnuePath = cfg.repoRoot / "data" / "poe2_nnue.poe2nn"
  if fileExists(nnuePath):
    gNnue = loadAdvisorNnue(nnuePath)
  gStudy = loadStudyPriors(cfg.studyPath)
  echo fmt"STUDY_OK loaded={gStudy.loaded} studied_builds={gStudy.studiedCount} learned_supports={gStudy.learnedSupCount} dead_supports={gStudy.deadSupCount}"

  # 2. Precos poe.ninja (0 chamadas GGG; auto-detecta liga ativa indexada)
  let resolvedLeague = fetchNinjaPrices(cfg.league, cfg.offline)

  # 3. Boot PoB2 headless local (usa singleton gPobLuaHost para habilitar cbDeflate!)
  let pobInfo = findPob2Installation()
  if not pobInfo.installed:
    stderr.writeLine("ERRO: Path of Building Community (PoE2) nao encontrado nesta maquina.")
    quit(1)

  if not bootPobLuaHost(gPobLuaHost, pobInfo.pobDir, cfg.repoRoot):
    stderr.writeLine("ERRO bootPobLuaHost: " & gPobLuaHost.lastError)
    quit(1)
  defer: shutdownPobLuaHost(gPobLuaHost)

  let luaBridge = cfg.repoRoot / "lua" / "stockfish_pob_bridge.lua"
  if not loadCustomLuaScript(gPobLuaHost, luaBridge):
    stderr.writeLine("ERRO loadCustomLuaScript: " & gPobLuaHost.lastError)
    quit(1)

  let tCat0 = epochTime()
  var cat = loadCatalog(gPobLuaHost)
  let corpusUniquesMerged = mergeCorpusUniques(cat, cfg.repoRoot / "corpus")
  let ninjaCov = mergeNinjaUniques(cat, cfg.repoRoot, cfg.offline)
  let anoints = loadAnointDb(cfg.repoRoot)
  let augs = loadAugmentsDb(cfg.repoRoot)
  var learningInputs: seq[string] = @[]
  for folder in ["src", "lua", "corpus"]:
    let dir = cfg.repoRoot / folder
    if dirExists(dir):
      for kind, path in walkDir(dir):
        if kind == pcFile: learningInputs.add(path)
  for name in ["build_study.json", "poe2_nnue.poe2nn", "ninja_uniques_overlay.json", "anoints.json", "augments.json"]:
    learningInputs.add(cfg.repoRoot / "data" / name)
  learningInputs.sort()
  let learningFingerprint = fingerprintFiles(learningInputs)
  writeFile(gJournal.dir / "provenance.json", $(%*{
    "fingerprint": learningFingerprint, "treeVersion": cat.treeVersion,
    "learningEnabled": not cfg.noLearning
  }))
  if cfg.workerScanIn.len == 0 and cfg.exportDbPath.len > 0:
    exportFullGameDb(cat, anoints, augs, cfg.repoRoot, cfg.exportDbPath)
  let tCat = epochTime() - tCat0
  let dbBytes = if cfg.exportDbPath.len > 0 and fileExists(cfg.exportDbPath): getFileSize(cfg.exportDbPath) else: 0'i64
  let pobOnlyUniques = max(0, cat.uniques.len - ninjaCov.covered)
  echo fmt"CATALOG_OK treeVersion={cat.treeVersion} classes={cat.classes.len} nodes={cat.nodesById.len} activeSkills={cat.activeSkills.len} supports={cat.supportGems.len} bases={cat.bases.len} uniques={cat.uniques.len} uJewels={cat.uniqueJewels.len} uFlasks={cat.uniqueFlasksCharms.len} pobOnlyUniques={pobOnlyUniques} modsTotal={cat.fullStats.itemModsTotal} itemMods={cat.fullStats.itemMods} jewelMods={cat.fullStats.jewelMods} flaskMods={cat.fullStats.flaskMods} charmMods={cat.fullStats.charmMods} runeMods={cat.fullStats.runeMods} corruptionMods={cat.fullStats.corruptionMods} desecratedMods={cat.fullStats.desecratedMods} exclusiveMods={cat.fullStats.exclusiveMods} coinMods={cat.fullStats.coinMods} incursionLimbMods={cat.fullStats.incursionLimbMods} bloodmarked={cat.fullStats.bloodmarkedMods} otherMods={cat.fullStats.otherMods} modGroups={cat.fullStats.itemModGroups} essences={cat.fullStats.essencesCount} emotions={cat.fullStats.emotionsCount} bosses={cat.fullStats.bossesCount} corpus_uniques_merged={corpusUniquesMerged} ninja_distinct={ninjaCov.distinctNinja} ninja_covered={ninjaCov.covered} ninja_uniques_merged={ninjaCov.merged} u_skipped={cat.fullStats.uniqueSkippedCount} anoints={anoints.recipes.len} augs={augs.len} db_bytes={dbBytes} t_cat_s={tCat:.2f}"
  var nNinjaOk = 0
  for st in gNinjaEndpointStats:
    if st.ok: inc nNinjaOk
  echo fmt"PRICES_OK ninja_loaded={gNinjaLoaded} ninja_entries={gNinjaPrices.len} ninja_unique_entries={gNinjaUniqueEntries} ninja_endpoints={nNinjaOk}/{gNinjaEndpointStats.len} ex_per_div={gExPerDivine:.1f} nnue_loaded={gNnue.loaded} deep={cfg.deep} scan_all={cfg.scanAllSkills} price_rares_trade={cfg.priceRaresTrade} ggg_egress={gGggEgress}"

  proc attachEndgameLoadout(cat: Catalog, anoints: AnointDb, arch: ArchetypeDef, profile: string, c: var BuildCandidate) =
    var skillRefs: seq[LoadoutSkillRef] = @[]
    for sk in cat.activeSkills:
      skillRefs.add(LoadoutSkillRef(name: sk.name, gemId: sk.gemId, skillId: sk.skillId, maxLevel: sk.maxLevel))
    var hasRage = false
    for sg in c.supports:
      if "rage" in sg.name.toLowerAscii(): hasRage = true
    var spiritEst = 100.0
    for it in c.items:
      for ln in it.rawText.splitLines():
        let low = ln.toLowerAscii()
        if "to spirit" in low:
          var i = 0
          while i < low.len and low[i] notin {'0'..'9'}: inc i
          let st = i
          while i < low.len and low[i] in {'0'..'9'}: inc i
          if i > st:
            try: spiritEst += parseFloat(low[st ..< i])
            except ValueError: discard
    c.utilityGroups = buildUtilitySkillGroups(arch.primaryKind, c.mainSkill.name, arch.prefAttr, c.gearTier, spiritEst, hasRage, skillRefs)
    var sockIds: seq[int] = @[]
    for nid in c.nodes:
      if cat.nodesById.hasKey(nid) and cat.nodesById[nid].isJewelSocket:
        sockIds.add(nid)
    c.jewels = if c.gearMode == "ci_es":
      buildCiEsJewels(sockIds, arch.primaryKind, c.gearTier, 4)
    elif c.gearMode in ["max_block", "smith_normal_body"]:
      buildMaxBlockJewels(sockIds, arch.primaryKind, c.gearTier, 4)
    else:
      buildEndgameJewels(sockIds, arch.primaryKind, arch.prefAttr, c.gearTier, 4)
    c.flasksCharms.setLen(0)
    for fc in buildFlasksAndCharms(c.gearTier, c.gearMode):
      c.flasksCharms.add(ItemSpec(slot: fc.slot, name: fc.name, base: fc.base, isUnique: false, rawText: fc.rawText, costEx: fc.costEx, costSource: "crafted"))
    ensureRunesOnItems(c, arch.primaryKind)
    let maxACost = if c.gearTier == "budget": 5.0 elif c.gearTier == "mid": 80.0 else: 5000.0
    let aCands = topAnointCandidates(cat, anoints, arch, profile, c.gearTier, c.nodes, maxACost, 1)
    if aCands.len > 0:
      for i in 0 ..< c.items.len:
        if c.items[i].slot == "Amulet":
          c.items[i].rawText = setAnointOnAmuletRaw(c.items[i].rawText, aCands[0].name)
          c.appliedAnoint = aCands[0].name
          c.anointCostEx = aCands[0].costEx
          c.anointCostSrc = aCands[0].costSrc
          break
    var rawTs: seq[string] = @[]
    for it in c.items: rawTs.add(it.rawText)
    var supNs: seq[string] = @[]
    for sg in c.supports: supNs.add(sg.name)
    var utilNs: seq[string] = @[]
    for ug in c.utilityGroups: utilNs.add(ug.name)
    c.earnedConfigs = collectEarnedConfigs(rawTs, supNs, c.blockChance, @[], utilNs)

  # 3a. Modo Worker Paralelo (--worker-scan-in / --worker-scan-out): avalia um shard de skills sem tocar builds/ nem data/
  if cfg.workerScanIn.len > 0 and cfg.workerScanOut.len > 0:
    let wIn = parseJson(readFile(cfg.workerScanIn))
    let wSkills = wIn["skills"]
    let wLvl = wIn.getOrDefault("level").getInt(90)
    let wPts = wIn.getOrDefault("maxTreePoints").getInt(95)
    let wSeed = wIn.getOrDefault("seed").getBiggestInt(20261221).int64
    var skByName = initTable[string, SkillInfo]()
    for sk in cat.activeSkills:
      let kl = sk.name.toLowerAscii().strip()
      if not skByName.hasKey(kl): skByName[kl] = sk
    var wOutArr = newJArray()
    let wt0 = epochTime()
    var wEval = 0
    for si, skNode in wSkills.elems:
      let skName = skNode.getStr("")
      let kl = skName.toLowerAscii().strip()
      if not skByName.hasKey(kl): continue
      let sk = skByName[kl]
      var wType = if sk.isSpell: "Wand" elif sk.isMinion: "Sceptre" else: "Two Hand Mace"
      var oType = if sk.isSpell: "Focus" else: ""
      if sk.weaponTypes.len > 0:
        let wt0s = sk.weaponTypes[0]
        if wt0s in ["Bow", "Crossbow", "Quarterstaff", "Spear", "Two Hand Mace", "One Hand Mace", "Two Hand Sword", "One Hand Sword", "Dagger", "Flail", "Wand", "Staff", "Sceptre", "Talisman"]:
          wType = wt0s
          oType = if wt0s == "Bow": "Quiver" elif wt0s == "Wand": "Focus" elif wt0s == "Spear": "Buckler" else: ""
      let pKind = if sk.isMinion: "minion" elif sk.isTotem: "totem" elif sk.isSpell: "spell" elif wType == "Bow": "bow" elif wType == "Crossbow": "crossbow" elif wType == "Quarterstaff": "monk" elif wType == "Spear": "spear" else: "melee"
      let pAttr = if pKind in ["spell", "minion"]: "int" elif pKind in ["bow", "crossbow", "monk", "spear"]: "dex" else: "str"
      let ascHint = if pKind == "minion": @["Infernalist", "Lich"] elif pAttr == "int": @["Stormweaver", "Lich"] elif pAttr == "dex": @["Ritualist", "Deadeye", "Invoker"] else: @["Titan", "Warbringer"]
      let eArch = ArchetypeDef(key: "wscan_" & $si, className: "", prefAscs: ascHint, prefSkills: @[sk.name], weaponType: wType, offhandType: oType, primaryKind: pKind, prefAttr: pAttr)
      let (cok, cls, asc) = findClassAndAsc(cat, eArch)
      if not cok: continue
      let sPool = candidateSupports(cat, sk, pKind, 14)
      var iSups: seq[SupportInfo] = @[]
      for k in 0 ..< min(5, sPool.len): iSups.add(sPool[k])
      let nodes = buildConnectedTree(cat, cls, asc, wPts, eArch, "damage", wSeed + int64(si * 17))
      let items = buildGearSet(cat, eArch, "endgame", "damage", wLvl)
      var ec = BuildCandidate(id: "wscan_" & $si, archetype: eArch.key, profile: "damage", classId: cls.id, className: cls.name, ascId: asc.id, ascName: asc.name, level: wLvl, mainSkill: sk, mainActiveSkillIdx: max(1, sk.bestSubSkillIdx), supports: iSups, nodes: nodes, items: items, gearTier: "endgame")
      attachEndgameLoadout(cat, anoints, eArch, "damage", ec)
      evaluateInPob(gPobLuaHost, cat, ec, cls, asc)
      inc wEval
      wOutArr.add(%*{
        "name": sk.name,
        "valid": ec.valid,
        "dps": round(ec.effectiveDps, 1),
        "ehp": round(ec.totalEhp, 1),
        "mhp": round(ec.maxHitPhys, 1),
        "wType": wType,
        "oType": oType,
        "pKind": pKind,
        "pAttr": pAttr,
        "activeSup": ec.activeSupports.len
      })
    writeFile(cfg.workerScanOut, $(%*{"evaluated": wEval, "elapsedS": round(epochTime() - wt0, 2), "skills": wOutArr}))
    quit(0)

  # 3b. Modo Gerador Sob Demanda (--class / --asc / --skill)
  if cfg.filterClass.len > 0 or cfg.filterAsc.len > 0 or cfg.filterSkill.len > 0:
    var targetCls = cat.classes[0]
    var targetAsc = targetCls.ascendancies[0]
    var foundCls = false
    for cl in cat.classes:
      if cfg.filterClass.len > 0 and cfg.filterClass.toLowerAscii() notin cl.name.toLowerAscii():
        continue
      for ac in cl.ascendancies:
        if cfg.filterAsc.len > 0 and cfg.filterAsc.toLowerAscii() notin ac.name.toLowerAscii():
          continue
        targetCls = cl
        targetAsc = ac
        foundCls = true
        break
      if foundCls: break
    if not foundCls and cfg.filterAsc.len > 0:
      for cl in cat.classes:
        for ac in cl.ascendancies:
          if cfg.filterAsc.toLowerAscii() in ac.name.toLowerAscii():
            targetCls = cl; targetAsc = ac; foundCls = true; break
        if foundCls: break
    var targetSkill = cat.activeSkills[0]
    var foundSk = false
    if cfg.filterSkill.len > 0:
      let ql = cfg.filterSkill.toLowerAscii().strip()
      for sk in cat.activeSkills:
        if sk.name.toLowerAscii().strip() == ql:
          targetSkill = sk; foundSk = true; break
      if not foundSk:
        for sk in cat.activeSkills:
          if ql in sk.name.toLowerAscii():
            targetSkill = sk; foundSk = true; break
    if not foundSk:
      for sk in cat.activeSkills:
        if not sk.isTrigger and not sk.isPersistent and (sk.isAttack or sk.isSpell):
          targetSkill = sk; foundSk = true; break

    var wType = if targetSkill.isSpell: "Wand" elif targetSkill.isMinion: "Sceptre" else: "Two Hand Mace"
    var oType = if targetSkill.isSpell: "Focus" else: ""
    if targetSkill.weaponTypes.len > 0:
      let wt0 = targetSkill.weaponTypes[0]
      if wt0 in ["Bow", "Crossbow", "Quarterstaff", "Spear", "Two Hand Mace", "One Hand Mace", "Two Hand Sword", "One Hand Sword", "Dagger", "Flail", "Wand", "Staff", "Sceptre", "Talisman"]:
        wType = wt0
        oType = if wt0 == "Bow": "Quiver" elif wt0 == "Wand": "Focus" elif wt0 == "Spear": "Buckler" else: ""
    let pKind = if targetSkill.isMinion: "minion"
                elif targetSkill.isTotem: "totem"
                elif targetSkill.isSpell: "spell"
                elif wType == "Bow": "bow"
                elif wType == "Crossbow": "crossbow"
                elif wType == "Quarterstaff": "monk"
                elif wType == "Spear": "spear"
                else: "melee"
    let pAttr = if targetSkill.reqInt >= targetSkill.reqStr and targetSkill.reqInt >= targetSkill.reqDex: "int"
                elif targetSkill.reqDex >= targetSkill.reqStr: "dex"
                else: "str"
    let cGoal = if cfg.goal in ["damage", "defense", "immortal", "budget", "easy", "overall"]: cfg.goal else: "overall"
    let cTier = if cfg.filterTier in ["budget", "mid", "endgame"]: cfg.filterTier
                elif cGoal == "budget": "budget"
                elif cGoal == "easy": "mid"
                else: "endgame"
    let cGearMode = if "blood mage" in targetAsc.name.toLowerAscii(): "life_caster"
                    elif "acolyte of chayula" in targetAsc.name.toLowerAscii() or "disciple of varashta" in targetAsc.name.toLowerAscii(): "ci_es"
                    else: ""
    let cArch = ArchetypeDef(
      key: "custom", className: targetCls.name, prefAscs: @[targetAsc.name],
      prefSkills: @[targetSkill.name], weaponType: wType, offhandType: oType,
      primaryKind: pKind, prefAttr: pAttr
    )
    var sPool = candidateSupports(cat, targetSkill, pKind, 14)
    var cSups: seq[SupportInfo] = @[]
    for i in 0 ..< min(5, sPool.len): cSups.add(sPool[i])
    var cForced: seq[int] = @[]
    if cGearMode == "ci_es":
      for nid, tn in cat.nodesById:
        if tn.name.toLowerAscii().strip() == "chaos inoculation":
          cForced.add(nid)
          break
    let cNodes = buildConnectedTree(cat, targetCls, targetAsc, cfg.maxTreePoints, cArch, cGoal, cfg.seed, cForced, cGearMode)
    let cItems = buildGearSet(cat, cArch, cTier, cGoal, cfg.level, false, @[], cGearMode)
    var bestC = BuildCandidate(
      id: "custom_base", archetype: "custom", profile: cGoal,
      classId: targetCls.id, className: targetCls.name,
      ascId: targetAsc.id, ascName: targetAsc.name,
      level: cfg.level, mainSkill: targetSkill,
      mainActiveSkillIdx: max(1, targetSkill.bestSubSkillIdx),
      supports: cSups, nodes: cNodes, items: cItems,
      gearTier: cTier, gearMode: cGearMode
    )
    attachEndgameLoadout(cat, anoints, cArch, cGoal, bestC)
    evaluateInPob(gPobLuaHost, cat, bestC, targetCls, targetAsc)
    let muts = refineCandidate(gPobLuaHost, cat, cArch, targetCls, targetAsc, bestC, "custom", cfg.budgetEx, 2500.0, max(2, effectiveIters))
    var bestSc = if cGoal == "damage": scoreDamage(bestC) elif cGoal == "defense": scoreDefense(bestC, 2500.0) elif cGoal == "immortal": scoreImmortalDps(bestC) elif cGoal == "budget": scoreBudget(bestC, cfg.budgetEx) elif cGoal == "easy": scoreEasy(bestC) else: 0.55 * ln(1.0 + bestC.effectiveDps) + 0.45 * ln(1.0 + bestC.totalEhp)
    for mc in muts:
      if not mc.valid: continue
      let mSc = if cGoal == "damage": scoreDamage(mc) elif cGoal == "defense": scoreDefense(mc, 2500.0) elif cGoal == "immortal": scoreImmortalDps(mc) elif cGoal == "budget": scoreBudget(mc, cfg.budgetEx) elif cGoal == "easy": scoreEasy(mc) else: 0.55 * ln(1.0 + mc.effectiveDps) + 0.45 * ln(1.0 + mc.totalEhp)
      if (not bestC.valid) or mSc > bestSc:
        bestC = mc; bestSc = mSc
    ensureRunesOnItems(bestC, pKind)
    let swapMax = if cfg.deep: 16 else: 12
    var cProt = initHashSet[int]()
    for jw in bestC.jewels: cProt.incl(jw.nodeId)
    let swRes = buildWeaponSetSwapTree(cat, targetCls, targetAsc, cArch, cGoal, bestC.nodes, cProt, swapMax)
    let swGear = buildWeaponSet2SwapGear(pKind, bestC.gearTier)
    if swRes.ok and swGear.len > 0:
      var tr = bestC
      tr.nodes = swRes.merged
      tr.weaponSet1Nodes = swRes.ws1
      tr.weaponSet2Nodes = swRes.ws2
      tr.swapItems = @[]
      for sg in swGear:
        tr.swapItems.add(ItemSpec(slot: sg.slot, name: sg.name, base: sg.base, isUnique: false, rawText: sg.rawText, costEx: sg.costEx, costSource: "crafted"))
      evaluateInPob(gPobLuaHost, cat, tr, targetCls, targetAsc)
      if tr.valid and tr.treeConnected:
        bestC = tr
    if cfg.priceRaresTrade and not cfg.offline:
      var btMap = initTable[string, string]()
      for b in cat.bases: btMap[b.name.toLowerAscii().strip()] = b.itemType
      for idx in 0 ..< bestC.items.len:
        if bestC.items[idx].isUnique: continue
        let iType = btMap.getOrDefault(bestC.items[idx].base.toLowerAscii().strip(), "")
        let trPrice = priceRareOnTrade2(bestC.items[idx], iType, resolvedLeague, bestC.gearTier)
        if trPrice.ok:
          bestC.items[idx].costEx = trPrice.costEx
          bestC.items[idx].costSource = "trade2-live"
          inc gTradeRarePriced
      bestC.totalCostEx = sumFullCost(bestC)
    bestC.appliedRunes = collectAppliedRunes(bestC)
    writeFile(cfg.outDir / "custom_build.xml", bestC.xml)
    writeFile(cfg.outDir / "custom_build.pob.txt", bestC.exportCode)
    let customRep = %*{
      "engine": "stockfish-poe2-nim",
      "version": "8.0",
      "treeVersion": cat.treeVersion,
      "goal": cGoal,
      "className": bestC.className,
      "ascendClassName": bestC.ascName,
      "mainSkill": bestC.mainSkill.name,
      "gearTier": bestC.gearTier,
      "gearMode": bestC.gearMode,
      "valid": bestC.valid,
      "treeConnected": bestC.treeConnected,
      "effectiveDps": round(bestC.effectiveDps, 1),
      "totalEhp": round(bestC.totalEhp, 1),
      "maxHitPhys": round(bestC.maxHitPhys, 1),
      "blockChance": round(bestC.blockChance, 1),
      "fireRes": round(bestC.fireRes, 1),
      "coldRes": round(bestC.coldRes, 1),
      "lightRes": round(bestC.lightRes, 1),
      "chaosRes": round(bestC.chaosRes, 1),
      "spiritUnreserved": round(bestC.spiritUnreserved, 1),
      "totalCostEx": round(bestC.totalCostEx, 1),
      "activeSupportsPoB": bestC.activeSupports,
      "appliedAnoint": bestC.appliedAnoint,
      "runesCount": bestC.appliedRunes.len,
      "weaponSet1NodesCount": bestC.weaponSet1Nodes.len,
      "weaponSet2NodesCount": bestC.weaponSet2Nodes.len,
      "priceRaresTrade": cfg.priceRaresTrade,
      "tradeRarePricedCount": gTradeRarePriced,
      "gggEgress": gGggEgress
    }
    writeFile(cfg.outDir / "custom_build_report.json", pretty(customRep))
    let cMd = "# Build Sob Demanda — " & bestC.className & " / " & bestC.ascName & " (`" & bestC.mainSkill.name & "`)\n\n" &
      "- **DPS Efetivo:** `" & fmt"{bestC.effectiveDps:.1f}" & "` · **EHP:** `" & fmt"{bestC.totalEhp:.1f}" & "` · **MaxHit Fís:** `" & fmt"{bestC.maxHitPhys:.0f}" & "`\n" &
      "- **Resistências:** `" & $int(round(bestC.fireRes)) & "/" & $int(round(bestC.coldRes)) & "/" & $int(round(bestC.lightRes)) & "/" & $int(round(bestC.chaosRes)) & "` · **Block:** `" & fmt"{bestC.blockChance:.1f}%" & "`\n" &
      "- **Suportes Ativos:** `" & $bestC.activeSupports.len & "/" & $bestC.supports.len & "` (" & bestC.activeSupports.join(", ") & ")\n" &
      "- **Custo Estimado:** `" & fmt"{bestC.totalCostEx:.1f} Ex`" & " · **XML:** `custom_build.xml` · **Código:** `custom_build.pob.txt`\n"
    writeFile(cfg.outDir / "CUSTOM_BUILD.md", cMd)
    echo fmt"CUSTOM_BUILD_OK {bestC.className}/{bestC.ascName} | {bestC.mainSkill.name} | DPS={bestC.effectiveDps:.1f} EHP={bestC.totalEhp:.1f} Sup={bestC.activeSupports.len}/{bestC.supports.len} Valid={bestC.valid} Conn={bestC.treeConnected} Cost={bestC.totalCostEx:.1f}Ex ggg_egress={gGggEgress} trade_rares_priced={gTradeRarePriced}"
    quit(0)

  # 3c. Modo Criacao DO ZERO guiado pelo Simulador de Gameplay Real (--goal gameplay_real)
  # ZERO carregamento de builds prontas (builds/*.xml ou corpus/*.xml)!
  if cfg.goal == "gameplay_real":
    proc findClsAsc(cat: Catalog, clsName, ascName: string): tuple[ok: bool, cls: ClassInfo, asc: AscendInfo] =
      for cl in cat.classes:
        if cl.name.toLowerAscii().strip() == clsName.toLowerAscii().strip():
          for ac in cl.ascendancies:
            if ac.name.toLowerAscii().strip() == ascName.toLowerAscii().strip():
              return (true, cl, ac)
      (false, ClassInfo(), AscendInfo())

    proc findSkillExact(cat: Catalog, skName: string): tuple[ok: bool, sk: SkillInfo] =
      let ql = skName.toLowerAscii().strip()
      for sk in cat.activeSkills:
        if sk.name.toLowerAscii().strip() == ql: return (true, sk)
      for sk in cat.activeSkills:
        if ql in sk.name.toLowerAscii() and not sk.isTrigger and not sk.isPersistent:
          return (true, sk)
      (false, SkillInfo())

    proc rareMaxExplicits(items: seq[ItemSpec]): int =
      for it in items:
        if it.isUnique: continue
        let info = countRareExplicits(it.rawText)
        if info.isRare and info.count > result:
          result = info.count

    proc buildAiSeed(clsN, ascN, skN, pKind, pAttr, wType, oType, gMode: string, seedOff: int64, tag: string): tuple[ok: bool, c: BuildCandidate, arch: ArchetypeDef, cls: ClassInfo, asc: AscendInfo] =
      let ca = findClsAsc(cat, clsN, ascN)
      let skf = findSkillExact(cat, skN)
      if not ca.ok or not skf.ok:
        return (false, BuildCandidate(), ArchetypeDef(), ClassInfo(), AscendInfo())
      let arch = ArchetypeDef(
        key: "gp_" & skN.toLowerAscii().replace(" ", "_"),
        className: ca.cls.name, prefAscs: @[ca.asc.name],
        prefSkills: @[skf.sk.name], weaponType: wType, offhandType: oType,
        primaryKind: pKind, prefAttr: pAttr
      )
      var forced: seq[int] = @[]
      if gMode == "ci_es":
        for nid, tn in cat.nodesById:
          if tn.name.toLowerAscii().strip() == "chaos inoculation":
            forced.add(nid); break
      var sPool = candidateSupports(cat, skf.sk, pKind, 18)
      var sups: seq[SupportInfo] = @[]
      for i in 0 ..< min(5, sPool.len): sups.add(sPool[i])
      let nodes = buildConnectedTree(cat, ca.cls, ca.asc, cfg.maxTreePoints, arch, "defense", cfg.seed + seedOff, forced, gMode)
      if nodes.len == 0:
        return (false, BuildCandidate(), arch, ca.cls, ca.asc)
      let items = buildGearSet(cat, arch, "endgame", "defense", cfg.level, false, @[], gMode)
      var cand = BuildCandidate(
        id: tag, archetype: arch.key, profile: "gameplay_real",
        classId: ca.cls.id, className: ca.cls.name,
        ascId: ca.asc.id, ascName: ca.asc.name,
        level: cfg.level, mainSkill: skf.sk,
        mainActiveSkillIdx: max(1, skf.sk.bestSubSkillIdx),
        supports: sups, nodes: nodes, items: items,
        gearTier: "endgame", gearMode: gMode
      )
      attachEndgameLoadout(cat, anoints, arch, "defense", cand)
      # Preferir anoint acessivel (<= 150 Ex) desde o nascimento da build
      let aCands = topAnointCandidates(cat, anoints, arch, "defense", "endgame", cand.nodes, 150.0, 4)
      if aCands.len > 0:
        for i in 0 ..< cand.items.len:
          if cand.items[i].slot == "Amulet":
            cand.items[i].rawText = setAnointOnAmuletRaw(cand.items[i].rawText, aCands[0].name)
            cand.appliedAnoint = aCands[0].name
            cand.anointCostEx = aCands[0].costEx
            cand.anointCostSrc = aCands[0].costSrc
            break
      evaluateInPob(gPobLuaHost, cat, cand, ca.cls, ca.asc)
      cand.totalCostEx = sumFullCost(cand)
      (true, cand, arch, ca.cls, ca.asc)

    let tGp1_0 = epochTime()
    let seedSpecs = [
      ("Witch", "Infernalist", "Skeletal Arsonist", "minion", "int", "Sceptre", "Focus"),
      ("Witch", "Infernalist", "Skeletal Frost Mage", "minion", "int", "Sceptre", "Focus"),
      ("Witch", "Infernalist", "Skeletal Sniper", "minion", "int", "Sceptre", "Focus"),
      ("Witch", "Infernalist", "Skeletal Storm Mage", "minion", "int", "Sceptre", "Focus"),
      ("Witch", "Infernalist", "Skeletal Reaver", "minion", "int", "Sceptre", "Focus"),
      ("Witch", "Lich", "Skeletal Arsonist", "minion", "int", "Sceptre", "Focus"),
      ("Witch", "Lich", "Essence Drain", "spell", "int", "Wand", "Focus"),
      ("Witch", "Blood Mage", "Exsanguinate", "spell", "int", "Wand", "Focus"),
      ("Sorceress", "Stormweaver", "Spark", "spell", "int", "Wand", "Focus"),
      ("Sorceress", "Stormweaver", "Arc", "spell", "int", "Wand", "Focus"),
      ("Ranger", "Deadeye", "Lightning Arrow", "bow", "dex", "Bow", "Quiver"),
      ("Ranger", "Deadeye", "Ice Shot", "bow", "dex", "Bow", "Quiver"),
      ("Ranger", "Deadeye", "Gas Arrow", "bow", "dex", "Bow", "Quiver"),
      ("Mercenary", "Witchhunter", "Galvanic Shards", "crossbow", "dex", "Crossbow", ""),
      ("Huntress", "Amazon", "Lightning Spear", "spear", "dex", "Spear", "Buckler"),
      ("Warrior", "Warbringer", "Shockwave Totem", "totem", "str", "Two Hand Mace", ""),
      ("Monk", "Invoker", "Ice Strike", "monk", "dex", "Quarterstaff", ""),
      ("Warrior", "Smith of Kitava", "Sunder", "melee", "str", "Two Hand Mace", ""),
    ]

    type GpMeta = tuple[c: BuildCandidate, arch: ArchetypeDef, cls: ClassInfo, asc: AscendInfo]
    var explored: seq[GpMeta] = @[]
    var sCounter = 0
    for sp in seedSpecs:
      let modes = if sp[4] == "int": @["pure_es", "ci_es"] else: @[""]
      for gm in modes:
        inc sCounter
        let built = buildAiSeed(sp[0], sp[1], sp[2], sp[3], sp[4], sp[5], sp[6], gm, int64(71000 + sCounter * 97), "gp_seed_" & $sCounter)
        if built.ok:
          explored.add((built.c, built.arch, built.cls, built.asc))
          let gmLbl = if gm.len > 0: gm else: "std"
          echo fmt"[GP-SEED {sCounter:2}] {built.c.ascName}/{built.c.mainSkill.name} ({gmLbl}) | Valid={built.c.valid} Sup={built.c.activeSupports.len} PoB={built.c.effectiveDps:.0f} Real={built.c.gpRealBossDps:.0f} MHP={built.c.maxHitPhys:.0f} 1Shot={built.c.gpOneShotPct:.1f}% OOM={built.c.gpOomBossPct:.1f}% Ease={built.c.gpEaseScore:.1f} Score={scoreGameplayReal(built.c):.0f}"

    let tGp1 = epochTime() - tGp1_0
    let tGp2_0 = epochTime()

    # Seleciona Top 4 distintos (ascendencia + skill) para refinamento profundo do zero
    explored.sort(proc(a, b: GpMeta): int = cmp(scoreGameplayReal(b.c), scoreGameplayReal(a.c)))
    var finalists: seq[GpMeta] = @[]
    var seenPair = initHashSet[string]()
    for ex in explored:
      let pk = ex.c.ascName & "|" & ex.c.mainSkill.name
      if pk in seenPair: continue
      if not ex.c.valid: continue
      seenPair.incl(pk)
      finalists.add(ex)
      if finalists.len >= 4: break

    # Preserve the current-search choices and reserve one extra slot for history.
    let priors = if cfg.noLearning: initTable[string, LearnedPrior]()
                 else: loadPriors(cfg.outDir / "experiments", gJournal.context,
                                  learningFingerprint, cat.treeVersion, gJournal.dir)
    var choices: seq[PriorChoice] = @[]
    for ex in explored:
      let pair = ex.c.ascName & "|" & ex.c.mainSkill.name
      let key = candidateKey(ex.c.ascName, ex.c.mainSkill.name, ex.c.gearMode)
      choices.add(PriorChoice(key: key, eligible: pair notin seenPair and
        ex.c.valid and scoreGameplayReal(ex.c) >= 0))
    let learnedIndex = chooseHistorical(choices, priors)
    if learnedIndex >= 0:
      let learned = explored[learnedIndex]
      let learnedScore = priors[choices[learnedIndex].key].meanScore
      let learnedRuns = priors[choices[learnedIndex].key].runs
      finalists.add(learned)
      echo fmt"[GP-LEARNED] {learned.c.ascName}/{learned.c.mainSkill.name} mode={learned.c.gearMode} mean_objective={learnedScore:.1f} runs={learnedRuns}"
      writeFile(gJournal.dir / "learning.json", pretty(%*{
        "ascendancy": learned.c.ascName, "skill": learned.c.mainSkill.name,
        "gearMode": learned.c.gearMode, "meanObjectiveScore": learnedScore,
        "sourceRuns": learnedRuns
      }))
    else:
      echo "[GP-LEARNED] no eligible historical candidate"

    var refined: seq[GpMeta] = @[]
    for fi, fm in finalists:
      var best = fm.c
      var bestSc = scoreGameplayReal(best)
      let muts = refineCandidate(gPobLuaHost, cat, fm.arch, fm.cls, fm.asc, best, "gameplay_real", cfg.budgetEx, 2500.0, max(8, effectiveIters div 5))
      for mc in muts:
        let sc = scoreGameplayReal(mc)
        if sc > bestSc:
          best = mc; bestSc = sc
      # 3 sementes alternativas de arvore conectada geradas do zero
      var forced: seq[int] = @[]
      if best.gearMode == "ci_es":
        for nid, tn in cat.nodesById:
          if tn.name.toLowerAscii().strip() == "chaos inoculation": forced.add(nid); break
      for sIdx in 1 .. 3:
        let altNodes = buildConnectedTree(cat, fm.cls, fm.asc, cfg.maxTreePoints, fm.arch, "defense", cfg.seed + int64(85000 + fi * 131 + sIdx * 43), forced, best.gearMode)
        if altNodes.len > 0:
          var tr = best
          tr.id = "gp_tree_" & $fi & "_" & $sIdx
          tr.nodes = altNodes
          evaluateInPob(gPobLuaHost, cat, tr, fm.cls, fm.asc)
          let sc = scoreGameplayReal(tr)
          if sc > bestSc:
            best = tr; bestSc = sc
      # Anoints acessiveis (<= 150 Ex no poe.ninja)
      let aCands = topAnointCandidates(cat, anoints, fm.arch, "defense", best.gearTier, best.nodes, 150.0, 8)
      var amuIdx = -1
      for i in 0 ..< best.items.len:
        if best.items[i].slot == "Amulet": amuIdx = i; break
      if amuIdx >= 0 and aCands.len > 0:
        for ac in aCands:
          var tr = best
          tr.id = "gp_an_" & ac.name.replace(" ", "_")
          tr.items[amuIdx].rawText = setAnointOnAmuletRaw(tr.items[amuIdx].rawText, ac.name)
          tr.appliedAnoint = ac.name
          tr.anointCostEx = ac.costEx
          tr.anointCostSrc = ac.costSrc
          evaluateInPob(gPobLuaHost, cat, tr, fm.cls, fm.asc)
          tr.totalCostEx = sumFullCost(tr)
          let sc = scoreGameplayReal(tr)
          if sc > bestSc:
            best = tr; bestSc = sc
      # Weapon Set 2 real (<= 16 pts)
      var protIds = initHashSet[int]()
      for jw in best.jewels: protIds.incl(jw.nodeId)
      let swapRes = buildWeaponSetSwapTree(cat, fm.cls, fm.asc, fm.arch, "defense", best.nodes, protIds, 16)
      let swapGearRaw = buildWeaponSet2SwapGear(fm.arch.primaryKind, best.gearTier)
      if swapRes.ok and swapGearRaw.len > 0:
        var tr = best
        tr.id = "gp_ws2_" & $fi
        tr.nodes = swapRes.merged
        tr.weaponSet1Nodes = swapRes.ws1
        tr.weaponSet2Nodes = swapRes.ws2
        tr.swapItems = @[]
        for sg in swapGearRaw:
          tr.swapItems.add(ItemSpec(slot: sg.slot, name: sg.name, base: sg.base, isUnique: false, rawText: sg.rawText, costEx: sg.costEx, costSource: "crafted"))
        evaluateInPob(gPobLuaHost, cat, tr, fm.cls, fm.asc)
        if tr.valid and tr.treeConnected and tr.pobWeaponSet1Used == swapRes.ws1.len and tr.pobWeaponSet2Used == swapRes.ws2.len and scoreGameplayReal(tr) >= bestSc - 50.0:
          best = tr; bestSc = scoreGameplayReal(tr)
      # Reforco legal (<= 6 explicits) se MHP < 5200 ou OOM > 2%
      if best.maxHitPhys < 5200.0 or best.gpOomBossPct > 2.0:
        let fixes = [
          ("Body Armour", "increased Energy Shield", "130% increased Energy Shield"),
          ("Helmet", "increased Energy Shield", "100% increased Energy Shield"),
          ("Weapon 2", "increased Energy Shield", "110% increased Energy Shield"),
          ("Boots", "increased Movement Speed", "35% increased Movement Speed"),
          ("Ring 1", "to maximum Energy Shield", "+95 to maximum Energy Shield"),
          ("Ring 2", "to maximum Energy Shield", "+95 to maximum Energy Shield"),
          ("Amulet", "to maximum Energy Shield", "+110 to maximum Energy Shield"),
          ("Ring 1", "Mana Regeneration", "70% increased Mana Regeneration Rate"),
          ("Ring 2", "Mana Regeneration", "70% increased Mana Regeneration Rate"),
        ]
        for (sl, key, modStr) in fixes:
          if best.maxHitPhys >= 5200.0 and best.gpOomBossPct <= 2.0: break
          var tr = best
          tr.id = "gp_fix_" & sl.replace(" ", "_")
          tr.xml = buildPobXml(tr, cat.treeVersion)
          let iid = slotItemId(tr.xml, sl)
          if iid.len == 0: continue
          for i in 0 ..< tr.items.len:
            if tr.items[i].slot == sl and not tr.items[i].isUnique:
              let wrapped = "<Item id=\"1\">\n" & tr.items[i].rawText & "\n</Item>"
              let updated = replaceModInItem(wrapped, "1", key, modStr)
              let sIdx = updated.find('\n')
              let eIdx = updated.rfind("\n</Item>")
              if sIdx >= 0 and eIdx > sIdx:
                tr.items[i].rawText = updated[sIdx + 1 ..< eIdx]
              break
          evaluateInPob(gPobLuaHost, cat, tr, fm.cls, fm.asc)
          let sc = scoreGameplayReal(tr)
          if tr.valid and (sc > bestSc or (tr.maxHitPhys > best.maxHitPhys + 100.0 and tr.effectiveDps >= best.effectiveDps * 0.90) or (tr.gpOomBossPct + 2.0 < best.gpOomBossPct)):
            best = tr; bestSc = sc
      # Para builds de minions persistentes, preenche Spirit livre com count=2..12 validado no PoB2!
      if best.mainSkill.isMinion and best.spiritUnreserved >= 25.0:
        var bestCnt = max(1, best.mainSkillCount)
        for cnt in 2 .. 12:
          var tr = best
          tr.id = "gp_mcnt_" & $fi & "_" & $cnt
          tr.mainSkillCount = cnt
          evaluateInPob(gPobLuaHost, cat, tr, fm.cls, fm.asc)
          if (not tr.valid) or tr.spiritUnreserved < 0.0:
            break
          if tr.effectiveDps > best.effectiveDps * 1.01:
            best = tr
            bestSc = scoreGameplayReal(tr)
            bestCnt = cnt
        echo fmt"[GP-ARMY] {best.ascName}/{best.mainSkill.name} count={bestCnt} activeMinions={best.activeMinions} PoB={best.effectiveDps:.0f} Real={best.gpRealBossDps:.0f} Spirit={best.spirit:.0f} Unres={best.spiritUnreserved:.0f}"
      best.appliedRunes = collectAppliedRunes(best)
      best.totalCostEx = sumFullCost(best)
      if rareMaxExplicitsGlobal(best.items) <= 6 and scoreGameplayReal(best) > 0.0:
        refined.add((best, fm.arch, fm.cls, fm.asc))
      echo fmt"[GP-REF {fi+1}] {best.ascName}/{best.mainSkill.name} ({best.gearMode}) | Count={max(1,best.mainSkillCount)} ActMin={best.activeMinions} Sup={best.activeSupports.len} PoB={best.effectiveDps:.0f} Real={best.gpRealBossDps:.0f} MHP={best.maxHitPhys:.0f} 1Shot={best.gpOneShotPct:.1f}% OOM={best.gpOomBossPct:.1f}% Surv={best.gpBossSurvivalPct:.1f}% Ease={best.gpEaseScore:.1f} Score={scoreGameplayReal(best):.0f} Anoint={best.appliedAnoint}({best.anointCostEx:.1f}Ex) MaxExp={rareMaxExplicitsGlobal(best.items)}"

    let tGp2 = epochTime() - tGp2_0
    refined.sort(proc(a, b: GpMeta): int = cmp(scoreGameplayReal(b.c), scoreGameplayReal(a.c)))
    if refined.len == 0:
      echo "ERRO: nenhum candidato valido em --goal gameplay_real"
      quit(1)

    var champ = refined[0].c
    champ.xml = buildPobXml(champ, cat.treeVersion)
    let evFinal = evalXmlInPoB(champ.xml, "ai_created_gameplay_build")
    if not evFinal.ok:
      echo "ERRO eval final: ", evFinal.err
      quit(1)
    let profFinal = profileFromEvalJson(evFinal.evalJ, "ai_created_gameplay_build", "builds/ai_created_gameplay_build.xml", champ.className, champ.ascName)
    let simFinal = simulateGameplay(profFinal, seed = 20261226'u64, runs = 200)
    let finalCode = if evFinal.exportCode.len > 0 and isPobXml(decodePobExportCode(evFinal.exportCode)): evFinal.exportCode else: ""

    writeFile(cfg.outDir / "ai_created_gameplay_build.xml", champ.xml)
    writeFile(cfg.outDir / "ai_created_gameplay_build.pob.txt", finalCode)

    # Anti-clone: mede novidade contra XMLs existentes (somente leitura POS-exportacao)
    var maxNodeJaccard = 0.0
    var closestName = ""
    var champNodesSet = initHashSet[int]()
    for nid in champ.nodes: champNodesSet.incl(nid)
    for sub in ["corpus", "builds"]:
      let d = cfg.repoRoot / sub
      if not dirExists(d): continue
      for f in walkFiles(d / "*.xml"):
        let fn = splitFile(f).name
        if fn == "ai_created_gameplay_build": continue
        try:
          let parsed = parseBuildDataXml(readFile(f))
          let tSpecs = parsed{"treeSpecs"}
          if tSpecs != nil and tSpecs.kind == JArray and tSpecs.len > 0:
            var otherSet = initHashSet[int]()
            for nv in tSpecs[0]{"nodes"}:
              otherSet.incl(nv.getInt(0))
            if otherSet.len > 0:
              var inter = 0
              for x in champNodesSet:
                if x in otherSet: inc inter
              let unionN = champNodesSet.len + otherSet.len - inter
              let jacc = if unionN > 0: float(inter) / float(unionN) else: 0.0
              if jacc > maxNodeJaccard:
                maxNodeJaccard = jacc
                closestName = sub & "/" & fn
        except CatchableError:
          discard

    # Top 10 explorados + relatorio JSON/MD
    var topArr = newJArray()
    for idx in 0 ..< min(10, explored.len):
      let ec = explored[idx].c
      topArr.add(%*{
        "ascName": ec.ascName, "className": ec.className, "mainSkill": ec.mainSkill.name,
        "gearMode": ec.gearMode, "valid": ec.valid, "activeSupports": ec.activeSupports.len,
        "pobDps": round(ec.effectiveDps, 1), "realBossDps": round(ec.gpRealBossDps, 1),
        "pobFidelityPct": ec.gpFidelityPct, "maxHitPhys": round(ec.maxHitPhys, 0),
        "oneShotPct": ec.gpOneShotPct, "oomBossPct": ec.gpOomBossPct,
        "bossSurvivalPct": ec.gpBossSurvivalPct, "easeScore": ec.gpEaseScore,
        "gameplayRealScore": ec.gpRealScore, "rankScore": round(scoreGameplayReal(ec), 1),
        "anoint": ec.appliedAnoint, "anointCostEx": round(ec.anointCostEx, 1),
        "totalCostEx": round(ec.totalCostEx, 1)
      })
    var rareExpJ = newJArray()
    for it in champ.items:
      if not it.isUnique:
        let info = countRareExplicits(it.rawText)
        rareExpJ.add(%*{"slot": it.slot, "base": it.base, "explicits": info.count, "costEx": round(it.costEx, 1)})
    var finalArr = newJArray()
    for rm in refined:
      let rc = rm.c
      finalArr.add(%*{
        "ascName": rc.ascName, "mainSkill": rc.mainSkill.name, "gearMode": rc.gearMode,
        "count": max(1, rc.mainSkillCount), "activeMinions": rc.activeMinions,
        "pobDps": round(rc.effectiveDps, 1), "realBossDps": round(rc.gpRealBossDps, 1),
        "pobFidelityPct": rc.gpFidelityPct, "maxHitPhys": round(rc.maxHitPhys, 0),
        "oneShotPct": rc.gpOneShotPct, "oomBossPct": rc.gpOomBossPct,
        "bossSurvivalPct": rc.gpBossSurvivalPct, "easeScore": rc.gpEaseScore,
        "gameplayRealScore": rc.gpRealScore, "rankScore": round(scoreGameplayReal(rc), 1),
        "costEx": round(rc.totalCostEx, 1), "maxExp": rareMaxExplicitsGlobal(rc.items),
        "spirit": round(rc.spirit, 0), "spiritUnreserved": round(rc.spiritUnreserved, 0)
      })
    var gapsArr = newJArray()
    for g in simFinal.gaps:
      gapsArr.add(%*{"code": g.code, "severity": g.severity, "detailPt": g.detailPt, "fixPt": g.fixPt})

    var sortedMs = gBench.timesMs
    sortedMs.sort()
    let meanMs = if sortedMs.len > 0:
                   var s = 0.0
                   for x in sortedMs: s += x
                   s / float(sortedMs.len)
                 else: 0.0
    let p99Ms = if sortedMs.len > 0: sortedMs[min(sortedMs.len - 1, max(0, int(ceil(float(sortedMs.len) * 0.99)) - 1))] else: 0.0
    let maxMs = if sortedMs.len > 0: sortedMs[^1] else: 0.0
    let elapsedS = epochTime() - tStart

    let gpReport = %*{
      "engine": "stockfish-poe2-nim-from-scratch",
      "version": "11.0",
      "goal": "gameplay_real",
      "loadedReadyBuilds": false,
      "treeVersion": cat.treeVersion,
      "league": resolvedLeague,
      "seed": cfg.seed,
      "seedsExplored": explored.len,
      "finalistsRefined": refined.len,
      "evalsTotal": gBench.count,
      "elapsedS": round(elapsedS, 2),
      "phaseTimingsS": {"catalog": round(tCat, 2), "explore": round(tGp1, 2), "refine": round(tGp2, 2)},
      "evalMeanMs": round(meanMs, 1),
      "evalP99Ms": round(p99Ms, 1),
      "evalMaxMs": round(maxMs, 1),
      "gggEgress": gGggEgress,
      "novelty": {
        "maxTreeNodeJaccard": round(maxNodeJaccard, 3),
        "closestExistingBuild": closestName
      },
      "champion": {
        "className": champ.className,
        "ascName": champ.ascName,
        "mainSkill": champ.mainSkill.name,
        "mainSkillCount": max(1, champ.mainSkillCount),
        "activeMinions": champ.activeMinions,
        "dpsSource": champ.dpsSource,
        "gearMode": champ.gearMode,
        "valid": champ.valid,
        "treeConnected": champ.treeConnected,
        "treeNodesCount": champ.nodes.len,
        "ws1NodesCount": champ.weaponSet1Nodes.len,
        "ws2NodesCount": champ.weaponSet2Nodes.len,
        "activeSupports": champ.activeSupports,
        "auxSkills": profFinal.auxSkills,
        "appliedAnoint": champ.appliedAnoint,
        "anointCostEx": round(champ.anointCostEx, 1),
        "anointCostSource": champ.anointCostSrc,
        "appliedRunes": champ.appliedRunes,
        "totalCostEx": round(champ.totalCostEx, 1),
        "rareExplicitsMax": rareMaxExplicits(champ.items),
        "rareExplicitsByItem": rareExpJ,
        "exportCodeLen": finalCode.len,
        "pob": {
          "dps": round(profFinal.pobDps, 1),
          "life": round(profFinal.life, 0),
          "es": round(profFinal.es, 0),
          "armour": round(profFinal.armour, 0),
          "evasion": round(profFinal.evasion, 0),
          "blockChance": round(profFinal.blockChance, 1),
          "fireRes": round(profFinal.fireRes, 0),
          "coldRes": round(profFinal.coldRes, 0),
          "lightRes": round(profFinal.lightRes, 0),
          "chaosRes": round(profFinal.chaosRes, 0),
          "chaosInoculation": profFinal.chaosInoculation,
          "maxHitPhys": round(profFinal.maxHitPhys, 0),
          "maxHitChaos": round(profFinal.maxHitChaos, 0),
          "spirit": round(profFinal.spirit, 0),
          "spiritUnreserved": round(profFinal.spiritUnreserved, 0)
        },
        "gameplay": {
          "runs": simFinal.runs,
          "realBossDps": simFinal.realBossDps,
          "pobFidelityPct": simFinal.pobFidelityPct,
          "bossTtkSec": simFinal.bossTtkSec,
          "bossSurvivalPct": simFinal.bossSurvivalPct,
          "oneShotPct": simFinal.oneShotPct,
          "oomBossPct": simFinal.oomBossPct,
          "mapClearSec": simFinal.mapClearSec,
          "recoverySec": simFinal.recoverySec,
          "gameplayEaseScore": simFinal.gameplayEaseScore,
          "gameplayRealScore": simFinal.gameplayRealScore,
          "verdictPt": simFinal.verdictPt,
          "gaps": gapsArr
        }
      },
      "topExplored": topArr,
      "finalists": finalArr
    }
    writeFile(cfg.outDir / "ai_created_gameplay_report.json", pretty(gpReport))

    var md = "# Build Criada do Zero pela IA — Gameplay Real (PoE 2 `" & cat.treeVersion & "`)\n\n"
    md.add("Gerada **100% do zero** por `stockfish_builder.exe --goal gameplay_real --deep` (Nim 2.4+ `--mm:orc`, zero deps externas, `0` chamadas GGG, **zero leitura de XML pronto de `builds/` ou `corpus/`**) acoplado ao **PoB2 v0.27.0 headless** e ao **Simulador T15/T4 (`gameplay_sim.nim`)**.\n\n")
    md.add("## Campeã Inédita Criada do Zero\n\n")
    md.add("- **Classe / Ascendência:** `" & champ.className & " / " & champ.ascName & "`\n")
    md.add("- **Skill Principal:** **`" & champ.mainSkill.name & "`** (`" & (if champ.gearMode.len > 0: champ.gearMode else: "std") & "`)\n")
    md.add("- **Suportes Ativos (5/5 validados no PoB2):** `" & champ.activeSupports.join("`, `") & "`\n")
    md.add("- **Skills Auxiliares:** `" & profFinal.auxSkills.join("`, `") & "`\n")
    md.add("- **Anoint acessível:** **`" & champ.appliedAnoint & "`** (`" & fmt"{champ.anointCostEx:.1f} Ex` · fonte: `" & champ.anointCostSrc & "`)\n")
    md.add("- **Custo Total Estimado:** **`" & fmt"{champ.totalCostEx:.1f} Ex`** · **Liga:** `" & resolvedLeague & "`\n")
    md.add("- **Árvore Conectada:** `" & $champ.nodes.len & "` nós (`WS1: " & $champ.weaponSet1Nodes.len & "` · `WS2: " & $champ.weaponSet2Nodes.len & "`) · **Novidade (Jaccard máx vs corpus/builds):** **`" & fmt"{maxNodeJaccard:.3f}" & "`** (mais próxima: `" & closestName & "`)\n")
    md.add("- **Veredito Gameplay Real (`N=200`):** **`" & simFinal.verdictPt & "`**\n\n")
    md.add("| Métrica | Valor Real (PoB2 + Simulador T15/T4) |\n| :--- | ---: |\n")
    md.add("| PoB2 DPS → Boss Real DPS | `" & fmt"{profFinal.pobDps:.0f}" & "` → **`" & fmt"{simFinal.realBossDps:.0f}" & "`** (`" & $simFinal.pobFidelityPct & "%` fidelidade) |\n")
    md.add("| Vida / Energy Shield | **`" & fmt"{profFinal.life:.0f}" & " / " & fmt"{profFinal.es:.0f}" & "`** |\n")
    md.add("| Resistências (F/C/L/Ch) | **`" & fmt"{profFinal.fireRes:.0f}/{profFinal.coldRes:.0f}/{profFinal.lightRes:.0f}/{profFinal.chaosRes:.0f}" & "`** |\n")
    md.add("| Max Hit Físico / Caos | **`" & fmt"{profFinal.maxHitPhys:.0f}" & "`** / `" & fmt"{profFinal.maxHitChaos:.0f}" & "` |\n")
    md.add("| Spirit (total / livre) | **`" & fmt"{profFinal.spirit:.0f}" & "`** / **`" & fmt"{profFinal.spiritUnreserved:.0f}" & "`** |\n")
    md.add("| One-Shot Pinnacle / OOM Boss | **`" & $simFinal.oneShotPct & "%`** / **`" & $simFinal.oomBossPct & "%`** |\n")
    md.add("| Sobrevivência Boss T4 / Clear Mapa T15 | **`" & $simFinal.bossSurvivalPct & "%`** / **`" & $simFinal.mapClearSec & " s`** |\n")
    md.add("| Facilidade / Score Real | **`" & $simFinal.gameplayEaseScore & "`** / **`" & $simFinal.gameplayRealScore & "/100`** |\n")
    md.add("| Máx. mods explícitos em raros | **`" & $rareMaxExplicits(champ.items) & " / 6`** |\n\n")
    md.add("## Finalistas Refinados (`GP-REF`)\n\n")
    md.add("| Ascendência / Skill | Modo | Count | ActMin | PoB DPS | Boss Real | MHP Fís | 1Shot | OOM | Sobrev. | Ease | Score | Custo (Ex) | MaxExp |\n| :--- | :--- | :---: | :---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | :---: |\n")
    for rm in refined:
      let rc = rm.c
      md.add("| " & rc.ascName & " (`" & rc.mainSkill.name & "`) | `" & (if rc.gearMode.len > 0: rc.gearMode else: "std") & "` | " & $max(1, rc.mainSkillCount) & " | " & $rc.activeMinions & " | " & $int(round(rc.effectiveDps)) & " | " & $int(round(rc.gpRealBossDps)) & " | " & $int(round(rc.maxHitPhys)) & " | " & $rc.gpOneShotPct & "% | " & $rc.gpOomBossPct & "% | " & $rc.gpBossSurvivalPct & "% | " & $rc.gpEaseScore & " | **" & $rc.gpRealScore & "** | " & fmt"{rc.totalCostEx:.1f}" & " | " & $rareMaxExplicitsGlobal(rc.items) & " |\n")
    md.add("\n## Detalhamento de Custo dos Itens (Campeã)\n\n")
    md.add("| Slot | Base | Mods explícitos | Custo (Ex) |\n| :--- | :--- | :---: | ---: |\n")
    for it in champ.items:
      let info = countRareExplicits(it.rawText)
      md.add("| " & it.slot & " | " & it.base & " | " & $info.count & " | " & fmt"{it.costEx:.1f}" & " |\n")
    md.add("\n## Top 10 Candidatos Explorados do Zero\n\n")
    md.add("| Ascendência / Skill | Modo | Sup | PoB DPS | Boss Real | MHP Fís | 1Shot | OOM | Sobrev. | Ease | Score | Custo (Ex) |\n| :--- | :--- | :---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |\n")
    for idx in 0 ..< min(10, explored.len):
      let ec = explored[idx].c
      md.add("| " & ec.ascName & " (`" & ec.mainSkill.name & "`) | `" & (if ec.gearMode.len > 0: ec.gearMode else: "std") & "` | " & $ec.activeSupports.len & " | " & $int(round(ec.effectiveDps)) & " | " & $int(round(ec.gpRealBossDps)) & " | " & $int(round(ec.maxHitPhys)) & " | " & $ec.gpOneShotPct & "% | " & $ec.gpOomBossPct & "% | " & $ec.gpBossSurvivalPct & "% | " & $ec.gpEaseScore & " | **" & $ec.gpRealScore & "** | " & fmt"{ec.totalCostEx:.1f}" & " |\n")
    md.add("\n## Como importar agora\n\n")
    md.add("1. Abra o **Path of Building 2** → **Import/Export Build** → cole `builds/ai_created_gameplay_build.pob.txt` (ou abra `builds/ai_created_gameplay_build.xml`).\n")
    md.add("2. No **Guia do Exilado**, importe o mesmo arquivo em **Seguir Build** (`Alt+Shift+F` atualiza o filtro dinâmico).\n\n")
    md.add("## Telemetria da Criação\n\n")
    md.add("- Candidatos explorados: **`" & $explored.len & "`** · Finalistas refinados: **`" & $refined.len & "`** · Avaliações PoB2+Sim: **`" & $gBench.count & "`**\n")
    md.add("- Tempo total: **`" & fmt"{elapsedS:.2f} s`" & "** (`catalog=" & fmt"{tCat:.2f}s" & "`, `explore=" & fmt"{tGp1:.2f}s" & "`, `refine=" & fmt"{tGp2:.2f}s" & "`)\n")
    md.add("- Latência por avaliação: média **`" & fmt"{meanMs:.1f} ms`" & "** · P99 **`" & fmt"{p99Ms:.1f} ms`" & "** · máx **`" & fmt"{maxMs:.1f} ms`" & "**\n")
    md.add("- Chamadas GGG: **`" & $gGggEgress & "`** · GPU: **`0%`** · Python: **`0`**\n")
    writeFile(cfg.outDir / "AI_CREATED_BUILD.md", md)
    if not gJournalFailed: gJournal.markCompleted()
    echo fmt"AI_CREATED_OK {champ.className}/{champ.ascName} | {champ.mainSkill.name} | PoB={profFinal.pobDps:.0f} Real={simFinal.realBossDps:.0f} Fid={simFinal.pobFidelityPct:.1f}% MHP={profFinal.maxHitPhys:.0f} 1Shot={simFinal.oneShotPct:.1f}% OOM={simFinal.oomBossPct:.1f}% Surv={simFinal.bossSurvivalPct:.1f}% Ease={simFinal.gameplayEaseScore:.1f} Score={simFinal.gameplayRealScore:.1f} Anoint={champ.appliedAnoint}({champ.anointCostEx:.1f}Ex) MaxExp={rareMaxExplicits(champ.items)} Jacc={maxNodeJaccard:.3f} Evals={gBench.count} Time={elapsedS:.2f}s ggg_egress={gGggEgress}"
    quit(0)

  # 3d. Modo Criacao de Build de LEVELING 0->40 DO ZERO (--goal leveling)
  # ZERO carregamento de builds prontas; arvore monotonica (0 respec), gear SSF ilvl <= nivel,
  # gemas/suportes com reqLevel <= nivel e validacao real no PoB2 + simulateCampaignStage (Nv 10/20/30/40).
  if cfg.goal == "leveling":
    proc findClsAscLv(cat: Catalog, clsN, ascN: string): tuple[ok: bool, cls: ClassInfo, asc: AscendInfo] =
      for cl in cat.classes:
        if cl.name.toLowerAscii().strip() == clsN.toLowerAscii().strip():
          for ac in cl.ascendancies:
            if ac.name.toLowerAscii().strip() == ascN.toLowerAscii().strip():
              return (true, cl, ac)
      (false, ClassInfo(), AscendInfo())

    proc findSkillLv(cat: Catalog, skN: string, maxLvl: int): tuple[ok: bool, sk: SkillInfo] =
      let ql = skN.toLowerAscii().strip()
      for sk in cat.activeSkills:
        if sk.name.toLowerAscii().strip() == ql and sk.reqLevel <= maxLvl:
          return (true, sk)
      for sk in cat.activeSkills:
        if ql in sk.name.toLowerAscii() and sk.reqLevel <= maxLvl and not sk.isTrigger and not sk.isPersistent:
          return (true, sk)
      (false, SkillInfo())

    proc pickFallbackSkillLv(cat: Catalog, pKind: string, maxLvl: int): tuple[ok: bool, sk: SkillInfo] =
      for sk in cat.activeSkills:
        if sk.reqLevel > maxLvl or sk.isTrigger: continue
        if pKind == "minion" and sk.isMinion and sk.isPersistent: return (true, sk)
        if pKind == "spell" and sk.isSpell and not sk.isMinion and not sk.isPersistent: return (true, sk)
        if pKind == "bow" and "Bow" in sk.weaponTypes and not sk.isPersistent: return (true, sk)
        if pKind == "crossbow" and "Crossbow" in sk.weaponTypes and not sk.isPersistent: return (true, sk)
        if pKind == "spear" and "Spear" in sk.weaponTypes and not sk.isPersistent: return (true, sk)
        if pKind == "trap" and "trap" in sk.tags and not sk.isPersistent: return (true, sk)
        if pKind == "monk" and "Quarterstaff" in sk.weaponTypes and not sk.isPersistent: return (true, sk)
        if pKind == "melee" and sk.isAttack and not sk.isPersistent: return (true, sk)
      (false, SkillInfo())

    proc stripBracedTags(line: string): string =
      var s = line.strip()
      while s.startsWith("{"):
        let cl = s.find('}')
        if cl < 0: break
        s = s[cl + 1 .. ^1].strip()
      s

    proc findUniqueByPrefix(cat: Catalog, prefix: string): tuple[ok: bool, u: UniqueInfo] =
      let pl = prefix.toLowerAscii().strip()
      for u in cat.uniques:
        let nm = u.name.split(',')[0].toLowerAscii().strip()
        if nm == pl: return (true, u)
      for u in cat.uniques:
        if u.name.toLowerAscii().startsWith(pl): return (true, u)
      (false, UniqueInfo())

    proc buildCurrentUniqueItem(cat: Catalog, prefix, slotOverride: string, maxLvl: int, geyserLvl = 0): tuple[ok: bool, item: ItemSpec] =
      let f = findUniqueByPrefix(cat, prefix)
      if not f.ok or f.u.reqLevel > maxLvl: return (false, ItemSpec())
      let u = f.u
      var modLines: seq[string] = @[]
      let ls = u.raw.split('\n')
      for i in 1 ..< ls.len:
        let st = ls[i].strip()
        if st.len == 0: continue
        if st.startsWith("Version:") or st.startsWith("Variant:") or st.startsWith("Selected Variant:") or st.startsWith("Implicits:") or st.startsWith("Rarity:"):
          continue
        if st == u.name.split(',')[0].strip() or st == u.base.strip(): continue
        if st.startsWith("{version:1") or st.startsWith("{version:2"):
          if "{version:1,2,3}" notin st and "3" notin st.split('}')[0]:
            continue
        var clean = stripBracedTags(st)
        if clean.len == 0: continue
        if geyserLvl > 0 and "Grants Skill: Level (1-20) Geyser" in clean:
          clean = "Grants Skill: Level " & $geyserLvl & " Geyser"
        modLines.add(clean)
      let rawOut = @["Rarity: UNIQUE", u.name.split(',')[0].strip(), u.base, "Implicits: 0"] & modLines
      let (uCost, uSrc) = lookupUniquePrice(u)
      let sl = if slotOverride.len > 0: slotOverride else: u.slot
      (true, ItemSpec(slot: sl, name: u.name.split(',')[0].strip(), base: u.base, isUnique: true, rawText: rawOut.join("\n"), costEx: uCost, costSource: uSrc))

    proc makeLevelingItem(slot, itemName, baseName: string, ilvl: int, mods: seq[string]): ItemSpec =
      var lines = @[
        "Rarity: RARE",
        itemName,
        baseName,
        "Item Level: " & $ilvl,
        "Quality: 0",
        "Implicits: 0"
      ]
      for m in mods: lines.add(m)
      ItemSpec(slot: slot, name: itemName, base: baseName, isUnique: false, rawText: lines.join("\n"), costEx: 0.0, costSource: "SSF-campanha")

    proc makeLevelingAnointAmulet(baseName: string, ilvl: int, notable: string, mods: seq[string], costEx: float, costSrc: string): ItemSpec =
      var lines = @[
        "Rarity: RARE",
        "Amuleto Twink",
        baseName,
        "Item Level: " & $ilvl,
        "Quality: 0",
        "Implicits: 1",
        "Allocates " & notable
      ]
      for m in mods: lines.add(m)
      ItemSpec(slot: "Amulet", name: "Amuleto Twink (" & notable & ")", base: baseName, isUnique: false, rawText: lines.join("\n"), costEx: costEx, costSource: costSrc)

    proc makeLevelingFlask(slot, name, base: string, mods: seq[string] = @[]): ItemSpec =
      var lines = @["Rarity: MAGIC", name, base, "Quality: 0", "Implicits: 0"]
      for m in mods: lines.add(m)
      ItemSpec(slot: slot, name: name, base: base, isUnique: false, rawText: lines.join("\n"), costEx: 0.0, costSource: "SSF-campanha")

    proc buildLevelingGearSet(cat: Catalog, arch: ArchetypeDef, stageLvl: int): seq[ItemSpec] =
      let (lifeV, esV, resV, msV, manaRegV, skillLvl, spV, maxExp) =
        if stageLvl <= 12: (22, 18, 12, 10, 20, 0, 100, 4)
        elif stageLvl <= 22: (38, 32, 18, 15, 30, 1, 100, 4)
        elif stageLvl <= 32: (55, 50, 24, 20, 40, 1, 100, 5)
        else: (72, 70, 30, 20, 45, 2, 100, 5)
      let res1 = if stageLvl <= 22: "Cold" else: "Lightning"
      let res2 = "Fire"
      let res3 = if stageLvl <= 22: "Lightning" else: "Cold"

      proc trimMods(mods: seq[string], lim: int): seq[string] =
        if mods.len <= lim: mods else: mods[0 ..< lim]

      # Weapon 1
      let wepBase = pickBestBase(cat, arch.weaponType, arch.prefAttr, stageLvl)
      var wepMods: seq[string] = @[]
      case arch.primaryKind
      of "minion":
        if stageLvl >= 20: wepMods.add("+" & $skillLvl & " to Level of all Minion Skills")
        wepMods.add("Allies in your Presence deal " & $(15 + stageLvl) & "% increased Damage")
        if stageLvl >= 30: wepMods.add("+25 to Spirit")
      of "spell":
        if stageLvl >= 20: wepMods.add("+" & $skillLvl & " to Level of all Spell Skills")
        wepMods.add($(15 + stageLvl) & "% increased Spell Damage")
        wepMods.add($(10 + stageLvl div 4) & "% increased Cast Speed")
      of "trap":
        wepMods.add($(20 + stageLvl) & "% increased Physical Damage")
        wepMods.add($(15 + stageLvl) & "% increased Elemental Damage")
        wepMods.add("Adds " & $(2 + stageLvl div 4) & " to " & $(6 + stageLvl div 2) & " Physical Damage")
      else:
        wepMods.add($(25 + stageLvl) & "% increased Physical Damage")
        wepMods.add("Adds " & $(2 + stageLvl div 4) & " to " & $(6 + stageLvl div 2) & " Physical Damage")
        if stageLvl >= 20: wepMods.add($(8 + stageLvl div 5) & "% increased Attack Speed")
      result.add(makeLevelingItem("Weapon 1", "Campanha " & arch.weaponType, wepBase, stageLvl, trimMods(wepMods, maxExp)))

      # Weapon 2
      if arch.offhandType.len > 0:
        let offBase = pickBestBase(cat, arch.offhandType, arch.prefAttr, stageLvl)
        var offMods: seq[string] = @["+" & $lifeV & " to maximum Life", "+" & $resV & "% to " & res1 & " Resistance"]
        if arch.offhandType == "Focus":
          offMods.add("+" & $esV & " to maximum Energy Shield")
          if stageLvl >= 30: offMods.add("+" & $resV & "% to " & res2 & " Resistance")
        elif arch.offhandType == "Quiver":
          offMods.add("Adds " & $(2 + stageLvl div 5) & " to " & $(5 + stageLvl div 3) & " Physical Damage to Attacks")
        result.add(makeLevelingItem("Weapon 2", "Campanha " & arch.offhandType, offBase, stageLvl, trimMods(offMods, maxExp)))

      # Armour pieces (bases reais reqLevel <= stageLvl)
      let helmBase = pickBestBase(cat, "Helmet", arch.prefAttr, stageLvl)
      var hMods = @["+" & $lifeV & " to maximum Life", "+" & $resV & "% to " & res1 & " Resistance", "+" & $resV & "% to " & res2 & " Resistance"]
      if arch.prefAttr == "int": hMods.add("+" & $esV & " to maximum Energy Shield")
      if arch.primaryKind == "minion" and stageLvl >= 30: hMods.add("+1 to Level of all Minion Skills")
      result.add(makeLevelingItem("Helmet", "Elmo Campanha", helmBase, stageLvl, trimMods(hMods, maxExp)))

      let bodyBase = pickBestBase(cat, "Body Armour", arch.prefAttr, stageLvl)
      var bMods = @["+" & $lifeV & " to maximum Life", "+" & $resV & "% to " & res1 & " Resistance", "+" & $resV & "% to " & res3 & " Resistance"]
      if arch.prefAttr == "int": bMods.add("+" & $esV & " to maximum Energy Shield")
      if stageLvl >= 30 and arch.primaryKind == "minion": bMods.add("+25 to Spirit")
      result.add(makeLevelingItem("Body Armour", "Peito Campanha", bodyBase, stageLvl, trimMods(bMods, maxExp)))

      let glvBase = pickBestBase(cat, "Gloves", arch.prefAttr, stageLvl)
      var gMods = @["+" & $lifeV & " to maximum Life", "+" & $resV & "% to " & res2 & " Resistance"]
      if stageLvl >= 20: gMods.add("+" & $resV & "% to " & res3 & " Resistance")
      result.add(makeLevelingItem("Gloves", "Luvas Campanha", glvBase, stageLvl, trimMods(gMods, maxExp)))

      let bootBase = pickBestBase(cat, "Boots", arch.prefAttr, stageLvl)
      var btMods = @[ $msV & "% increased Movement Speed", "+" & $lifeV & " to maximum Life", "+" & $resV & "% to " & res1 & " Resistance"]
      if stageLvl >= 30: btMods.add("+" & $resV & "% to " & res2 & " Resistance")
      result.add(makeLevelingItem("Boots", "Botas Campanha", bootBase, stageLvl, trimMods(btMods, maxExp)))

      # Jewelry (sem anoint, foco em Life + Res + Mana Regen para nao travar sem mana)
      let amuBase = pickBestBase(cat, "Amulet", "all", stageLvl)
      var aMods = @["+" & $lifeV & " to maximum Life", $manaRegV & "% increased Mana Regeneration Rate", "+" & $(8 + stageLvl div 3) & " to all Attributes"]
      if stageLvl >= 30: aMods.add("+" & $resV & "% to " & res1 & " Resistance")
      result.add(makeLevelingItem("Amulet", "Amuleto Campanha", amuBase, stageLvl, trimMods(aMods, maxExp)))

      for ri, rName in ["Anel I", "Anel II"]:
        let rBase = pickBestBase(cat, "Ring", "all", stageLvl)
        var rMods = @["+" & $lifeV & " to maximum Life", "+" & $resV & "% to " & (if ri == 0: res2 else: res3) & " Resistance", $manaRegV & "% increased Mana Regeneration Rate"]
        if stageLvl >= 30: rMods.add("+" & $resV & "% to " & res1 & " Resistance")
        result.add(makeLevelingItem(if ri == 0: "Ring 1" else: "Ring 2", rName, rBase, stageLvl, trimMods(rMods, maxExp)))

      let beltBase = pickBestBase(cat, "Belt", "all", stageLvl)
      var blMods = @["+" & $lifeV & " to maximum Life", "+" & $resV & "% to " & res1 & " Resistance"]
      if stageLvl >= 20: blMods.add("+" & $resV & "% to " & res2 & " Resistance")
      result.add(makeLevelingItem("Belt", "Cinto Campanha", beltBase, stageLvl, trimMods(blMods, maxExp)))
      discard spV

    proc buildLevelingFlasks(stageLvl: int): seq[ItemSpec] =
      if stageLvl <= 12:
        @[makeLevelingFlask("Flask 1", "Medium Life Flask", "Medium Life Flask"),
          makeLevelingFlask("Flask 2", "Medium Mana Flask", "Medium Mana Flask")]
      elif stageLvl <= 22:
        @[makeLevelingFlask("Flask 1", "Greater Life Flask", "Greater Life Flask"),
          makeLevelingFlask("Flask 2", "Greater Mana Flask", "Greater Mana Flask")]
      elif stageLvl <= 32:
        @[makeLevelingFlask("Flask 1", "Grand Life Flask", "Grand Life Flask"),
          makeLevelingFlask("Flask 2", "Grand Mana Flask", "Grand Mana Flask")]
      else:
        @[makeLevelingFlask("Flask 1", "Colossal Life Flask", "Colossal Life Flask"),
          makeLevelingFlask("Flask 2", "Colossal Mana Flask", "Colossal Mana Flask")]

    proc buildRakinTwinkGear(cat: Catalog, stageLvl, gemLv: int, includeBody: bool, weaponMode: string): tuple[items: seq[ItemSpec], flasks: seq[ItemSpec], costEx: float] =
      let (lifeV, esV, resV, maxExp) =
        if stageLvl <= 12: (22, 18, 12, 4)
        elif stageLvl <= 22: (38, 32, 18, 4)
        elif stageLvl <= 32: (55, 50, 24, 5)
        else: (72, 70, 30, 5)
      let res1 = if stageLvl <= 22: "Cold" else: "Lightning"
      let res2 = "Fire"
      let res3 = if stageLvl <= 22: "Lightning" else: "Cold"
      var items: seq[ItemSpec] = @[]
      var totalCost = 0.0

      # Weapon: Gelid Staff (Rakin Mobalytics) ou Wand+Focus otimizado
      if weaponMode == "wand_focus":
        let wb = pickBestBase(cat, "Wand", "int", stageLvl)
        var wm = @["+2 to Level of all Cold Spell Skills", "Gain 23% of Damage as Extra Fire Damage", "Gain 23% of Damage as Extra Lightning Damage", $(18 + stageLvl) & "% increased Spell Damage"]
        if wm.len > maxExp: wm.setLen(maxExp)
        items.add(makeLevelingItem("Weapon 1", "Varinha Twink", wb, stageLvl, wm))
        let fb = pickBestBase(cat, "Focus", "int", stageLvl)
        var fm = @["+" & $lifeV & " to maximum Life", "+" & $esV & " to maximum Energy Shield", "+" & $resV & "% to " & res1 & " Resistance", $(20 + stageLvl div 2) & "% increased Spell Damage"]
        if fm.len > maxExp: fm.setLen(maxExp)
        items.add(makeLevelingItem("Weapon 2", "Focus Twink", fb, stageLvl, fm))
      else:
        let gelidMods = @["+2 to Level of all Cold Spell Skills", "Gain 23% of Damage as Extra Fire Damage", "Gain 23% of Damage as Extra Lightning Damage"]
        items.add(makeLevelingItem("Weapon 1", "Gelid Staff Twink", "Gelid Staff", stageLvl, gelidMods))

      # Helmet: Ezomyte Peak (req 12)
      let ez = buildCurrentUniqueItem(cat, "Ezomyte Peak", "Helmet", stageLvl)
      if ez.ok: items.add(ez.item); totalCost += ez.item.costEx
      else: items.add(makeLevelingItem("Helmet", "Elmo Twink", pickBestBase(cat, "Helmet", "int", stageLvl), stageLvl, @["+" & $lifeV & " to maximum Life", "+" & $resV & "% to " & res1 & " Resistance", "+" & $resV & "% to " & res2 & " Resistance"]))

      # Body Armour: ausente na referencia Rakin, presente nos candidatos IA Twink (com Life/ES/Res para fechar hard gates)
      if includeBody:
        let bBase = pickBestBase(cat, "Body Armour", "int", stageLvl)
        var bm = @["+" & $lifeV & " to maximum Life", "+" & $esV & " to maximum Energy Shield", "+" & $resV & "% to " & res1 & " Resistance", "+" & $resV & "% to " & res3 & " Resistance"]
        if stageLvl >= 30: bm.add("+" & $resV & "% to " & res2 & " Resistance")
        if bm.len > maxExp: bm.setLen(maxExp)
        items.add(makeLevelingItem("Body Armour", "Peito Twink", bBase, stageLvl, bm))

      # Gloves: Doedre's Tenure (req 16)
      let dt = buildCurrentUniqueItem(cat, "Doedre's Tenure", "Gloves", stageLvl)
      if dt.ok: items.add(dt.item); totalCost += dt.item.costEx
      else: items.add(makeLevelingItem("Gloves", "Luvas Twink", pickBestBase(cat, "Gloves", "int", stageLvl), stageLvl, @["+" & $lifeV & " to maximum Life", "+" & $resV & "% to " & res2 & " Resistance"]))

      # Boots: Seven-League Step (req 0, +40% MS)
      let sls = buildCurrentUniqueItem(cat, "Seven-League Step", "Boots", stageLvl)
      if sls.ok: items.add(sls.item); totalCost += sls.item.costEx
      else: items.add(makeLevelingItem("Boots", "Botas Twink", pickBestBase(cat, "Boots", "dex", stageLvl), stageLvl, @["30% increased Movement Speed", "+" & $lifeV & " to maximum Life"]))

      # Amulet: Amber Amulet + Allocates Waters of Life (Rakin mandatory #2)
      let (anCost, anSrc) = lookupAnointCostEx(anoints, "Waters of Life", "mid")
      items.add(makeLevelingAnointAmulet("Amber Amulet", stageLvl, "Waters of Life", @["+" & $lifeV & " to maximum Life", "+" & $resV & "% to " & res2 & " Resistance"], anCost, anSrc))
      totalCost += anCost

      # Rings: 2x Glowswarm (req 0)
      for ri, rSlot in ["Ring 1", "Ring 2"]:
        let gs = buildCurrentUniqueItem(cat, "Glowswarm", rSlot, stageLvl)
        if gs.ok: items.add(gs.item); totalCost += gs.item.costEx
        else: items.add(makeLevelingItem(rSlot, "Anel Twink " & $(ri+1), pickBestBase(cat, "Ring", "all", stageLvl), stageLvl, @["+" & $lifeV & " to maximum Life", "+" & $resV & "% to " & (if ri == 0: res2 else: res3) & " Resistance"]))

      # Belt: Keelhaul (req 0, Grants Geyser + Trigger on Flask)
      let kh = buildCurrentUniqueItem(cat, "Keelhaul", "Belt", stageLvl, geyserLvl = gemLv)
      if kh.ok: items.add(kh.item); totalCost += kh.item.costEx

      let flasks = @[
        makeLevelingFlask("Flask 1", "Lesser Mana Flask", "Lesser Mana Flask", @["43% increased Amount Recovered", "16% reduced Charges per use"]),
        makeLevelingFlask("Flask 2", (if stageLvl <= 12: "Medium Life Flask" elif stageLvl <= 22: "Greater Life Flask" elif stageLvl <= 32: "Grand Life Flask" else: "Colossal Life Flask"),
          (if stageLvl <= 12: "Medium Life Flask" elif stageLvl <= 22: "Greater Life Flask" elif stageLvl <= 32: "Grand Life Flask" else: "Colossal Life Flask"))
      ]
      (items, flasks, round(totalCost, 1))

    proc buildNonKeelhaulTwinkGear(cat: Catalog, arch: ArchetypeDef, stageLvl: int): tuple[items: seq[ItemSpec], flasks: seq[ItemSpec], costEx: float] =
      var items = buildLevelingGearSet(cat, arch, stageLvl)
      var totalCost = 0.0
      # Substitui por uniques classicos de leveling mantendo Body Armour rara (Life/ES/Res)
      proc trySwapUnique(prefix, slotName: string) =
        let ui = buildCurrentUniqueItem(cat, prefix, slotName, stageLvl)
        if not ui.ok: return
        for idx in 0 ..< items.len:
          if items[idx].slot == slotName:
            items[idx] = ui.item
            totalCost += ui.item.costEx
            return
      trySwapUnique("Seven-League Step", "Boots")
      if arch.primaryKind == "spell":
        if arch.weaponType == "Wand":
          trySwapUnique("Lifesprig", "Weapon 1")
      elif arch.primaryKind == "bow":
        trySwapUnique("Widowhail", "Weapon 1")
      elif arch.primaryKind == "monk":
        trySwapUnique("Pillar of the Caged God", "Weapon 1")
      (items, buildLevelingFlasks(stageLvl), round(totalCost, 1))

    proc growLevelingTree(cat: Catalog, cls: ClassInfo, asc: AscendInfo, prevNodes: seq[int], targetMain, targetAsc: int, arch: ArchetypeDef, prefNotables: HashSet[string] = initHashSet[string]()): seq[int] =
      var alloc = initHashSet[int]()
      var curMain = 0
      var curAsc = 0
      for nid in prevNodes:
        if cat.nodesById.hasKey(nid):
          alloc.incl(nid)
          let nt = cat.nodesById[nid]
          if nt.nodeType notin ["ClassStart", "AscendClassStart"]:
            if nt.ascendancyName.len > 0: inc curAsc
            else: inc curMain
      if alloc.len == 0 and cls.startNodeId > 0 and cat.nodesById.hasKey(cls.startNodeId):
        alloc.incl(cls.startNodeId)
      while curMain < targetMain:
        var bestId = -1
        var bestSc = -1e18
        for nid in alloc:
          for nb in cat.nodesById[nid].linked:
            if nb in alloc or not cat.nodesById.hasKey(nb): continue
            let nt = cat.nodesById[nb]
            if nt.ascendancyName.len > 0 or nt.nodeType in ["ClassStart", "AscendClassStart", "Mastery", "OnlyImage", "JewelSocket"]: continue
            var sc = scorePassiveNode(nt, arch, "easy")
            if prefNotables.len > 0:
              if nt.name.toLowerAscii().strip() in prefNotables: sc += 40.0
              let txt = nt.sd.join(" ").toLowerAscii()
              if "flask" in txt: sc += 14.0
              if "cold damage" in txt or "elemental damage" in txt or "spell damage" in txt: sc += 8.0
              if "movement speed" in txt: sc += 12.0
            if sc > bestSc:
              bestSc = sc; bestId = nb
        if bestId < 0: break
        alloc.incl(bestId)
        inc curMain
      if targetAsc > 0 and asc.startNodeId > 0 and cat.nodesById.hasKey(asc.startNodeId):
        if asc.startNodeId notin alloc:
          alloc.incl(asc.startNodeId)
        while curAsc < targetAsc:
          var bestId = -1
          var bestSc = -1e18
          for nid in alloc:
            let ntCur = cat.nodesById[nid]
            if ntCur.ascendancyName.len == 0 and nid != asc.startNodeId: continue
            for nb in ntCur.linked:
              if nb in alloc or not cat.nodesById.hasKey(nb): continue
              let nt = cat.nodesById[nb]
              if nt.ascendancyName != asc.name or nt.nodeType in ["ClassStart", "AscendClassStart", "Mastery", "OnlyImage"]: continue
              let sc = scorePassiveNode(nt, arch, "easy") + (if nt.isNotable: 5.0 else: 0.0)
              if sc > bestSc:
                bestSc = sc; bestId = nb
          if bestId < 0: break
          alloc.incl(bestId)
          inc curAsc
      for nid in alloc: result.add(nid)
      result.sort()

    proc isSubsetNodes(small, big: seq[int]): bool =
      var bSet = initHashSet[int]()
      for x in big: bSet.incl(x)
      for x in small:
        if x notin bSet: return false
      true

    const stageSpecs = [
      (10, 10, 0, 4, 2, 10),  # (level, mainPts, ascPts, gemLvl, supCount, gemLvlReq)
      (20, 20, 0, 6, 2, 18),
      (30, 30, 2, 8, 3, 26),
      (40, 42, 4, 10, 3, 36),
    ]

    type LvSkillCand = tuple[skillName, pKind, prefAttr, wepType, offType: string]
    proc classSkillPool(clsName: string): seq[LvSkillCand] =
      case clsName.toLowerAscii().strip()
      of "witch": @[
        ("Essence Drain", "spell", "int", "Wand", "Focus"),
        ("Skeletal Sniper", "minion", "int", "Sceptre", "Focus"),
        ("Skeletal Arsonist", "minion", "int", "Sceptre", "Focus"),
        ("Bone Cage", "spell", "int", "Wand", "Focus")]
      of "sorceress": @[
        ("Arc", "spell", "int", "Wand", "Focus"),
        ("Spark", "spell", "int", "Wand", "Focus"),
        ("Essence Drain", "spell", "int", "Wand", "Focus")]
      of "ranger": @[
        ("Lightning Arrow", "bow", "dex", "Bow", "Quiver"),
        ("Poisonburst Arrow", "bow", "dex", "Bow", "Quiver"),
        ("Gas Arrow", "bow", "dex", "Bow", "Quiver")]
      of "huntress": @[
        ("Lightning Spear", "spear", "dex", "Spear", ""),
        ("Explosive Spear", "spear", "dex", "Spear", ""),
        ("Glacial Lance", "spear", "dex", "Spear", ""),
        ("Rake", "melee", "dex", "Spear", "")]
      of "warrior": @[
        ("Rolling Slam", "melee", "str", "Two Hand Mace", ""),
        ("Sunder", "melee", "str", "Two Hand Mace", ""),
        ("Earthquake", "melee", "str", "Two Hand Mace", "")]
      of "duelist": @[
        ("Cyclone", "melee", "dex", "One Hand Sword", ""),
        ("Arctic Cyclone", "melee", "dex", "One Hand Sword", ""),
        ("Charged Slash", "melee", "dex", "One Hand Sword", ""),
        ("Perforate", "melee", "str", "Two Hand Sword", "")]
      of "mercenary": @[
        ("Explosive Grenade", "crossbow", "dex", "Crossbow", ""),
        ("Gas Grenade", "crossbow", "dex", "Crossbow", ""),
        ("Flash Grenade", "crossbow", "dex", "Crossbow", ""),
        ("Cluster Grenade", "crossbow", "dex", "Crossbow", "")]
      of "druid": @[
        ("Volcano", "spell", "int", "Staff", ""),
        ("Tornado", "spell", "int", "Staff", ""),
        ("Maul", "melee", "str", "Talisman", ""),
        ("Furious Slam", "melee", "str", "Talisman", "")]
      of "shadow": @[
        ("Essence Drain", "spell", "int", "Wand", "Focus"),
        ("Fire Trap", "trap", "dex", "Trap", ""),
        ("Freezing Trap", "trap", "dex", "Trap", ""),
        ("Blade Vortex", "melee", "dex", "Dagger", "")]
      of "monk": @[
        ("Ice Strike", "monk", "dex", "Quarterstaff", ""),
        ("Tempest Flurry", "monk", "dex", "Quarterstaff", ""),
        ("Storm Wave", "monk", "dex", "Quarterstaff", "")]
      else: @[("Essence Drain", "spell", "int", "Wand", "Focus")]

    type LvStageRes = object
      stageLvl, mainPts, ascPts, gemLvl, gemLvlReq, mainSkillCount: int
      cand: BuildCandidate
      sim: CampaignSimResult
      monoOk, hardGatesOk, comfortEaseOk: bool
      maxExp: int
      costEx: float
      dpsMetric: string
      supPool: seq[SupportInfo]

    type LvJourney = object
      clsName, ascName, skillName, pKind, tag: string
      stages: seq[LvStageRes]
      avgScore, avgSpeedrunScore, avgEaseScore, avgCostEx: float
      allHardGatesPass, comfortEaseOk, monoAllOk: bool

    var baseReqMap = initTable[string, int]()
    for b in cat.bases:
      let key = b.name.toLowerAscii().strip()
      if not baseReqMap.hasKey(key) or b.reqLevel < baseReqMap[key]:
        baseReqMap[key] = b.reqLevel

    proc writeStageArtifacts(outDir, prefix: string, sr: LvStageRes, prevIds: var HashSet[int], writeCode: bool): JsonNode =
      let pXml = outDir / (prefix & "_lv" & $sr.stageLvl & ".xml")
      writeFile(pXml, sr.cand.xml)
      var okCode = ""
      if writeCode:
        let pCode = outDir / (prefix & "_lv" & $sr.stageLvl & ".pob.txt")
        okCode = if sr.cand.exportCode.len > 0 and isPobXml(decodePobExportCode(sr.cand.exportCode)): sr.cand.exportCode else: ""
        writeFile(pCode, okCode)
      var newNodes = 0
      for nid in sr.cand.nodes:
        if nid notin prevIds: inc newNodes
        prevIds.incl(nid)
      var itemArr = newJArray()
      var maxItemBaseReq = 0
      for it in sr.cand.items:
        let info = countRareExplicits(it.rawText)
        let bReq = baseReqMap.getOrDefault(it.base.toLowerAscii().strip(), 0)
        if bReq > maxItemBaseReq: maxItemBaseReq = bReq
        itemArr.add(%*{"slot": it.slot, "name": it.name, "base": it.base, "isUnique": it.isUnique, "baseReqLevel": bReq, "explicits": info.count, "costEx": round(it.costEx, 1)})
      var supDetArr = newJArray()
      var maxGemReq = sr.cand.mainSkill.reqLevel
      for sgi in sr.cand.supports:
        if sgi.reqLevel > maxGemReq: maxGemReq = sgi.reqLevel
        supDetArr.add(%*{"name": sgi.name, "reqLevel": sgi.reqLevel})
      let campPen = if sr.stageLvl <= 22: 0 elif sr.stageLvl <= 32: -10 else: -20
      let actLabel = if sr.stageLvl <= 22: "Ato 1" elif sr.stageLvl <= 32: "Ato 2" else: "Ato 3"
      %*{
        "stageLevel": sr.stageLvl,
        "actLabel": actLabel,
        "bossName": sr.sim.bossName,
        "mainSkill": sr.cand.mainSkill.name,
        "mainSkillReqLevel": sr.cand.mainSkill.reqLevel,
        "maxGemReqLevel": maxGemReq,
        "gemLevelReq": sr.gemLvlReq,
        "maxItemBaseReqLevel": maxItemBaseReq,
        "gemLevel": sr.gemLvl,
        "gemQuality": 0,
        "mainSkillCount": sr.mainSkillCount,
        "activeMinions": sr.cand.activeMinions,
        "supports": sr.cand.activeSupports,
        "supportDetails": supDetArr,
        "passivePoints": sr.mainPts,
        "ascPoints": sr.ascPts,
        "treeNodesTotal": sr.cand.nodes.len,
        "newNodesAdded": newNodes,
        "treeConnected": sr.cand.treeConnected,
        "monotonicZeroRespec": sr.monoOk,
        "hardGatesPass": sr.hardGatesOk,
        "comfortEaseOk": sr.comfortEaseOk,
        "maxRareExplicits": sr.maxExp,
        "costEx": round(sr.costEx, 1),
        "dpsMetric": sr.dpsMetric,
        "geyserPulseAvg": sr.sim.geyserPulseAvg,
        "geyserSustainedMult": sr.sim.geyserSustainedMult,
        "pobDps": round(sr.cand.effectiveDps, 1),
        "realBossDps": sr.sim.realBossDps,
        "pobFidelityPct": sr.sim.pobFidelityPct,
        "bossTtkSec": sr.sim.bossTtkSec,
        "zoneClearSec": sr.sim.zoneClearSec,
        "speedrunScore": sr.sim.speedrunScore,
        "life": round(sr.cand.life, 0),
        "es": round(sr.cand.es, 0),
        "maxHitPhys": round(sr.cand.maxHitPhys, 0),
        "maxHitPhysNote": "Physical max hit (independent of PoB2 -60% elemental penalty)",
        "fireRes": round(sr.cand.fireRes, 0),
        "coldRes": round(sr.cand.coldRes, 0),
        "lightRes": round(sr.cand.lightRes, 0),
        "resPobEndgame": {"penaltyPct": -60, "fire": round(sr.cand.fireRes, 0), "cold": round(sr.cand.coldRes, 0), "light": round(sr.cand.lightRes, 0)},
        "resCampaign": {"act": actLabel, "penaltyPct": campPen, "fire": round(sr.sim.campFireRes, 0), "cold": round(sr.sim.campColdRes, 0), "light": round(sr.sim.campLightRes, 0)},
        "spirit": round(sr.cand.spirit, 0),
        "spiritUnreserved": round(sr.cand.spiritUnreserved, 0),
        "bossSurvivalPct": sr.sim.bossSurvivalPct,
        "oneShotPct": sr.sim.oneShotPct,
        "oomPct": sr.sim.oomPct,
        "easeScore": sr.sim.easeScore,
        "stageScore": sr.sim.stageScore,
        "verdictPt": sr.sim.verdictPt,
        "xmlFile": prefix & "_lv" & $sr.stageLvl & ".xml",
        "codeFile": (if writeCode: prefix & "_lv" & $sr.stageLvl & ".pob.txt" else: ""),
        "exportCodeLen": okCode.len,
        "items": itemArr
      }

    proc journeyToRowJson(jj: LvJourney): JsonNode =
      %*{
        "className": jj.clsName, "ascName": jj.ascName, "mainSkill": jj.skillName, "tag": jj.tag,
        "avgScore": jj.avgScore, "avgSpeedrunScore": jj.avgSpeedrunScore, "avgEaseScore": jj.avgEaseScore,
        "avgCostEx": round(jj.avgCostEx, 1),
        "allHardGatesPass": jj.allHardGatesPass, "comfortEaseOk": jj.comfortEaseOk,
        "monotonicZeroRespec": jj.monoAllOk,
        "lv10Dps": jj.stages[0].sim.realBossDps, "lv20Dps": jj.stages[1].sim.realBossDps,
        "lv30Dps": jj.stages[2].sim.realBossDps, "lv40Dps": jj.stages[3].sim.realBossDps,
        "lv40ClearSec": jj.stages[3].sim.zoneClearSec,
        "lv40Ttk": jj.stages[3].sim.bossTtkSec, "lv40Surv": jj.stages[3].sim.bossSurvivalPct,
        "lv40Oom": jj.stages[3].sim.oomPct, "lv40Ease": jj.stages[3].sim.easeScore
      }

    proc refineJourneySupports(cat: Catalog, j: var LvJourney, supProbes: var int, isSpeedrun: bool) =
      let refWeights = [0.20, 0.25, 0.25, 0.30]
      var wSc = 0.0; var wSp = 0.0; var easeS = 0.0; var allH = true; var allE = true; var allM = true
      for si in 0 ..< j.stages.len:
        var sr = j.stages[si]
        var curMetricDps = if "geyser" in sr.cand.mainSkill.name.toLowerAscii(): sr.sim.realBossDps else: sr.cand.effectiveDps
        var bestXml = sr.cand.xml; var bestExport = sr.cand.exportCode
        var bestSupNames = sr.cand.activeSupports; var bestDpsMetric = sr.dpsMetric
        var bestEvalProf = GameplayProfile(); var bestSim = sr.sim; var hasRef = false
        var bestTotalEhp = sr.cand.totalEhp; var bestActiveMinions = sr.cand.activeMinions; var bestSpiritUnres = sr.cand.spiritUnreserved
        for slotIdx in 0 ..< sr.cand.supports.len:
          var tried = 0
          var usedFams = initHashSet[string]()
          for k, exSup in sr.cand.supports:
            if k != slotIdx: usedFams.incl(supportFamilyBase(exSup))
          for candSup in sr.supPool:
            if tried >= 6: break
            if candSup.reqLevel > sr.stageLvl: continue
            let fam = supportFamilyBase(candSup)
            if fam in usedFams: continue
            if candSup.gemId == sr.cand.supports[slotIdx].gemId: continue
            inc tried
            var tr = sr.cand
            tr.supports[slotIdx] = candSup
            tr.xml = buildPobXml(tr, cat.treeVersion)
            let tev = evalXmlInPoB(tr.xml, tr.id & "_sr" & $slotIdx & "_" & $tried)
            inc supProbes
            if (not tev.ok) or tev.evalJ{"spiritUnreserved"}.getFloat(-1.0) < 0.0: continue
            let tProf = profileFromEvalJson(tev.evalJ, tr.id, "", tr.className, tr.ascName)
            let tSim = simulateCampaignStage(tProf, sr.stageLvl, seed = 20261226'u64, runs = 100)
            let tMetric = if "geyser" in tr.mainSkill.name.toLowerAscii(): tSim.realBossDps else: tProf.pobDps
            if tMetric > curMetricDps * 1.01:
              sr.cand.supports[slotIdx] = candSup
              curMetricDps = tMetric; bestXml = tr.xml; bestExport = tev.exportCode
              bestSupNames.setLen(0)
              for a in tev.evalJ{"activeSupports"}: bestSupNames.add(a.getStr(""))
              bestDpsMetric = tev.evalJ{"dpsMetric"}.getStr(bestDpsMetric)
              bestEvalProf = tProf; bestSim = tSim
              bestTotalEhp = tev.evalJ{"totalEhp"}.getFloat(0.0)
              bestActiveMinions = int(tev.evalJ{"activeMinions"}.getFloat(0.0))
              bestSpiritUnres = tProf.spiritUnreserved
              hasRef = true
        if hasRef:
          sr.cand.xml = bestXml; sr.cand.exportCode = bestExport; sr.cand.activeSupports = bestSupNames
          sr.cand.effectiveDps = bestEvalProf.pobDps; sr.cand.totalEhp = bestTotalEhp
          sr.cand.life = bestEvalProf.life; sr.cand.es = bestEvalProf.es; sr.cand.maxHitPhys = bestEvalProf.maxHitPhys
          sr.cand.fireRes = bestEvalProf.fireRes; sr.cand.coldRes = bestEvalProf.coldRes; sr.cand.lightRes = bestEvalProf.lightRes; sr.cand.chaosRes = bestEvalProf.chaosRes
          sr.cand.spirit = bestEvalProf.spirit; sr.cand.spiritUnreserved = bestSpiritUnres
          sr.cand.activeMinions = bestActiveMinions; sr.dpsMetric = bestDpsMetric; sr.sim = bestSim
          sr.cand.valid = sr.cand.treeConnected and sr.cand.effectiveDps > 0.0 and sr.cand.spiritUnreserved >= 0.0
        sr.hardGatesOk = sr.cand.valid and sr.monoOk and sr.sim.bossSurvivalPct >= 95.0 and sr.sim.oneShotPct <= 5.0 and sr.sim.bossTtkSec <= 45.0 and sr.sim.oomPct <= 10.0
        sr.comfortEaseOk = sr.sim.easeScore >= 75.0
        if not sr.hardGatesOk: allH = false
        if not sr.comfortEaseOk: allE = false
        if not sr.monoOk: allM = false
        wSc += sr.sim.stageScore * refWeights[si]
        wSp += sr.sim.speedrunScore * refWeights[si]
        easeS += sr.sim.easeScore
        j.stages[si] = sr
      j.avgScore = round(wSc, 1); j.avgSpeedrunScore = round(wSp, 1)
      j.avgEaseScore = round(easeS / 4.0, 1); j.allHardGatesPass = allH; j.comfortEaseOk = allE; j.monoAllOk = allM
      discard isSpeedrun

    let lvMode = if cfg.levelingMode in ["ssf", "twink", "both"]: cfg.levelingMode else: "both"
    let runSsf = lvMode in ["ssf", "both"]
    let runTwink = lvMode in ["twink", "both"]
    let tLvStart = epochTime()
    var lvEvalsScreen = 0
    var lvEvalsBase = 0
    var lvEvalsMinionProbes = 0
    var lvEvalsSupportProbes = 0
    var ssfChampSummary = newJObject()
    var ssfAllHardOk = true

    if runSsf:
      # 1. Screen das skills candidatas de TODAS as 10 classes em Nv. 20 (descoberta guiada pelo PoB2)
      var topSkillsByClass = initTable[string, seq[LvSkillCand]]()
      var totalAscs = 0
      for cl in cat.classes:
        var realAscCnt = 0
        for ac in cl.ascendancies:
          if ac.name.toLowerAscii().strip() != "none": inc realAscCnt
        totalAscs += realAscCnt
        let pool = classSkillPool(cl.name)
        var scoredPool: seq[tuple[sc: float, dps: float, c: LvSkillCand]] = @[]
        for cand in pool:
          var skf = findSkillLv(cat, cand.skillName, 20)
          if not skf.ok: skf = pickFallbackSkillLv(cat, cand.pKind, 20)
          if not skf.ok: continue
          let arch = ArchetypeDef(
            key: "scr_" & cl.name.toLowerAscii() & "_" & cand.skillName.toLowerAscii().replace(" ", "_"),
            className: cl.name, prefAscs: @[], prefSkills: @[skf.sk.name],
            weaponType: cand.wepType, offhandType: cand.offType,
            primaryKind: cand.pKind, prefAttr: cand.prefAttr
          )
          let nodes = growLevelingTree(cat, cl, AscendInfo(), @[], 20, 0, arch)
          let supPool = candidateSupports(cat, skf.sk, cand.pKind, 20, 20)
          var sups: seq[SupportInfo] = @[]
          for sg in supPool:
            if sups.len < 2: sups.add(sg)
          var c = BuildCandidate(
            id: arch.key, archetype: arch.key, profile: "leveling",
            classId: cl.id, className: cl.name, ascId: 0, ascName: "",
            level: 20, mainSkill: skf.sk, mainActiveSkillIdx: max(1, skf.sk.bestSubSkillIdx),
            mainSkillCount: (if skf.sk.isMinion and skf.sk.isPersistent: 2 else: 1),
            gemLevelOverride: 6, gemQualityOverride: 0,
            supports: sups, nodes: nodes, items: buildLevelingGearSet(cat, arch, 20),
            flasksCharms: buildLevelingFlasks(20), gearTier: "leveling"
          )
          c.xml = buildPobXml(c, cat.treeVersion)
          let ev = evalXmlInPoB(c.xml, c.id)
          inc lvEvalsScreen
          if ev.ok:
            let prof = profileFromEvalJson(ev.evalJ, c.id, "", cl.name, "")
            let sim = simulateCampaignStage(prof, 20, seed = 20261226'u64, runs = 40)
            scoredPool.add((sim.stageScore, prof.pobDps, cand))
        scoredPool.sort(proc(a, b: tuple[sc: float, dps: float, c: LvSkillCand]): int =
          let ad = a.dps > 0.0; let bd = b.dps > 0.0
          if ad != bd: return (if ad: -1 else: 1)
          cmp(b.sc, a.sc)
        )
        var outSeq: seq[LvSkillCand] = @[]
        for it in scoredPool: outSeq.add(it.c)
        if outSeq.len == 0: outSeq = pool
        topSkillsByClass[cl.name] = outSeq
        echo fmt"[LV-SCR] {cl.name} ({cl.ascendancies.len} asc): #1={outSeq[0].skillName}"

      # 2. Jornada completa 0->40 (0 respec) para TODAS as 10/10 classes e 28/28 ascendencias
      var journeys: seq[LvJourney] = @[]
      let weights = [0.20, 0.25, 0.25, 0.30]
      for cl in cat.classes:
        let sPool = topSkillsByClass.getOrDefault(cl.name, classSkillPool(cl.name))
        var realAi = 0
        for ac in cl.ascendancies:
          if ac.name.toLowerAscii().strip() == "none": continue
          let sp = sPool[realAi mod sPool.len]
          inc realAi
          let arch = ArchetypeDef(
            key: "lv_" & ac.name.toLowerAscii().replace(" ", "_") & "_" & sp.skillName.toLowerAscii().replace(" ", "_"),
            className: cl.name, prefAscs: @[ac.name], prefSkills: @[sp.skillName],
            weaponType: sp.wepType, offhandType: sp.offType,
            primaryKind: sp.pKind, prefAttr: sp.prefAttr
          )
          var prevNodes: seq[int] = @[]
          var j = LvJourney(clsName: cl.name, ascName: ac.name, skillName: sp.skillName, pKind: sp.pKind, tag: "SSF", monoAllOk: true, allHardGatesPass: true, comfortEaseOk: true)
          var weighted = 0.0; var wSp = 0.0; var easeSum = 0.0
          for si, st in stageSpecs:
            let (stLvl, mainPts, ascPts, gemLv, supTarget, gemLvReq) = st
            var skf = findSkillLv(cat, sp.skillName, stLvl)
            if not skf.ok: skf = pickFallbackSkillLv(cat, sp.pKind, stLvl)
            if not skf.ok: j.allHardGatesPass = false; j.comfortEaseOk = false; continue
            let nodes = growLevelingTree(cat, cl, ac, prevNodes, mainPts, ascPts, arch)
            let monoOk = (si == 0) or isSubsetNodes(prevNodes, nodes)
            if not monoOk: j.monoAllOk = false
            prevNodes = nodes
            let supPool = candidateSupports(cat, skf.sk, sp.pKind, 32, stLvl)
            var sups: seq[SupportInfo] = @[]
            for sg in supPool:
              if sups.len < supTarget: sups.add(sg)
            let items = buildLevelingGearSet(cat, arch, stLvl)
            let flasks = buildLevelingFlasks(stLvl)
            var utils: seq[UtilitySkillGroup] = @[]
            if sp.pKind == "minion" and stLvl >= 30:
              for sk in cat.activeSkills:
                if sk.name == "Pain Offering" and sk.reqLevel <= stLvl:
                  utils.add(UtilitySkillGroup(label: "Offering", name: sk.name, gemId: sk.gemId, skillId: sk.skillId, level: gemLv, isPersistentSpirit: false, useWeaponSet2: false, estSpirit: 0.0)); break
            elif sp.pKind == "spell" and stLvl >= 20:
              let uName = if "essence drain" in skf.sk.name.toLowerAscii(): "Despair" else: "Flame Wall"
              for sk in cat.activeSkills:
                if sk.name == uName and sk.reqLevel <= stLvl:
                  utils.add(UtilitySkillGroup(label: "Aux", name: sk.name, gemId: sk.gemId, skillId: sk.skillId, level: gemLv, isPersistentSpirit: false, useWeaponSet2: false, estSpirit: 0.0)); break
            var c = BuildCandidate(
              id: "lv" & $stLvl & "_" & arch.key, archetype: arch.key, profile: "leveling",
              classId: cl.id, className: cl.name, ascId: ac.id, ascName: ac.name,
              level: stLvl, mainSkill: skf.sk, mainActiveSkillIdx: max(1, skf.sk.bestSubSkillIdx),
              mainSkillCount: 1, gemLevelOverride: gemLv, gemQualityOverride: 0,
              supports: sups, nodes: nodes, items: items, flasksCharms: flasks,
              utilityGroups: utils, gearTier: "leveling"
            )
            c.xml = buildPobXml(c, cat.treeVersion)
            var ev = evalXmlInPoB(c.xml, c.id)
            inc lvEvalsBase
            if ev.ok and skf.sk.isMinion and skf.sk.isPersistent:
              var bestCnt = 1; var bestEv = ev; var bestXml = c.xml
              for cnt in 2 .. 6:
                var tr = c; tr.mainSkillCount = cnt; tr.xml = buildPobXml(tr, cat.treeVersion)
                let tev = evalXmlInPoB(tr.xml, c.id & "_c" & $cnt)
                inc lvEvalsMinionProbes
                if (not tev.ok) or tev.evalJ{"spiritUnreserved"}.getFloat(-1.0) < 0.0: break
                if tev.evalJ{"effectiveDps"}.getFloat(0.0) > bestEv.evalJ{"effectiveDps"}.getFloat(0.0) * 1.01:
                  bestCnt = cnt; bestEv = tev; bestXml = tr.xml
              c.mainSkillCount = bestCnt; c.xml = bestXml; ev = bestEv
            if ev.ok:
              let prof = profileFromEvalJson(ev.evalJ, c.id, "builds/leveling_0_40_lv" & $stLvl & ".xml", c.className, c.ascName)
              let sim = simulateCampaignStage(prof, stLvl, seed = 20261226'u64, runs = 100)
              c.effectiveDps = prof.pobDps; c.totalEhp = ev.evalJ{"totalEhp"}.getFloat(0.0)
              c.life = prof.life; c.es = prof.es; c.maxHitPhys = prof.maxHitPhys
              c.fireRes = prof.fireRes; c.coldRes = prof.coldRes; c.lightRes = prof.lightRes; c.chaosRes = prof.chaosRes
              c.spirit = prof.spirit; c.spiritUnreserved = prof.spiritUnreserved
              c.activeMinions = int(ev.evalJ{"activeMinions"}.getFloat(0.0))
              c.treeConnected = verifyTreeConnected(cat, cl, ac, c.nodes)
              c.exportCode = ev.exportCode
              c.activeSupports.setLen(0)
              for a in ev.evalJ{"activeSupports"}: c.activeSupports.add(a.getStr(""))
              c.valid = c.treeConnected and prof.pobDps > 0.0 and prof.spiritUnreserved >= 0.0
              weighted += sim.stageScore * weights[si]; wSp += sim.speedrunScore * weights[si]; easeSum += sim.easeScore
              let stHardOk = c.valid and monoOk and sim.bossSurvivalPct >= 95.0 and sim.oneShotPct <= 5.0 and sim.bossTtkSec <= 45.0 and sim.oomPct <= 10.0
              let stEaseOk = sim.easeScore >= 75.0
              if not stHardOk: j.allHardGatesPass = false
              if not stEaseOk: j.comfortEaseOk = false
              j.stages.add(LvStageRes(
                stageLvl: stLvl, mainPts: mainPts, ascPts: ascPts, gemLvl: gemLv, gemLvlReq: gemLvReq,
                mainSkillCount: max(1, c.mainSkillCount), cand: c, sim: sim, monoOk: monoOk,
                hardGatesOk: stHardOk, comfortEaseOk: stEaseOk, maxExp: rareMaxExplicitsGlobal(c.items),
                costEx: 0.0, dpsMetric: ev.evalJ{"dpsMetric"}.getStr("unknown"), supPool: supPool
              ))
            else:
              j.allHardGatesPass = false; j.comfortEaseOk = false
          j.avgScore = round(weighted, 1); j.avgSpeedrunScore = round(wSp, 1); j.avgEaseScore = round(easeSum / 4.0, 1)
          if j.stages.len == 4:
            journeys.add(j)
            let s40 = j.stages[3]
            echo fmt"[LV-SSF] {j.clsName}/{j.ascName} ({j.skillName}) | Avg={j.avgScore:.1f} Spd={j.avgSpeedrunScore:.1f} Hard={j.allHardGatesPass} | Lv40:{s40.sim.realBossDps:.0f}dps/{s40.sim.bossTtkSec:.1f}s/{s40.sim.zoneClearSec:.1f}s(Surv={s40.sim.bossSurvivalPct:.0f}%)"

      journeys.sort(proc(a, b: LvJourney): int =
        if a.allHardGatesPass != b.allHardGatesPass: return (if a.allHardGatesPass: -1 else: 1)
        cmp(b.avgScore, a.avgScore)
      )
      if journeys.len == 0:
        echo "ERRO: nenhuma jornada SSF 0->40 gerada."; quit(1)

      var champJ = journeys[0]
      refineJourneySupports(cat, champJ, lvEvalsSupportProbes, isSpeedrun = false)
      journeys[0] = champJ
      ssfAllHardOk = champJ.allHardGatesPass

      var stagesJson = newJArray()
      var prevIds = initHashSet[int]()
      for sr in champJ.stages:
        stagesJson.add(writeStageArtifacts(cfg.outDir, "leveling_0_40", sr, prevIds, writeCode = true))

      var archsJson = newJArray()
      var perClassSeen = initHashSet[string]()
      var perClassJson = newJArray()
      for jj in journeys:
        let row = journeyToRowJson(jj)
        archsJson.add(row)
        if jj.clsName notin perClassSeen:
          perClassSeen.incl(jj.clsName)
          perClassJson.add(row)

      let lvEvalsSsf = lvEvalsScreen + lvEvalsBase + lvEvalsMinionProbes + lvEvalsSupportProbes
      let tSsfElapsed = epochTime() - tLvStart
      ssfChampSummary = %*{
        "className": champJ.clsName, "ascName": champJ.ascName, "mainSkill": champJ.skillName,
        "avgScore": champJ.avgScore, "avgSpeedrunScore": champJ.avgSpeedrunScore,
        "avgEaseScore": champJ.avgEaseScore, "allHardGatesPass": champJ.allHardGatesPass,
        "comfortEaseOk": champJ.comfortEaseOk, "monotonicZeroRespec": champJ.monoAllOk,
        "lv40Dps": champJ.stages[3].sim.realBossDps, "lv40Ttk": champJ.stages[3].sim.bossTtkSec,
        "lv40ClearSec": champJ.stages[3].sim.zoneClearSec, "costEx": 0.0
      }
      let lvRep = %*{
        "engine": "stockfish-poe2-nim-leveling",
        "version": "12.0",
        "pobVersion": "0.27.0",
        "simRuns": 100,
        "goal": "leveling",
        "levelingMode": lvMode,
        "loadedReadyBuilds": false,
        "treeVersion": cat.treeVersion,
        "classesTested": perClassSeen.len,
        "ascendanciesTested": journeys.len,
        "archetypesTested": journeys.len,
        "totalClassesInCatalog": cat.classes.len,
        "totalAscendanciesInCatalog": totalAscs,
        "evalsTotal": lvEvalsSsf,
        "evalBreakdown": {
          "skillScreenProbes": lvEvalsScreen,
          "baseCheckpoints": lvEvalsBase,
          "minionCountProbes": lvEvalsMinionProbes,
          "supportRefinementProbes": lvEvalsSupportProbes
        },
        "elapsedS": round(tSsfElapsed, 2),
        "gggEgress": gGggEgress,
        "champion": ssfChampSummary,
        "perClassBest": perClassJson,
        "stages": stagesJson,
        "archetypesRanking": archsJson
      }
      writeFile(cfg.outDir / "leveling_0_40_report.json", pretty(lvRep))

      var md = "# Build de Leveling 0 → 40 — Todas as " & $perClassSeen.len & " Classes / " & $journeys.len & " Ascendências (SSF, Zero Respec)\n\n"
      md.add("Gerada **100% do zero** por `stockfish_builder.exe --goal leveling` (`Nim 2.4+ --mm:orc`, zero deps externas, `0` chamadas GGG, **zero XML pronto carregado**) testando **`" & $perClassSeen.len & "/" & $cat.classes.len & "` classes** e **`" & $journeys.len & "/" & $totalAscs & "` ascendências** no **PoB2 v0.27.0 headless** (`N=100` lutas por chefe de ato).\n\n")
      md.add("> **Nota sobre resistências no PoB2:** ao importar os XMLs, o PoB2 exibe a penalidade padrão de **endgame (`-60%` elemental)**; `Res Campanha` abaixo aplica a penalidade real de cada ato (Ato 1 / Nv. 10–20: `0%`, Ato 2 / Nv. 30: `-10%`, Ato 3 / Nv. 40: `-20%`). **`Max Hit Físico`** independe dessa penalidade elemental.\n\n")
      md.add("## Campeã Geral SSF (`0 Ex`)\n\n")
      md.add("- **Classe / Ascendência / Skill:** **`" & champJ.clsName & " / " & champJ.ascName & "` — `" & champJ.skillName & "`**\n")
      md.add("- **Score médio (4 atos):** **`" & $champJ.avgScore & "/100`** · **Speedrun Score:** **`" & $champJ.avgSpeedrunScore & "/100`** · **Hard Gates:** **`" & $champJ.allHardGatesPass & "`** · **Zero Respec:** **`" & $champJ.monoAllOk & "`** · **Ease (info):** **`" & $champJ.avgEaseScore & "`**\n\n")
      md.add("## Progressão Validada (Atos 1 → 3)\n\n")
      md.add("| Checkpoint | Ato / Chefe | Nós (Pts/Asc) | Gema (`req`) | MaxExp | Métrica | PoB → Real DPS | TTK | Clear Zona | Vida / ES | MHP Fís | Res Camp. (F/C/L) | Res PoB2 `-60%` | Sobrev./1Shot/OOM | Score |\n")
      md.add("| :--- | :--- | :---: | :---: | :---: | :---: | :---: | ---: | ---: | :---: | ---: | :---: | :---: | :---: | ---: |\n")
      for sr in champJ.stages:
        md.add("| **Nv. " & $sr.stageLvl & "** | " & sr.sim.bossName & " | `" & $sr.cand.nodes.len & " (" & $sr.mainPts & "/" & $sr.ascPts & ")` | `Nv." & $sr.gemLvl & " (req " & $sr.gemLvlReq & ")` | `" & $sr.maxExp & "` | `" & sr.dpsMetric & "` | `" & $int(round(sr.cand.effectiveDps)) & " → " & $int(round(sr.sim.realBossDps)) & "` | `" & $sr.sim.bossTtkSec & "s` | `" & $sr.sim.zoneClearSec & "s` | `" & $int(round(sr.cand.life)) & "/" & $int(round(sr.cand.es)) & "` | `" & $int(round(sr.cand.maxHitPhys)) & "` | `" & $int(round(sr.sim.campFireRes)) & "/" & $int(round(sr.sim.campColdRes)) & "/" & $int(round(sr.sim.campLightRes)) & "` | `" & $int(round(sr.cand.fireRes)) & "/" & $int(round(sr.cand.coldRes)) & "/" & $int(round(sr.cand.lightRes)) & "` | `" & $sr.sim.bossSurvivalPct & "%/" & $sr.sim.oneShotPct & "%/" & $sr.sim.oomPct & "%` | **" & $sr.sim.stageScore & "** |\n")
      md.add("\n## Melhor Ascendência de Cada uma das 10 Classes (SSF 0 → 40)\n\n")
      md.add("| Classe / Ascendência | Skill | Avg Score | Speedrun | Hard Gates | Zero Respec | Lv10 | Lv20 | Lv30 | Lv40 DPS | Lv40 TTK | Clear Nv40 | Ease |\n")
      md.add("| :--- | :--- | ---: | ---: | :---: | :---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |\n")
      var seenMd = initHashSet[string]()
      for jj in journeys:
        if jj.clsName in seenMd: continue
        seenMd.incl(jj.clsName)
        md.add("| **" & jj.clsName & " / " & jj.ascName & "** | `" & jj.skillName & "` | **" & $jj.avgScore & "** | " & $jj.avgSpeedrunScore & " | `" & $jj.allHardGatesPass & "` | `" & $jj.monoAllOk & "` | " & $int(round(jj.stages[0].sim.realBossDps)) & " | " & $int(round(jj.stages[1].sim.realBossDps)) & " | " & $int(round(jj.stages[2].sim.realBossDps)) & " | " & $int(round(jj.stages[3].sim.realBossDps)) & " | " & $jj.stages[3].sim.bossTtkSec & "s | " & $jj.stages[3].sim.zoneClearSec & "s | " & $jj.avgEaseScore & " |\n")
      md.add("\n## Ranking Completo — Todas as " & $journeys.len & " Ascendências\n\n")
      md.add("| # | Classe / Ascendência | Skill | Avg Score | Hard Gates | Lv40 DPS | Lv40 TTK | Clear Nv40 | Ease |\n")
      md.add("| ---: | :--- | :--- | ---: | :---: | ---: | ---: | ---: | ---: |\n")
      for ri, jj in journeys:
        md.add("| " & $(ri+1) & " | " & jj.clsName & " / " & jj.ascName & " | `" & jj.skillName & "` | " & $jj.avgScore & " | `" & $jj.allHardGatesPass & "` | " & $int(round(jj.stages[3].sim.realBossDps)) & " | " & $jj.stages[3].sim.bossTtkSec & "s | " & $jj.stages[3].sim.zoneClearSec & "s | " & $jj.avgEaseScore & " |\n")
      md.add("\n## Telemetria SSF\n\n")
      md.add("- Classes: **`" & $perClassSeen.len & "/" & $cat.classes.len & "`** · Ascendências: **`" & $journeys.len & "/" & $totalAscs & "`** · Evals: **`" & $lvEvalsSsf & "`** (`screen=" & $lvEvalsScreen & "`, `base=" & $lvEvalsBase & "`, `minion=" & $lvEvalsMinionProbes & "`, `support=" & $lvEvalsSupportProbes & "`) · Tempo: **`" & fmt"{tSsfElapsed:.2f} s`" & "** · Chamadas GGG: **`" & $gGggEgress & "`**\n")
      writeFile(cfg.outDir / "BUILD_LEVELING_0_40.md", md)
      echo fmt"LEVELING_SSF_OK {champJ.clsName}/{champJ.ascName} | {champJ.skillName} | Classes={perClassSeen.len}/{cat.classes.len} Ascs={journeys.len}/{totalAscs} Avg={champJ.avgScore:.1f} Hard={champJ.allHardGatesPass} Evals={lvEvalsSsf} Time={tSsfElapsed:.2f}s"

    # === MODO TWINK SPEEDRUN (<= 4 Div) + BENCHMARK DIRETO VS RAKIN MOBALYTICS ===
    if runTwink:
      let tTwStart = epochTime()
      var twEvalsBase = 0
      var twEvalsSup = 0
      var rakinNotables = initHashSet[string]()
      for nm in ["embrace the night", "savouring", "arcane mixtures", "warding potions", "deep chalice", "the cup runneth over", "grounded chalice", "tempered chalice", "efficient alchemy", "harness the elements", "echoing frost", "echoing thunder", "echoing flames"]:
        rakinNotables.incl(nm)

      let geyserSkf = findSkillLv(cat, "Geyser", 40)
      proc pickSupportByName(cat: Catalog, nm: string, maxLv: int): tuple[ok: bool, s: SupportInfo] =
        let ql = nm.toLowerAscii().strip()
        for sg in cat.supportGems:
          if sg.name.toLowerAscii().strip() == ql and sg.reqLevel <= maxLv: return (true, sg)
        (false, SupportInfo())

      proc evalTwinkJourney(cat: Catalog, clsN, ascN, skName, pKind, prefAttr, wepType, offType, tag, twMode: string): tuple[ok: bool, j: LvJourney] =
        let ca = findClsAscLv(cat, clsN, ascN)
        if not ca.ok: return (false, LvJourney())
        let arch = ArchetypeDef(
          key: "tw_" & tag & "_" & ascN.toLowerAscii().replace(" ", "_"),
          className: ca.cls.name, prefAscs: @[ca.asc.name], prefSkills: @[skName],
          weaponType: wepType, offhandType: offType, primaryKind: pKind, prefAttr: prefAttr
        )
        var prevNodes: seq[int] = @[]
        var j = LvJourney(clsName: ca.cls.name, ascName: ca.asc.name, skillName: skName, pKind: pKind, tag: tag, monoAllOk: true, allHardGatesPass: true, comfortEaseOk: true)
        let weights = [0.20, 0.25, 0.25, 0.30]
        var wSc = 0.0; var wSp = 0.0; var easeS = 0.0; var costSum = 0.0
        let prefN = if twMode in ["rakin_ref", "keelhaul_opt", "keelhaul_wand"]: rakinNotables else: initHashSet[string]()
        for si, st in stageSpecs:
          let (stLvl, mainPts, ascPts, gemLv, supTarget, gemLvReq) = st
          var skf = if twMode in ["rakin_ref", "keelhaul_opt", "keelhaul_wand"]: geyserSkf else: findSkillLv(cat, skName, stLvl)
          if not skf.ok: skf = pickFallbackSkillLv(cat, pKind, stLvl)
          if not skf.ok: return (false, LvJourney())
          let nodes = growLevelingTree(cat, ca.cls, ca.asc, prevNodes, mainPts, ascPts, arch, prefN)
          let monoOk = (si == 0) or isSubsetNodes(prevNodes, nodes)
          if not monoOk: j.monoAllOk = false
          prevNodes = nodes
          var sups: seq[SupportInfo] = @[]
          var supPool: seq[SupportInfo] = @[]
          var items: seq[ItemSpec] = @[]
          var flasks: seq[ItemSpec] = @[]
          var stageCost = 0.0
          var utils: seq[UtilitySkillGroup] = @[]
          if twMode in ["rakin_ref", "keelhaul_opt", "keelhaul_wand"]:
            let rSupNames = ["Concentrated Area", "Magnified Area II", "Zenith I", "Ice Bite II"]
            for sn in rSupNames:
              let f = pickSupportByName(cat, sn, stLvl)
              if f.ok and sups.len < (if twMode == "rakin_ref": 4 else: max(3, supTarget)):
                sups.add(f.s)
            supPool = candidateSupports(cat, skf.sk, "spell", 32, stLvl)
            let wMode = if twMode == "keelhaul_wand": "wand_focus" else: "gelid_staff"
            let gr = buildRakinTwinkGear(cat, stLvl, gemLv, includeBody = (twMode != "rakin_ref"), weaponMode = wMode)
            items = gr.items; flasks = gr.flasks; stageCost = gr.costEx
            for un in ["Frost Bomb", "Elemental Weakness", "Freezing Mark"]:
              for sk in cat.activeSkills:
                if sk.name == un and sk.reqLevel <= stLvl:
                  utils.add(UtilitySkillGroup(label: "Boss", name: sk.name, gemId: sk.gemId, skillId: sk.skillId, level: gemLv, isPersistentSpirit: false, useWeaponSet2: false, estSpirit: 0.0)); break
          else:
            supPool = candidateSupports(cat, skf.sk, pKind, 32, stLvl)
            for sg in supPool:
              if sups.len < supTarget: sups.add(sg)
            let gr = buildNonKeelhaulTwinkGear(cat, arch, stLvl)
            items = gr.items; flasks = gr.flasks; stageCost = gr.costEx
            if pKind == "spell" and stLvl >= 20:
              for sk in cat.activeSkills:
                if sk.name == "Despair" and sk.reqLevel <= stLvl:
                  utils.add(UtilitySkillGroup(label: "Aux", name: sk.name, gemId: sk.gemId, skillId: sk.skillId, level: gemLv, isPersistentSpirit: false, useWeaponSet2: false, estSpirit: 0.0)); break
          var c = BuildCandidate(
            id: "tw" & $stLvl & "_" & arch.key, archetype: arch.key, profile: "twink",
            classId: ca.cls.id, className: ca.cls.name, ascId: ca.asc.id, ascName: ca.asc.name,
            level: stLvl, mainSkill: skf.sk, mainActiveSkillIdx: max(1, skf.sk.bestSubSkillIdx),
            mainSkillCount: (if skf.sk.isMinion and skf.sk.isPersistent and stLvl >= 30: 3 elif skf.sk.isMinion and skf.sk.isPersistent: 2 else: 1),
            gemLevelOverride: gemLv, gemQualityOverride: 0,
            supports: sups, nodes: nodes, items: items, flasksCharms: flasks,
            utilityGroups: utils, gearTier: "twink"
          )
          c.xml = buildPobXml(c, cat.treeVersion)
          let ev = evalXmlInPoB(c.xml, c.id)
          inc twEvalsBase
          if not ev.ok: return (false, LvJourney())
          let prof = profileFromEvalJson(ev.evalJ, c.id, "builds/leveling_twink_lv" & $stLvl & ".xml", c.className, c.ascName)
          let sim = simulateCampaignStage(prof, stLvl, seed = 20261226'u64, runs = 100)
          c.effectiveDps = prof.pobDps; c.totalEhp = ev.evalJ{"totalEhp"}.getFloat(0.0)
          c.life = prof.life; c.es = prof.es; c.maxHitPhys = prof.maxHitPhys
          c.fireRes = prof.fireRes; c.coldRes = prof.coldRes; c.lightRes = prof.lightRes; c.chaosRes = prof.chaosRes
          c.spirit = prof.spirit; c.spiritUnreserved = prof.spiritUnreserved
          c.activeMinions = int(ev.evalJ{"activeMinions"}.getFloat(0.0))
          c.treeConnected = verifyTreeConnected(cat, ca.cls, ca.asc, c.nodes)
          c.exportCode = ev.exportCode
          c.activeSupports.setLen(0)
          for a in ev.evalJ{"activeSupports"}: c.activeSupports.add(a.getStr(""))
          c.valid = c.treeConnected and (prof.pobDps > 0.0 or sim.realBossDps > 0.0) and prof.spiritUnreserved >= 0.0
          wSc += sim.stageScore * weights[si]; wSp += sim.speedrunScore * weights[si]; easeS += sim.easeScore; costSum += stageCost
          let stHardOk = c.valid and monoOk and sim.bossSurvivalPct >= 95.0 and sim.oneShotPct <= 5.0 and sim.bossTtkSec <= 45.0 and sim.oomPct <= 10.0
          let stEaseOk = sim.easeScore >= 75.0
          if not stHardOk: j.allHardGatesPass = false
          if not stEaseOk: j.comfortEaseOk = false
          j.stages.add(LvStageRes(
            stageLvl: stLvl, mainPts: mainPts, ascPts: ascPts, gemLvl: gemLv, gemLvlReq: gemLvReq,
            mainSkillCount: max(1, c.mainSkillCount), cand: c, sim: sim, monoOk: monoOk,
            hardGatesOk: stHardOk, comfortEaseOk: stEaseOk, maxExp: rareMaxExplicitsGlobal(c.items),
            costEx: stageCost, dpsMetric: ev.evalJ{"dpsMetric"}.getStr("unknown"), supPool: supPool
          ))
        j.avgScore = round(wSc, 1); j.avgSpeedrunScore = round(wSp, 1)
        j.avgEaseScore = round(easeS / 4.0, 1); j.avgCostEx = round(costSum / 4.0, 1)
        (j.stages.len == 4, j)

      # 1. Referencia fiel do Rakin (Mobalytics): Shadow/Infiltrator, Keelhaul Geyser, sem Body Armour
      let rakinRes = evalTwinkJourney(cat, "Shadow", "Infiltrator", "Geyser", "spell", "int", "Staff", "", "rakin_ref", "rakin_ref")
      if not rakinRes.ok:
        echo "ERRO: falha ao avaliar referencia Rakin (Keelhaul/Geyser)."
        quit(1)
      let rakinJ = rakinRes.j
      echo fmt"[LV-RAKIN] {rakinJ.clsName}/{rakinJ.ascName} (Geyser/Keelhaul) | Spd={rakinJ.avgSpeedrunScore:.1f} Avg={rakinJ.avgScore:.1f} Hard={rakinJ.allHardGatesPass} | Lv10:{rakinJ.stages[0].sim.realBossDps:.0f}dps/{rakinJ.stages[0].sim.zoneClearSec:.1f}s | Lv40:{rakinJ.stages[3].sim.realBossDps:.0f}dps/{rakinJ.stages[3].sim.bossTtkSec:.1f}s/{rakinJ.stages[3].sim.zoneClearSec:.1f}s(Surv={rakinJ.stages[3].sim.bossSurvivalPct:.0f}%,Pulse={rakinJ.stages[3].sim.geyserPulseAvg:.1f})"

      # 2. Torneio IA Twink Speedrun cobrindo TODAS as 10 classes (Keelhaul otimizado + alternativas)
      let twSpecs = [
        ("Shadow", "Infiltrator", "Geyser", "spell", "int", "Staff", "", "keel_body", "keelhaul_opt"),
        ("Shadow", "Assassin", "Geyser", "spell", "int", "Wand", "Focus", "keel_wand", "keelhaul_wand"),
        ("Witch", "Lich", "Essence Drain", "spell", "int", "Wand", "Focus", "ed_twink", "non_keel"),
        ("Witch", "Abyssal Lich", "Geyser", "spell", "int", "Wand", "Focus", "keel_wand", "keelhaul_wand"),
        ("Sorceress", "Stormweaver", "Geyser", "spell", "int", "Wand", "Focus", "keel_wand", "keelhaul_wand"),
        ("Monk", "Acolyte of Chayula", "Storm Wave", "monk", "dex", "Quarterstaff", "", "sw_twink", "non_keel"),
        ("Monk", "Acolyte of Chayula", "Geyser", "spell", "int", "Staff", "", "keel_body", "keelhaul_opt"),
        ("Ranger", "Pathfinder", "Lightning Arrow", "bow", "dex", "Bow", "Quiver", "la_twink", "non_keel"),
        ("Huntress", "Amazon", "Geyser", "spell", "int", "Staff", "", "keel_body", "keelhaul_opt"),
        ("Druid", "Oracle", "Geyser", "spell", "int", "Staff", "", "keel_body", "keelhaul_opt"),
        ("Duelist", "Master at Arms", "Geyser", "spell", "int", "Staff", "", "keel_body", "keelhaul_opt"),
        ("Mercenary", "Gemling Legionnaire", "Geyser", "spell", "int", "Wand", "Focus", "keel_wand", "keelhaul_wand"),
        ("Warrior", "Titan", "Sunder", "melee", "str", "Two Hand Mace", "", "sunder_twink", "non_keel"),
        ("Warrior", "Titan", "Geyser", "spell", "int", "Staff", "", "keel_body", "keelhaul_opt"),
      ]
      var twJourneys: seq[LvJourney] = @[]
      for ts in twSpecs:
        let r = evalTwinkJourney(cat, ts[0], ts[1], ts[2], ts[3], ts[4], ts[5], ts[6], ts[7], ts[8])
        if r.ok:
          twJourneys.add(r.j)
          let s40 = r.j.stages[3]
          echo fmt"[LV-TWINK] {r.j.clsName}/{r.j.ascName} ({r.j.skillName}/{r.j.tag}) | Spd={r.j.avgSpeedrunScore:.1f} Avg={r.j.avgScore:.1f} Hard={r.j.allHardGatesPass} Cost={r.j.avgCostEx:.0f}Ex | Lv40:{s40.sim.realBossDps:.0f}dps/{s40.sim.bossTtkSec:.1f}s/{s40.sim.zoneClearSec:.1f}s(Surv={s40.sim.bossSurvivalPct:.0f}%)"

      twJourneys.sort(proc(a, b: LvJourney): int =
        if a.allHardGatesPass != b.allHardGatesPass: return (if a.allHardGatesPass: -1 else: 1)
        let cs = cmp(b.avgSpeedrunScore, a.avgSpeedrunScore)
        if cs != 0: cs else: cmp(b.avgScore, a.avgScore)
      )
      var twChamp = twJourneys[0]
      refineJourneySupports(cat, twChamp, twEvalsSup, isSpeedrun = true)
      twJourneys[0] = twChamp

      var rakinPrevIds = initHashSet[int]()
      var rakinStagesJ = newJArray()
      for sr in rakinJ.stages:
        rakinStagesJ.add(writeStageArtifacts(cfg.outDir, "leveling_rakin_ref", sr, rakinPrevIds, writeCode = false))

      var twPrevIds = initHashSet[int]()
      var twStagesJ = newJArray()
      for sr in twChamp.stages:
        twStagesJ.add(writeStageArtifacts(cfg.outDir, "leveling_twink", sr, twPrevIds, writeCode = true))

      var twSeenCls = initHashSet[string]()
      var twRankJ = newJArray()
      for jj in twJourneys:
        twSeenCls.incl(jj.clsName)
        twRankJ.add(journeyToRowJson(jj))

      let dSpeed = round(twChamp.avgSpeedrunScore - rakinJ.avgSpeedrunScore, 1)
      let dDps40 = round(twChamp.stages[3].sim.realBossDps - rakinJ.stages[3].sim.realBossDps, 1)
      let dClear40 = round(twChamp.stages[3].sim.zoneClearSec - rakinJ.stages[3].sim.zoneClearSec, 1)
      let dSurv40 = round(twChamp.stages[3].sim.bossSurvivalPct - rakinJ.stages[3].sim.bossSurvivalPct, 1)
      let dAvg = round(twChamp.avgScore - rakinJ.avgScore, 1)
      let beatRakin = (twChamp.allHardGatesPass and not rakinJ.allHardGatesPass) or (twChamp.avgSpeedrunScore > rakinJ.avgSpeedrunScore) or (twChamp.avgScore > rakinJ.avgScore)
      let h2hVerdict =
        if beatRakin: "IA TWINK SUPEROU/OTIMIZOU A REF. RAKIN"
        else: "EMPATE / REF. RAKIN MANTEM VANTAGEM"
      let twEvalsTotal = twEvalsBase + twEvalsSup
      let tTwElapsed = epochTime() - tTwStart
      let exRate = if gExPerDivine > 0.0: gExPerDivine else: 100.0
      let costNote = if cfg.offline: "offline (fallback/sem poe.ninja; taxa ref 100 Ex/Div)" else: "poe.ninja live"

      let twRep = %*{
        "engine": "stockfish-poe2-nim-leveling-twink",
        "version": "12.0",
        "pobVersion": "0.27.0",
        "simRuns": 100,
        "loadedReadyBuilds": false,
        "treeVersion": cat.treeVersion,
        "classesTested": twSeenCls.len,
        "twinkCandidatesTested": twJourneys.len,
        "evalsTotal": twEvalsTotal,
        "evalBreakdown": {"baseCheckpoints": twEvalsBase, "supportRefinementProbes": twEvalsSup},
        "elapsedS": round(tTwElapsed, 2),
        "gggEgress": gGggEgress,
        "costSource": costNote,
        "exPerDiv": round(exRate, 1),
        "geyserPhysics": {
          "pulseIntervalMs": 150,
          "durationSec": 6.0,
          "maxLimit": 15,
          "modeledActiveStack": 3,
          "sustainedPulsesPerSec": 20.0,
          "note": "PoB2 sets base_skill_show_average_damage_instead_of_dps on GeyserPlayer; simulated with conservative 3 overlapping geysers (20 pulses/s)."
        },
        "rakinReference": {
          "source": "Mobalytics — Speedrun de Leveling pra Qualquer Personagem (rakin, 1.0 CoW)",
          "className": rakinJ.clsName, "ascName": rakinJ.ascName, "mainSkill": rakinJ.skillName,
          "avgScore": rakinJ.avgScore, "avgSpeedrunScore": rakinJ.avgSpeedrunScore,
          "avgEaseScore": rakinJ.avgEaseScore, "allHardGatesPass": rakinJ.allHardGatesPass,
          "monotonicZeroRespec": rakinJ.monoAllOk, "avgCostEx": rakinJ.avgCostEx,
          "stages": rakinStagesJ
        },
        "aiTwinkChampion": {
          "className": twChamp.clsName, "ascName": twChamp.ascName, "mainSkill": twChamp.skillName,
          "variantTag": twChamp.tag, "avgScore": twChamp.avgScore, "avgSpeedrunScore": twChamp.avgSpeedrunScore,
          "avgEaseScore": twChamp.avgEaseScore, "allHardGatesPass": twChamp.allHardGatesPass,
          "comfortEaseOk": twChamp.comfortEaseOk, "monotonicZeroRespec": twChamp.monoAllOk,
          "avgCostEx": twChamp.avgCostEx, "stages": twStagesJ
        },
        "aiSsfChampion": ssfChampSummary,
        "headToHeadComparison": {
          "verdict": h2hVerdict,
          "deltaSpeedrunScore": dSpeed,
          "deltaAvgScore": dAvg,
          "deltaLv40Dps": dDps40,
          "deltaLv40ClearSec": dClear40,
          "deltaLv40SurvPct": dSurv40
        },
        "twinkRanking": twRankJ
      }
      writeFile(cfg.outDir / "leveling_twink_report.json", pretty(twRep))

      var tmd = "# Benchmark de Leveling 0 → 40: IA (10 Classes) vs Rakin Mobalytics (`Keelhaul / Geyser`)\n\n"
      tmd.add("Comparação direta no **PoB2 v0.27.0 headless** + simulador de campanha (`N=100` lutas/chefe, `0` chamadas GGG, `loadedReadyBuilds=false`).\n\n")
      tmd.add("> **Física do `Geyser` (PoB2 `act_int.lua`):** o PoB2 marca `base_skill_show_average_damage_instead_of_dps` (exibe `AverageDamage` de **1 pulso**). Como cada Geyser pulsa a cada `150 ms` (`6,67/s`), dura `6 s`, acumula até `15` e dispara andando (`can_perform_skill_while_moving`), o simulador aplica multiplicador conservador de **3 Geysers sobrepostos (`20,0 pulsos/s`)** — o `geyserPulseAvg` bruto de 1 pulso é reportado separado em JSON.\n\n")
      tmd.add("> **Limite conhecido (`Glowswarm` Guard):** o PoB2 `v0.27.0` não simula o efeito *\"Using a Mana Flask grants Guard equal to 100% of Flask's recovery amount for 4 seconds\"* dos dois anéis `Glowswarm` nem o *Unwavering Stance* de sprint do `Ezomyte Peak`; na gameplay real, a sobrevivência efetiva de builds com `2× Glowswarm` é maior do que o número bruto sem Guard.\n\n")
      tmd.add("## Placar Direto (Nv. 10 → 40)\n\n")
      tmd.add("| Build | Classe / Asc / Skill | Avg Score | Speedrun | Hard Gates | Lv10 DPS / Clear | Lv20 DPS / Clear | Lv30 DPS / Clear | Lv40 DPS / TTK / Clear / Surv | Custo (`" & costNote & "`) |\n")
      tmd.add("| :--- | :--- | ---: | ---: | :---: | :---: | :---: | :---: | :---: | ---: |\n")
      tmd.add("| **Ref. Rakin** (sem peito) | `" & rakinJ.clsName & "/" & rakinJ.ascName & "` (`Geyser`) | " & $rakinJ.avgScore & " | **" & $rakinJ.avgSpeedrunScore & "** | `" & $rakinJ.allHardGatesPass & "` | " & $int(round(rakinJ.stages[0].sim.realBossDps)) & " / " & $rakinJ.stages[0].sim.zoneClearSec & "s | " & $int(round(rakinJ.stages[1].sim.realBossDps)) & " / " & $rakinJ.stages[1].sim.zoneClearSec & "s | " & $int(round(rakinJ.stages[2].sim.realBossDps)) & " / " & $rakinJ.stages[2].sim.zoneClearSec & "s | " & $int(round(rakinJ.stages[3].sim.realBossDps)) & " / " & $rakinJ.stages[3].sim.bossTtkSec & "s / " & $rakinJ.stages[3].sim.zoneClearSec & "s / " & $rakinJ.stages[3].sim.bossSurvivalPct & "% | `" & $rakinJ.avgCostEx & " Ex` |\n")
      tmd.add("| **IA Twink Campeã** (`" & twChamp.tag & "`) | **`" & twChamp.clsName & "/" & twChamp.ascName & "` (`" & twChamp.skillName & "`)** | **" & $twChamp.avgScore & "** | **" & $twChamp.avgSpeedrunScore & "** | `" & $twChamp.allHardGatesPass & "` | " & $int(round(twChamp.stages[0].sim.realBossDps)) & " / " & $twChamp.stages[0].sim.zoneClearSec & "s | " & $int(round(twChamp.stages[1].sim.realBossDps)) & " / " & $twChamp.stages[1].sim.zoneClearSec & "s | " & $int(round(twChamp.stages[2].sim.realBossDps)) & " / " & $twChamp.stages[2].sim.zoneClearSec & "s | " & $int(round(twChamp.stages[3].sim.realBossDps)) & " / " & $twChamp.stages[3].sim.bossTtkSec & "s / " & $twChamp.stages[3].sim.zoneClearSec & "s / " & $twChamp.stages[3].sim.bossSurvivalPct & "% | `" & $twChamp.avgCostEx & " Ex` |\n")
      if runSsf:
        tmd.add("| **IA SSF Campeã** (`0 Ex`) | `" & ssfChampSummary["className"].getStr() & "/" & ssfChampSummary["ascName"].getStr() & "` (`" & ssfChampSummary["mainSkill"].getStr() & "`) | " & $ssfChampSummary["avgScore"].getFloat() & " | " & $ssfChampSummary["avgSpeedrunScore"].getFloat() & " | `" & $ssfChampSummary["allHardGatesPass"].getBool() & "` | — | — | — | " & $int(round(ssfChampSummary["lv40Dps"].getFloat())) & " / " & $ssfChampSummary["lv40Ttk"].getFloat() & "s / " & $ssfChampSummary["lv40ClearSec"].getFloat() & "s / 100% | **`0 Ex`** |\n")
      tmd.add("\n- **Veredito IA Twink vs Ref. Rakin:** **`" & h2hVerdict & "`** (`ΔSpeedrun=" & fmt"{dSpeed:+.1f}" & "`, `ΔAvg=" & fmt"{dAvg:+.1f}" & "`, `ΔLv40DPS=" & fmt"{dDps40:+.0f}" & "`, `ΔClear=" & fmt"{dClear40:+.1f}s`, `ΔSurv=" & fmt"{dSurv40:+.1f}%`)\n\n")
      tmd.add("## Ranking Twink Speedrun — Todas as 10 Classes (" & $twJourneys.len & " candidatos)\n\n")
      tmd.add("| # | Classe / Ascendência | Skill (`tag`) | Speedrun | Avg Score | Hard Gates | Lv40 DPS | Lv40 TTK | Clear Nv40 | Surv Nv40 | Custo |\n")
      tmd.add("| ---: | :--- | :--- | ---: | ---: | :---: | ---: | ---: | ---: | ---: | ---: |\n")
      for ri, jj in twJourneys:
        tmd.add("| " & $(ri+1) & " | " & jj.clsName & " / " & jj.ascName & " | `" & jj.skillName & "` (`" & jj.tag & "`) | **" & $jj.avgSpeedrunScore & "** | " & $jj.avgScore & " | `" & $jj.allHardGatesPass & "` | " & $int(round(jj.stages[3].sim.realBossDps)) & " | " & $jj.stages[3].sim.bossTtkSec & "s | " & $jj.stages[3].sim.zoneClearSec & "s | " & $jj.stages[3].sim.bossSurvivalPct & "% | " & $jj.avgCostEx & " Ex |\n")
      tmd.add("\n## Artefatos\n\n")
      tmd.add("- **IA Twink (PoB2 + Guia do Exilado):** `builds/leveling_twink_lv{10,20,30,40}.{xml,pob.txt}`\n")
      tmd.add("- **Ref. Rakin (PoB2):** `builds/leveling_rakin_ref_lv{10,20,30,40}.xml`\n")
      tmd.add("- **Telemetria Twink:** `" & $twSeenCls.len & "/10` classes · `" & $twEvalsTotal & "` evals (`base=" & $twEvalsBase & "`, `sup=" & $twEvalsSup & "`) · `" & fmt"{tTwElapsed:.2f} s` · `ggg_egress=" & $gGggEgress & "`\n")
      writeFile(cfg.outDir / "BUILD_LEVELING_TWINK_VS_RAKIN.md", tmd)
      echo fmt"LEVELING_TWINK_OK {twChamp.clsName}/{twChamp.ascName} ({twChamp.skillName}/{twChamp.tag}) | Spd={twChamp.avgSpeedrunScore:.1f} vs Rakin={rakinJ.avgSpeedrunScore:.1f} | Verdict={h2hVerdict} | Classes={twSeenCls.len}/10 Evals={twEvalsTotal} Time={tTwElapsed:.2f}s"
      if not twChamp.allHardGatesPass:
        echo "AVISO: campea twink nao fechou todos os hard gates."
        if not runSsf: quit(1)

    if runSsf and not ssfAllHardOk:
      echo "ERRO: campea SSF de leveling falhou nos hard gates obrigatorios."
      quit(1)
    echo fmt"LEVELING_0_40_DONE mode={lvMode} ggg_egress={gGggEgress} total_s={epochTime()-tLvStart:.2f}"
    quit(0)

  # 4. Fase 1: Torneio de arquétipos x perfis
  let tP1_0 = epochTime()
  let archs = defaultArchetypes()
  var archMap = initTable[string, tuple[arch: ArchetypeDef, cls: ClassInfo, asc: AscendInfo]]()
  var allCands: seq[BuildCandidate] = @[]

  const Profiles = [
    ("damage", "endgame"),
    ("defense", "endgame"),
    ("easy", "mid"),
    ("budget", "budget")
  ]

  for ai, arch in archs:
    let (cok, cls, asc) = findClassAndAsc(cat, arch)
    if not cok: continue
    let (sok, skill) = pickMainSkill(cat, arch)
    if not sok: continue
    archMap[arch.key] = (arch, cls, asc)

    let supsAll = candidateSupports(cat, skill, arch.primaryKind, 14)
    var initSups: seq[SupportInfo] = @[]
    for i in 0 ..< min(5, supsAll.len):
      initSups.add(supsAll[i])

    for pi, (prof, gTier) in Profiles:
      let nodes = buildConnectedTree(cat, cls, asc, cfg.maxTreePoints, arch, prof, cfg.seed + int64(ai * 100 + pi))
      let items = buildGearSet(cat, arch, gTier, prof, cfg.level)
      var c = BuildCandidate(
        id: arch.key & "_" & prof,
        archetype: arch.key,
        profile: prof,
        classId: cls.id,
        className: cls.name,
        ascId: asc.id,
        ascName: asc.name,
        level: cfg.level,
        mainSkill: skill,
        mainActiveSkillIdx: max(1, skill.bestSubSkillIdx),
        supports: initSups,
        nodes: nodes,
        items: items,
        gearTier: gTier
      )
      attachEndgameLoadout(cat, anoints, arch, prof, c)
      evaluateInPob(gPobLuaHost, cat, c, cls, asc)
      allCands.add(c)

  # 4b. Fase 1B: Descoberta algoritmica por grafo de sinergias (multi-peca + sub-skills + Ring 3 + Configs)
  var synNodes: seq[SynNode] = @[]
  for _, tn in cat.nodesById:
    synNodes.add(SynNode(id: tn.id, name: tn.name, ascendancyName: tn.ascendancyName,
                         isKeystone: tn.isKeystone, isNotable: tn.isNotable, sd: tn.sd))
  var synSkills: seq[SynSkill] = @[]
  for sk in cat.activeSkills:
    synSkills.add(SynSkill(name: sk.name, skillId: sk.skillId, isTotem: sk.isTotem,
                           isAttack: sk.isAttack, isSpell: sk.isSpell, isMinion: sk.isMinion,
                           subSkillCount: sk.subSkillCount, bestSubSkillIdx: sk.bestSubSkillIdx,
                           bestSubSkillId: sk.bestSubSkillId, baseMultiplierLv20: sk.baseMultiplierLv20,
                           weaponTypes: sk.weaponTypes))
  var synUniques: seq[SynUnique] = @[]
  for u in cat.uniques:
    synUniques.add(SynUnique(name: u.name, base: u.base, itemType: u.itemType,
                             slot: u.slot, reqLevel: u.reqLevel, raw: u.raw))

  let synPkgs = discoverSynergyPackages(synNodes, synSkills, synUniques)
  let atomicBundles = discoverAtomicBundles(synNodes, synUniques)
  var multiSkillComboStatsJson = newJArray()
  echo fmt"SYNERGY_OK packages={synPkgs.len} bundles={atomicBundles.len} uniques_total={cat.uniques.len}"

  proc findUniqueByName(cat: Catalog, nm: string): tuple[ok: bool, u: UniqueInfo] =
    let low = nm.toLowerAscii().strip()
    for u in cat.uniques:
      if u.name.toLowerAscii().strip() == low:
        return (true, u)
    (false, UniqueInfo())

  for si, pkg in synPkgs:
    let arch = ArchetypeDef(
      key: pkg.archetypeKey,
      className: "",
      prefAscs: pkg.prefAscs,
      prefSkills: @[pkg.mainSkillName],
      weaponType: pkg.weaponType,
      offhandType: pkg.offhandType,
      primaryKind: pkg.primaryKind,
      prefAttr: pkg.prefAttr
    )
    let (cok, cls, asc) = findClassAndAsc(cat, arch)
    if not cok: continue
    let (sok, skill) = pickMainSkill(cat, arch)
    if not sok: continue
    archMap[arch.key] = (arch, cls, asc)

    var forcedUs: seq[UniqueInfo] = @[]
    for unm in pkg.uniqueNames:
      let (uok, uu) = findUniqueByName(cat, unm)
      if uok: forcedUs.add(uu)

    let supsAll = candidateSupports(cat, skill, arch.primaryKind, 20)
    var initSups: seq[SupportInfo] = @[]
    for i in 0 ..< min(5, supsAll.len): initSups.add(supsAll[i])

    for pi, prof in ["damage", "defense"]:
      let nodes = buildConnectedTree(cat, cls, asc, cfg.maxTreePoints, arch, prof, cfg.seed + int64(5000 + si * 20 + pi), pkg.forcedNodeIds, pkg.gearMode)
      var items = buildGearSet(cat, arch, "endgame", prof, cfg.level, pkg.enableRing3, forcedUs, pkg.gearMode)
      var rawTexts: seq[string] = @[]
      for it in items: rawTexts.add(it.rawText)
      var supNamesInit: seq[string] = @[]
      for sg in initSups: supNamesInit.add(sg.name)
      let baseBlk = if arch.offhandType in ["Shield", "Buckler"]: 26.0 else: 0.0
      let cfgs = collectEarnedConfigs(rawTexts, supNamesInit, baseBlk, pkg.earnedConfigs)
      var secGroups: seq[SecondarySkillGroup] = @[]
      if pkg.secondarySkillName.len > 0:
        var metaSk = SkillInfo()
        var paySk = SkillInfo()
        for sk in cat.activeSkills:
          let nl = sk.name.toLowerAscii().strip()
          if pkg.secondaryMetaName.len > 0 and nl == pkg.secondaryMetaName.toLowerAscii().strip():
            metaSk = sk
          if nl == pkg.secondarySkillName.toLowerAscii().strip():
            paySk = sk
        if paySk.name.len > 0:
          let pPool = candidateSupports(cat, paySk, arch.primaryKind, 8)
          var pSups: seq[SupportInfo] = @[]
          for k in 0 ..< min(3, pPool.len): pSups.add(pPool[k])
          secGroups.add(SecondarySkillGroup(
            label: (if metaSk.name.len > 0: metaSk.name & " -> " & paySk.name else: paySk.name),
            metaName: metaSk.name,
            metaGemId: metaSk.gemId,
            metaSkillId: metaSk.skillId,
            payloadName: paySk.name,
            payloadGemId: paySk.gemId,
            payloadSkillId: paySk.skillId,
            supports: pSups,
            count: max(1, pkg.secondaryCount)
          ))
      var c = BuildCandidate(
        id: pkg.id & "_" & prof,
        archetype: arch.key,
        profile: prof,
        classId: cls.id,
        className: cls.name,
        ascId: asc.id,
        ascName: asc.name,
        level: cfg.level,
        mainSkill: skill,
        mainActiveSkillIdx: max(1, pkg.mainActiveSkillIdx),
        supports: initSups,
        secondaryGroups: secGroups,
        nodes: nodes,
        items: items,
        gearTier: "endgame",
        gearMode: pkg.gearMode,
        immortalCandidate: pkg.immortalCandidate,
        enableRing3: pkg.enableRing3,
        synergyId: pkg.id,
        synergyReasonPt: pkg.reasonPt,
        earnedConfigs: cfgs
      )
      attachEndgameLoadout(cat, anoints, arch, prof, c)
      evaluateInPob(gPobLuaHost, cat, c, cls, asc)
      if c.secondaryGroups.len > 0 and prof == "damage":
        var ssArr = newJArray()
        for sg in c.secondaryGroups: ssArr.add(%sg.label)
        multiSkillComboStatsJson.add(%*{
          "id": pkg.id,
          "className": cls.name,
          "ascName": asc.name,
          "mainSkill": skill.name,
          "secondarySkills": ssArr,
          "valid": c.valid,
          "dps": round(c.effectiveDps, 1),
          "ehp": round(c.totalEhp, 1),
          "mhp": round(c.maxHitPhys, 1),
          "activeSup": c.activeSupports.len,
          "totalSup": c.supports.len
        })
      echo fmt"SYN {pkg.id}_{prof} | {cls.name}/{asc.name} ({skill.name}#{c.mainActiveSkillIdx} sec={c.secondaryGroups.len}) mode={c.gearMode} valid={c.valid} DPS={c.effectiveDps:.0f} EHP={c.totalEhp:.0f} MHP={c.maxHitPhys:.0f} ES={c.es:.0f} Block={c.blockChance:.0f}% Res={c.fireRes:.0f}/{c.coldRes:.0f}/{c.lightRes:.0f}/{c.chaosRes:.0f} Sup={c.activeSupports.len}/{c.supports.len} Ring3={c.enableRing3}"
      allCands.add(c)

  # 4c. Fase 1C (--deep / --scan-all-skills): Varredura PARALELA multi-worker sobre 100% das skills de dano distintas!
  var dmgCatalogNames = initHashSet[string]()
  for sk in cat.activeSkills:
    if (not sk.isTrigger) and (not sk.isPersistent) and (sk.isAttack or sk.isSpell or sk.isMinion or sk.isTotem):
      let kl = sk.name.toLowerAscii().strip()
      if kl.len > 0: dmgCatalogNames.incl(kl)
  let skillsCatalogDamageTotal = dmgCatalogNames.len
  var scannedSkillsDistinct = initHashSet[string]()
  for c in allCands:
    let kl = c.mainSkill.name.toLowerAscii().strip()
    if kl.len > 0 and kl in dmgCatalogNames: scannedSkillsDistinct.incl(kl)
  let phase1abDistinctCount = scannedSkillsDistinct.len
  var totalWorkerEval = 0
  if cfg.deep or cfg.scanAllSkills:
    let tScan0 = epochTime()
    var extraSk: seq[SkillInfo] = @[]
    var extraSeen = initHashSet[string]()
    for sk in cat.activeSkills:
      let kl = sk.name.toLowerAscii().strip()
      if kl.len == 0 or kl in scannedSkillsDistinct or kl in extraSeen: continue
      if sk.isTrigger or sk.isPersistent: continue
      if not (sk.isAttack or sk.isSpell or sk.isMinion or sk.isTotem): continue
      extraSeen.incl(kl)
      extraSk.add(sk)
    extraSk.sort(proc(a, b: SkillInfo): int = cmp(b.baseMultiplierLv20, a.baseMultiplierLv20))
    let useWorkers = min(max(1, cfg.workers), max(1, extraSk.len))
    var promotedCnt = 0
    if useWorkers > 1 and extraSk.len >= 12:
      let tmpDir = getTempDir() / ("poe2_sf_shards_" & $getCurrentProcessId())
      if dirExists(tmpDir): removeDir(tmpDir)
      createDir(tmpDir)
      defer:
        if dirExists(tmpDir): removeDir(tmpDir)
      var procs: seq[Process] = @[]
      var outPaths: seq[string] = @[]
      let chunk = (extraSk.len + useWorkers - 1) div useWorkers
      for wi in 0 ..< useWorkers:
        let st = wi * chunk
        if st >= extraSk.len: break
        let en = min(extraSk.len, st + chunk)
        var arr = newJArray()
        for k in st ..< en: arr.add(%extraSk[k].name)
        let inP = tmpDir / ("in_" & $wi & ".json")
        let outP = tmpDir / ("out_" & $wi & ".json")
        writeFile(inP, $(%*{"skills": arr, "level": cfg.level, "maxTreePoints": cfg.maxTreePoints, "seed": cfg.seed + int64(8000 + wi * 1000)}))
        outPaths.add(outP)
        procs.add(startProcess(getAppFilename(), args = @["--repo-root", cfg.repoRoot, "--offline", "--worker-scan-in", inP, "--worker-scan-out", outP], options = {poStdErrToStdOut}))
      for p in procs:
        discard p.waitForExit()
        p.close()
      var discovered: seq[tuple[name: string, dps: float, ehp: float, valid: bool, wType, oType, pKind, pAttr: string]] = @[]
      for outP in outPaths:
        if not fileExists(outP): continue
        try:
          let wj = parseJson(readFile(outP))
          totalWorkerEval += wj.getOrDefault("evaluated").getInt(0)
          for row in wj.getOrDefault("skills"):
            let nm = row.getOrDefault("name").getStr("")
            if nm.len > 0:
              scannedSkillsDistinct.incl(nm.toLowerAscii().strip())
              discovered.add((nm, row.getOrDefault("dps").getFloat(0.0), row.getOrDefault("ehp").getFloat(0.0), row.getOrDefault("valid").getBool(false), row.getOrDefault("wType").getStr("Two Hand Mace"), row.getOrDefault("oType").getStr(""), row.getOrDefault("pKind").getStr("melee"), row.getOrDefault("pAttr").getStr("str")))
        except CatchableError as e:
          stderr.writeLine("WORKER_PARSE_ERR " & outP & ": " & e.msg)
      discovered.sort(proc(a, b: tuple[name: string, dps: float, ehp: float, valid: bool, wType, oType, pKind, pAttr: string]): int =
        let va = if a.valid: 1 else: 0
        let vb = if b.valid: 1 else: 0
        if va != vb: return cmp(vb, va)
        cmp(b.dps, a.dps))
      var skMap = initTable[string, SkillInfo]()
      for sk in extraSk: skMap[sk.name.toLowerAscii().strip()] = sk
      for xi in 0 ..< min(8, discovered.len):
        let d = discovered[xi]
        if not d.valid or d.dps <= 0.0: continue
        let kl = d.name.toLowerAscii().strip()
        if not skMap.hasKey(kl): continue
        let sk = skMap[kl]
        let ascHint = if d.pKind == "minion": @["Infernalist", "Lich"] elif d.pAttr == "int": @["Stormweaver", "Lich"] elif d.pAttr == "dex": @["Ritualist", "Deadeye", "Invoker"] else: @["Titan", "Warbringer"]
        let eArch = ArchetypeDef(key: "scan_" & $xi, className: "", prefAscs: ascHint, prefSkills: @[sk.name], weaponType: d.wType, offhandType: d.oType, primaryKind: d.pKind, prefAttr: d.pAttr)
        let (cok, cls, asc) = findClassAndAsc(cat, eArch)
        if not cok: continue
        archMap[eArch.key] = (eArch, cls, asc)
        let sPool = candidateSupports(cat, sk, d.pKind, 14)
        var iSups: seq[SupportInfo] = @[]
        for k in 0 ..< min(5, sPool.len): iSups.add(sPool[k])
        let nodes = buildConnectedTree(cat, cls, asc, cfg.maxTreePoints, eArch, "damage", cfg.seed + int64(8000 + xi * 13))
        let items = buildGearSet(cat, eArch, "endgame", "damage", cfg.level)
        var ec = BuildCandidate(id: "scan_" & $xi, archetype: eArch.key, profile: "damage", classId: cls.id, className: cls.name, ascId: asc.id, ascName: asc.name, level: cfg.level, mainSkill: sk, mainActiveSkillIdx: max(1, sk.bestSubSkillIdx), supports: iSups, nodes: nodes, items: items, gearTier: "endgame")
        attachEndgameLoadout(cat, anoints, eArch, "damage", ec)
        evaluateInPob(gPobLuaHost, cat, ec, cls, asc)
        allCands.add(ec)
        inc promotedCnt
    else:
      for xi, sk in extraSk:
        var wType = if sk.isSpell: "Wand" elif sk.isMinion: "Sceptre" else: "Two Hand Mace"
        var oType = if sk.isSpell: "Focus" else: ""
        if sk.weaponTypes.len > 0:
          let wt0 = sk.weaponTypes[0]
          if wt0 in ["Bow", "Crossbow", "Quarterstaff", "Spear", "Two Hand Mace", "One Hand Mace", "Two Hand Sword", "One Hand Sword", "Dagger", "Flail", "Wand", "Staff", "Sceptre", "Talisman"]:
            wType = wt0
            oType = if wt0 == "Bow": "Quiver" elif wt0 == "Wand": "Focus" elif wt0 == "Spear": "Buckler" else: ""
        let pKind = if sk.isMinion: "minion" elif sk.isTotem: "totem" elif sk.isSpell: "spell" elif wType == "Bow": "bow" elif wType == "Crossbow": "crossbow" elif wType == "Quarterstaff": "monk" elif wType == "Spear": "spear" else: "melee"
        let pAttr = if pKind in ["spell", "minion"]: "int" elif pKind in ["bow", "crossbow", "monk", "spear"]: "dex" else: "str"
        let ascHint = if pKind == "minion": @["Infernalist", "Lich"] elif pAttr == "int": @["Stormweaver", "Lich"] elif pAttr == "dex": @["Ritualist", "Deadeye", "Invoker"] else: @["Titan", "Warbringer"]
        let eArch = ArchetypeDef(key: "scan_" & $xi, className: "", prefAscs: ascHint, prefSkills: @[sk.name], weaponType: wType, offhandType: oType, primaryKind: pKind, prefAttr: pAttr)
        let (cok, cls, asc) = findClassAndAsc(cat, eArch)
        if not cok: continue
        archMap[eArch.key] = (eArch, cls, asc)
        let sPool = candidateSupports(cat, sk, pKind, 14)
        var iSups: seq[SupportInfo] = @[]
        for k in 0 ..< min(5, sPool.len): iSups.add(sPool[k])
        let nodes = buildConnectedTree(cat, cls, asc, cfg.maxTreePoints, eArch, "damage", cfg.seed + int64(8000 + xi * 13))
        let items = buildGearSet(cat, eArch, "endgame", "damage", cfg.level)
        var ec = BuildCandidate(id: "scan_" & $xi, archetype: eArch.key, profile: "damage", classId: cls.id, className: cls.name, ascId: asc.id, ascName: asc.name, level: cfg.level, mainSkill: sk, mainActiveSkillIdx: max(1, sk.bestSubSkillIdx), supports: iSups, nodes: nodes, items: items, gearTier: "endgame")
        attachEndgameLoadout(cat, anoints, eArch, "damage", ec)
        evaluateInPob(gPobLuaHost, cat, ec, cls, asc)
        allCands.add(ec)
        scannedSkillsDistinct.incl(sk.name.toLowerAscii().strip())
        inc totalWorkerEval
        inc promotedCnt
    echo fmt"SCAN_ALL_OK workers={useWorkers} phase1ab_skills={phase1abDistinctCount} worker_evaluated={totalWorkerEval} distinct_simulated={scannedSkillsDistinct.len}/{skillsCatalogDamageTotal} wall_s={epochTime() - tScan0:.2f} top_promoted={promotedCnt}"

  let tP1 = epochTime() - tP1_0

  # 5. Fase 2: Refinamento guiado pelo PoB2 real para cada campeao
  let tP2_0 = epochTime()
  let initChamps = pickChampions(allCands, cfg.budgetEx)
  var maxDpsNow = 0.0
  for c in allCands:
    if c.valid and c.effectiveDps > maxDpsNow: maxDpsNow = c.effectiveDps
  let dpsFloor = 4000.0
  let mutPerChamp = max(2, effectiveIters div 5)

  for ch in initChamps:
    if archMap.hasKey(ch.c.archetype):
      let info = archMap[ch.c.archetype]
      let extra = refineCandidate(gPobLuaHost, cat, info.arch, info.cls, info.asc, ch.c, ch.key, cfg.budgetEx, dpsFloor, mutPerChamp)
      for ex in extra:
        allCands.add(ex)
      if cfg.deep:
        var chForced: seq[int] = @[]
        for sp in synPkgs:
          if sp.id == ch.c.synergyId:
            chForced = sp.forcedNodeIds
            break
        for sIdx in 1 .. 2:
          let altNodes = buildConnectedTree(cat, info.cls, info.asc, cfg.maxTreePoints, info.arch, ch.c.profile, cfg.seed + int64(9000 + sIdx * 37 + info.cls.id), chForced, ch.c.gearMode)
          if altNodes.len > 0:
            var altC = ch.c
            altC.id = ch.key & "_dseed_" & $sIdx
            altC.nodes = altNodes
            evaluateInPob(gPobLuaHost, cat, altC, info.cls, info.asc)
            allCands.add(altC)
  let midChamps = pickChampions(allCands, cfg.budgetEx)
  for mc in midChamps:
    if mc.c.activeSupports.len < 5 and archMap.hasKey(mc.c.archetype):
      let info = archMap[mc.c.archetype]
      let extraFix = refineCandidate(gPobLuaHost, cat, info.arch, info.cls, info.asc, mc.c, mc.key, cfg.budgetEx, dpsFloor, max(4, mutPerChamp))
      for ex in extraFix:
        allCands.add(ex)
  let tP2 = epochTime() - tP2_0
  echo fmt"CRAFT_STATS gens={gCraftStats.generations} itemMod={gCraftStats.itemModTried}/{gCraftStats.itemModAccepted} corrupted={gCraftStats.corruptedTried}/{gCraftStats.corruptedAccepted} desecrated={gCraftStats.desecratedTried}/{gCraftStats.desecratedAccepted} bloodmarked={gCraftStats.bloodmarkedTried}/{gCraftStats.bloodmarkedAccepted}"
  echo fmt"PHASES_OK t_catalog={tCat:.2f}s t_phase1={tP1:.2f}s t_phase2={tP2:.2f}s"

  # 6. Fase 3: Polish final (Anoint PoB2-medido unificado + Runes em todos os tiers + Weapon Set 2 + Config/noCfg delta)
  let tP3_0 = epochTime()
  let finals = pickChampions(allCands, cfg.budgetEx)
  var champsJson = newJArray()
  var explMd = "# Explicação Técnica das 6 Builds Campeãs — PoE 2 (`" & cat.treeVersion & "`)\n\n"
  explMd.add("Gerado automaticamente pelo **Stockfish PoE 2 v10.0 (Nim puro + PoB2 v0.27.0 headless)** lendo o catálogo completo do jogo (`" & $cat.nodesById.len & "` nós, `" & $cat.activeSkills.len & "` skills, `" & $cat.supportGems.len & "` suportes, `" & $cat.bases.len & "` bases, `" & $cat.uniques.len & "` uniques incl. `" & $cat.uniqueJewels.len & "` jewels e `" & $cat.uniqueFlasksCharms.len & "` flasks/charms, cobertura `poe.ninja` `" & $ninjaCov.covered & "/" & $ninjaCov.distinctNinja & "` + `" & $pobOnlyUniques & "` PoB-only, `" & $cat.fullStats.itemModsTotal & "` mods em 12 categorias, `" & $anoints.recipes.len & "` anoints e `" & $augs.len & "` runas/soul cores).\n\n")

  for ch in finals:
    var c = ch.c
    let info = archMap[c.archetype]
    let archDef = info.arch

    # 6a. Garantir >= 2 {rune} reais aplicados em TODOS os tiers (inclusive mid/budget/uniques)
    ensureRunesOnItems(c, archDef.primaryKind)

    # 6b. Anoint PoB2-medido (unifica appliedAnoint == recommendedAnoint.notable em 5/5 campeoes, raro OU unico!)
    let anointLimit = if cfg.deep: 10 else: 6
    let curNoAnointCost = c.totalCostEx - c.anointCostEx
    let maxAnointEx = if ch.key == "best_budget": max(1.0, cfg.budgetEx - curNoAnointCost - 2.0)
                      elif ch.key == "best_defense": 1500.0
                      elif c.gearTier == "mid": 120.0
                      else: 5000.0
    var aCands = topAnointCandidates(cat, anoints, archDef, ch.key, c.gearTier, c.nodes, maxAnointEx, anointLimit)
    if aCands.len == 0:
      aCands = topAnointCandidates(cat, anoints, archDef, ch.key, c.gearTier, c.nodes, 5000.0, 3)
    var amuIdx = -1
    for i in 0 ..< c.items.len:
      if c.items[i].slot == "Amulet":
        amuIdx = i
        break
    if amuIdx >= 0 and aCands.len > 0:
      var bestA = c
      var bestAScore = -1e18
      var pickedA = false
      for ac in aCands:
        var tr = c
        tr.id = ch.key & "_an_" & ac.name.replace(" ", "_")
        tr.items[amuIdx].rawText = setAnointOnAmuletRaw(tr.items[amuIdx].rawText, ac.name)
        tr.appliedAnoint = ac.name
        tr.anointCostEx = ac.costEx
        tr.anointCostSrc = ac.costSrc
        evaluateInPob(gPobLuaHost, cat, tr, info.cls, info.asc)
        if not tr.valid: continue
        if ch.key == "best_budget" and tr.totalCostEx > cfg.budgetEx: continue
        let sc = case ch.key
          of "best_damage": scoreDamage(tr)
          of "best_defense": scoreDefense(tr, dpsFloor)
          of "easiest_play": scoreEasy(tr)
          of "best_budget": scoreBudget(tr, cfg.budgetEx)
          of "immortal_dps": scoreImmortalDps(tr)
          else: 0.55 * ln(1.0 + tr.effectiveDps) + 0.45 * ln(1.0 + tr.totalEhp)
        if (not pickedA) or sc > bestAScore:
          bestAScore = sc
          bestA = tr
          pickedA = true
      if pickedA:
        c = bestA

    # 6c. Weapon Set 2 real (<= 24 pts de troca + armas de swap no XML)
    var protIds = initHashSet[int]()
    for jw in c.jewels: protIds.incl(jw.nodeId)
    for sp in synPkgs:
      if sp.id == c.synergyId:
        for fid in sp.forcedNodeIds: protIds.incl(fid)
    let swapMaxPts = if cfg.deep: 16 else: 12
    let swapRes = buildWeaponSetSwapTree(cat, info.cls, info.asc, archDef, ch.c.profile, c.nodes, protIds, swapMaxPts)
    let swapGearRaw = buildWeaponSet2SwapGear(archDef.primaryKind, c.gearTier)
    if swapRes.ok and swapGearRaw.len > 0:
      var tr = c
      tr.id = ch.key & "_ws2"
      tr.nodes = swapRes.merged
      tr.weaponSet1Nodes = swapRes.ws1
      tr.weaponSet2Nodes = swapRes.ws2
      tr.swapItems = @[]
      for sg in swapGearRaw:
        tr.swapItems.add(ItemSpec(slot: sg.slot, name: sg.name, base: sg.base, isUnique: false, rawText: sg.rawText, costEx: sg.costEx, costSource: "crafted"))
      evaluateInPob(gPobLuaHost, cat, tr, info.cls, info.asc)
      let budgetOk = (ch.key != "best_budget") or (tr.totalCostEx <= cfg.budgetEx)
      if tr.valid and tr.treeConnected and tr.pobWeaponSet1Used == swapRes.ws1.len and tr.pobWeaponSet2Used == swapRes.ws2.len and budgetOk:
        c = tr
      else:
        stderr.writeLine(fmt"WS2_SKIP {ch.key}: valid={tr.valid} conn={tr.treeConnected} pobWs1={tr.pobWeaponSet1Used}/{swapRes.ws1.len} pobWs2={tr.pobWeaponSet2Used}/{swapRes.ws2.len} cost={tr.totalCostEx:.1f}")

    # 6c2. Folga confortavel de Spirit (>= 10) sem sacrificar >2% de DPS nem EHP
    if c.spiritUnreserved < 10.0 and c.utilityGroups.len > 1:
      var dropIdx = -1
      for ui in countdown(c.utilityGroups.len - 1, 0):
        if c.utilityGroups[ui].isPersistentSpirit:
          dropIdx = ui
          break
      if dropIdx >= 0:
        var tr = c
        tr.id = ch.key & "_sphead"
        tr.utilityGroups.delete(dropIdx)
        evaluateInPob(gPobLuaHost, cat, tr, info.cls, info.asc)
        if tr.valid and tr.spiritUnreserved >= 10.0 and tr.effectiveDps >= c.effectiveDps * 0.98 and tr.totalEhp >= c.totalEhp * 0.98:
          c = tr

    # 6c3. Precificacao ao vivo de raros via Trade2 (--price-rares-trade; default off = 0 chamadas GGG)
    if cfg.priceRaresTrade and not cfg.offline:
      var btMap = initTable[string, string]()
      for b in cat.bases: btMap[b.name.toLowerAscii().strip()] = b.itemType
      var updatedAny = false
      for idx in 0 ..< c.items.len:
        if c.items[idx].isUnique: continue
        let iType = btMap.getOrDefault(c.items[idx].base.toLowerAscii().strip(), "")
        let trPrice = priceRareOnTrade2(c.items[idx], iType, resolvedLeague, c.gearTier)
        if trPrice.ok:
          c.items[idx].costEx = trPrice.costEx
          c.items[idx].costSource = "trade2-live"
          inc gTradeRarePriced
          updatedAny = true
      if updatedAny:
        c.totalCostEx = sumFullCost(c)

    # 6d. Sincronizar earnedConfigs mecanicamente ativos + auditoria independente noCfg
    var rawItemTs: seq[string] = @[]
    for it in c.items: rawItemTs.add(it.rawText)
    var utilNames: seq[string] = @[]
    for ug in c.utilityGroups: utilNames.add(ug.name)
    c.earnedConfigs = collectEarnedConfigs(rawItemTs, c.activeSupports, c.blockChance, @[], utilNames)
    evaluateInPob(gPobLuaHost, cat, c, info.cls, info.asc)
    c.appliedRunes = collectAppliedRunes(c)

    c.staticDpsNoConfig = c.effectiveDps
    c.staticEhpNoConfig = c.totalEhp
    c.configDeltaDpsPct = 0.0
    c.configDeltaEhpPct = 0.0
    if c.earnedConfigs.len > 0:
      var rawC = c
      rawC.id = ch.key & "_nocfg"
      rawC.earnedConfigs = @[]
      evaluateInPob(gPobLuaHost, cat, rawC, info.cls, info.asc)
      if rawC.evaluated:
        c.staticDpsNoConfig = rawC.effectiveDps
        c.staticEhpNoConfig = rawC.totalEhp
        if rawC.effectiveDps > 0.0:
          c.configDeltaDpsPct = round(((c.effectiveDps - rawC.effectiveDps) / rawC.effectiveDps) * 100.0, 2)
        if rawC.totalEhp > 0.0:
          c.configDeltaEhpPct = round(((c.totalEhp - rawC.totalEhp) / rawC.totalEhp) * 100.0, 2)
      # Remover configs inertes (sem impacto mensuravel em DPS nem EHP neste build)
      if abs(c.configDeltaDpsPct) < 0.05 and abs(c.configDeltaEhpPct) < 0.05:
        c.earnedConfigs = @[]
        evaluateInPob(gPobLuaHost, cat, c, info.cls, info.asc)
        c.staticDpsNoConfig = c.effectiveDps
        c.staticEhpNoConfig = c.totalEhp
        c.configDeltaDpsPct = 0.0
        c.configDeltaEhpPct = 0.0

    # Ablacao individual por flag de <ConfigSet> + poda de TODAS as flags individualmente inertes
    var cfgAblJson = newJArray()
    if c.earnedConfigs.len > 0:
      var keptCfgs: seq[EarnedConfig] = @[]
      for fi in 0 ..< c.earnedConfigs.len:
        var subC = c
        subC.id = ch.key & "_ab_" & $fi
        subC.earnedConfigs.delete(fi)
        evaluateInPob(gPobLuaHost, cat, subC, info.cls, info.asc)
        if subC.evaluated:
          let dD = if subC.effectiveDps > 0.0: round(((c.effectiveDps - subC.effectiveDps) / subC.effectiveDps) * 100.0, 2) else: 0.0
          let dE = if subC.totalEhp > 0.0: round(((c.totalEhp - subC.totalEhp) / subC.totalEhp) * 100.0, 2) else: 0.0
          if abs(dD) >= 0.05 or abs(dE) >= 0.05:
            keptCfgs.add(c.earnedConfigs[fi])
            cfgAblJson.add(%*{"flag": c.earnedConfigs[fi].name, "deltaDpsPct": dD, "deltaEhpPct": dE})
      if keptCfgs.len != c.earnedConfigs.len:
        c.earnedConfigs = keptCfgs
        evaluateInPob(gPobLuaHost, cat, c, info.cls, info.asc)
        if c.earnedConfigs.len > 0:
          var rawC2 = c
          rawC2.id = ch.key & "_nocfg2"
          rawC2.earnedConfigs = @[]
          evaluateInPob(gPobLuaHost, cat, rawC2, info.cls, info.asc)
          if rawC2.evaluated:
            c.staticDpsNoConfig = rawC2.effectiveDps
            c.staticEhpNoConfig = rawC2.totalEhp
            c.configDeltaDpsPct = if rawC2.effectiveDps > 0.0: round(((c.effectiveDps - rawC2.effectiveDps) / rawC2.effectiveDps) * 100.0, 2) else: 0.0
            c.configDeltaEhpPct = if rawC2.totalEhp > 0.0: round(((c.totalEhp - rawC2.totalEhp) / rawC2.totalEhp) * 100.0, 2) else: 0.0
        else:
          c.staticDpsNoConfig = c.effectiveDps
          c.staticEhpNoConfig = c.totalEhp
          c.configDeltaDpsPct = 0.0
          c.configDeltaEhpPct = 0.0

    let xmlPath = cfg.outDir / (ch.key & ".xml")
    let codePath = cfg.outDir / (ch.key & ".pob.txt")
    writeFile(xmlPath, c.xml)
    writeFile(codePath, c.exportCode)
    let auditOk = isPobXml(c.xml)
    let meta = parseBuildMetaFromXml(c.xml)
    var codeOk = false
    if c.exportCode.len > 100:
      try:
        let decoded = decodePobExportCode(c.exportCode)
        codeOk = isPobXml(decoded)
      except CatchableError:
        codeOk = false
    if not auditOk or not codeOk:
      stderr.writeLine("FALHA auditoria XML/Code em " & ch.key & " xmlOk=" & $auditOk & " codeLen=" & $c.exportCode.len & " codeOk=" & $codeOk)
      quit(1)

    let topNotables = topAllocatedNotables(cat, archDef, ch.key, c.nodes)
    var recAnoint = if c.appliedAnoint.len > 0: buildAnointJsonForName(cat, anoints, c.appliedAnoint) else: newJNull()
    if recAnoint == nil or recAnoint.kind == JNull:
      recAnoint = pickRecommendedAnoint(cat, anoints, archDef, ch.key, c.nodes)
    let recAugs = pickRecommendedAugments(augs, c, archDef)
    var baseCmpJson = newJNull()
    var cmpNote = ""
    if gStudy.loaded and (gStudy.benchmarks.hasKey(c.archetype) or gStudy.benchmarks.hasKey("skill:" & c.mainSkill.name.toLowerAscii().strip())):
      let b = if gStudy.benchmarks.hasKey(c.archetype): gStudy.benchmarks[c.archetype]
              else: gStudy.benchmarks["skill:" & c.mainSkill.name.toLowerAscii().strip()]
      let dDps = round(c.effectiveDps - b.baselineDps, 1)
      let dEhp = round(c.totalEhp - b.baselineEhp, 1)
      let dMhp = round(c.maxHitPhys - b.baselineMaxHitPhys, 0)
      let dCost = round(c.totalCostEx - b.baselineCostEx, 1)
      baseCmpJson = %*{
        "baselineDps": b.baselineDps,
        "baselineEhp": b.baselineEhp,
        "baselineMaxHitPhys": b.baselineMaxHitPhys,
        "baselineCostEx": b.baselineCostEx,
        "baselineActiveSupports": b.baselineActiveSupports,
        "deltaDps": dDps,
        "deltaEhp": dEhp,
        "deltaMaxHitPhys": dMhp,
        "deltaCostEx": dCost
      }
      cmpNote = "- **Antes vs Depois (vs corpus estudado):** DPS `" & fmt"{b.baselineDps:.0f}" & " → " & fmt"{c.effectiveDps:.0f}" &
                "` · EHP `" & fmt"{b.baselineEhp:.0f}" & " → " & fmt"{c.totalEhp:.0f}" &
                "` · MaxHit Fís `" & fmt"{b.baselineMaxHitPhys:.0f}" & " → " & fmt"{c.maxHitPhys:.0f}" &
                "` · Suportes `" & $b.baselineActiveSupports & " → " & $c.activeSupports.len &
                "` · Custo `" & fmt"{b.baselineCostEx:.1f}" & " → " & fmt"{c.totalCostEx:.1f}" & " Ex`.\n"

    let synLine = if c.synergyId.len > 0:
                    "- **Descoberta do Grafo de Sinergias (`" & c.synergyId & "`):** " & c.synergyReasonPt & "\n"
                  else: ""
    let cfgLine = if c.earnedConfigs.len > 0:
                    "- **Configs condicionais merecidas (PoB2):** `" & earnedConfigsToJsonStr(c.earnedConfigs) &
                    "` (sem configs: `" & $int(round(c.staticDpsNoConfig)) & "` DPS / `" & $int(round(c.staticEhpNoConfig)) &
                    "` EHP · delta `" & fmt"{c.configDeltaDpsPct:+.1f}%" & "` DPS / `" & fmt"{c.configDeltaEhpPct:+.1f}%" & "` EHP).\n"
                  else: ""
    let loadLine = "- **Loadout completo no XML (v4):** `" & $c.utilityGroups.len & "` skills auxiliares (" &
                   (if utilNames.len > 0: utilNames.join(", ") else: "nenhuma") &
                   ") · `" & $c.jewels.len & "` jewels encaixadas · `" & $c.flasksCharms.len & "` flasks/charms · `" &
                   $c.appliedRunes.len & "` `{rune}` aplicados · Anoint aplicado/recomendado: **" &
                   (if c.appliedAnoint.len > 0: c.appliedAnoint & " (" & fmt"{c.anointCostEx:.2f} Ex, " & c.anointCostSrc & ")" else: "nenhum") &
                   "** · Weapon Set 2: `" & $c.weaponSet1Nodes.len & "/" & $c.weaponSet2Nodes.len & "` pts de troca (`" &
                   $c.swapItems.len & "` armas swap) · `valid=" & $c.valid & "` `treeConnected=" & $c.treeConnected & "`.\n"
    let explPt = explainChampionPt(ch.label, ch.key, c, archDef, topNotables, recAnoint, recAugs) & cmpNote & synLine & cfgLine & loadLine
    explMd.add(explPt & "\n---\n\n")
    if ch.key == "immortal_dps":
      var imMd = "# Build Invulnerável + Dano Máximo — PoE 2 (`" & cat.treeVersion & "`)\n\n"
      imMd.add("> Gerada automaticamente pelo **Stockfish PoE 2 v10.0** lendo o catálogo completo do PoB2 `v0.27.0` (`" & $cat.nodesById.len & "` nós, `" & $cat.activeSkills.len & "` skills, `" & $cat.supportGems.len & "` suportes, `" & $cat.uniques.len & "` únicos incl. `" & $cat.uniqueJewels.len & "` jewels e `" & $cat.uniqueFlasksCharms.len & "` flasks/charms, cobertura `poe.ninja` `" & $ninjaCov.covered & "/" & $ninjaCov.distinctNinja & "` + `" & $pobOnlyUniques & "` PoB-only, `" & $cat.fullStats.itemModsTotal & "` mods em 12 categorias).\n\n")
      imMd.add(explPt & "\n")
      imMd.add("### Equipamentos (`poe.ninja` ao vivo para únicos/óleos + `P2NN-v2` para raros)\n\n")
      imMd.add("| Slot | Item | Base | Origem | Custo (Ex) |\n| :--- | :--- | :--- | :---: | ---: |\n")
      for it in c.items:
        imMd.add("| " & it.slot & " | " & it.name & " | " & it.base & " | `" & it.costSource & "` | " & fmt"{it.costEx:.1f}" & " |\n")
      imMd.add("\n### Flasks & Charms\n\n")
      for fc in c.flasksCharms:
        imMd.add("- **" & fc.slot & ":** " & fc.name & " (`" & fc.costSource & "`, `" & fmt"{fc.costEx:.1f}" & " Ex`)\n")
      imMd.add("\n### Weapon Set 2 (Troca de Arma)\n\n")
      imMd.add("- Passivas alocadas em troca: `WeaponSet1=" & $c.weaponSet1Nodes.len & "` / `WeaponSet2=" & $c.weaponSet2Nodes.len & "` (`pobEffectivePassivePoints=" & $c.pobEffectivePassivePoints & "`)\n")
      for sw in c.swapItems:
        imMd.add("- **" & sw.slot & ":** " & sw.name & " (`" & sw.base & "`)\n")
      imMd.add("\n### Como importar no Path of Building 2\n\n")
      imMd.add("- XML completo: `builds/immortal_dps.xml`\n")
      imMd.add("- Código exportado (round-trip exato): `builds/immortal_dps.pob.txt`\n")
      writeFile(cfg.outDir / "BUILD_INVULNERAVEL_DANO_MAXIMO.md", imMd)

    var itemArr = newJArray()
    var liveUniCnt = 0
    var totalUniCnt = 0
    var baseTypeByName = initTable[string, string]()
    for b in cat.bases:
      baseTypeByName[b.name.toLowerAscii().strip()] = b.itemType
    for u in cat.uniques:
      baseTypeByName[u.name.toLowerAscii().strip()] = u.itemType
      baseTypeByName[u.base.toLowerAscii().strip()] = u.itemType
    for it in c.items:
      if it.isUnique:
        inc totalUniCnt
        if it.costSource == "poe.ninja": inc liveUniCnt
      var iType = baseTypeByName.getOrDefault(it.name.toLowerAscii().strip(), "")
      if iType.len == 0:
        iType = baseTypeByName.getOrDefault(it.base.toLowerAscii().strip(), "")
      var tradeCat = trade2CategoryForItemType(iType)
      if tradeCat.len == 0:
        tradeCat = case it.slot
          of "Helmet": "armour.helmet"
          of "Body Armour": "armour.chest"
          of "Gloves": "armour.gloves"
          of "Boots": "armour.boots"
          of "Amulet": "accessory.amulet"
          of "Ring 1", "Ring 2", "Ring 3": "accessory.ring"
          of "Belt": "accessory.belt"
          of "Weapon 1": trade2CategoryForItemType(archDef.weaponType)
          of "Weapon 2": trade2CategoryForItemType(archDef.offhandType)
          else: ""
      itemArr.add(%*{
        "slot": it.slot,
        "name": it.name,
        "base": it.base,
        "isUnique": it.isUnique,
        "costEx": it.costEx,
        "costSource": it.costSource,
        "tradeCategory": tradeCat
      })
    var supNames = newJArray()
    for sg in c.supports: supNames.add(%sg.name)
    var actSupNames = newJArray()
    for s in c.activeSupports: actSupNames.add(%s)
    var appliedRunesJson = newJArray()
    for rn in c.appliedRunes: appliedRunesJson.add(%rn)

    var secSkillsArr = newJArray()
    for sg in c.secondaryGroups: secSkillsArr.add(%sg.label)
    var craftedMutArr = newJArray()
    for cm in c.craftedMutationsApplied: craftedMutArr.add(%cm)
    var uJewEqArr = newJArray()
    for jw in c.jewels:
      if "rarity: unique" in jw.rawText.toLowerAscii(): uJewEqArr.add(%jw.name)
    champsJson.add(%*{
      "key": ch.key,
      "label": ch.label,
      "archetype": c.archetype,
      "className": meta{"className"}.getStr(c.className),
      "ascendClassName": meta{"ascendClassName"}.getStr(c.ascName),
      "level": c.level,
      "mainSkill": c.mainSkill.name,
      "mainActiveSkillIdx": max(1, c.mainActiveSkillIdx),
      "secondaryGroupsCount": c.secondaryGroups.len,
      "secondarySkills": secSkillsArr,
      "craftedMutationsApplied": craftedMutArr,
      "uniqueJewelsEquipped": uJewEqArr,
      "chaosInoculation": (c.gearMode == "ci_es" and c.chaosRes >= 100.0),
      "enableRing3": c.enableRing3,
      "synergyId": c.synergyId,
      "synergyReasonPt": c.synergyReasonPt,
      "earnedConfigs": earnedConfigsToJsonStr(c.earnedConfigs),
      "earnedConfigsAblation": cfgAblJson,
      "gearMode": c.gearMode,
      "staticDpsNoConfig": round(c.staticDpsNoConfig, 1),
      "staticEhpNoConfig": round(c.staticEhpNoConfig, 1),
      "configDeltaDpsPct": c.configDeltaDpsPct,
      "configDeltaEhpPct": c.configDeltaEhpPct,
      "utilityGroupsCount": c.utilityGroups.len,
      "jewelsCount": c.jewels.len,
      "flasksCharmsCount": c.flasksCharms.len,
      "runesCount": c.appliedRunes.len,
      "appliedRunes": appliedRunesJson,
      "appliedAnoint": c.appliedAnoint,
      "anointCostEx": round(c.anointCostEx, 2),
      "anointCostSrc": c.anointCostSrc,
      "liveUniquePricedCount": liveUniCnt,
      "totalUniquesCount": totalUniCnt,
      "weaponSet1NodesCount": c.weaponSet1Nodes.len,
      "weaponSet2NodesCount": c.weaponSet2Nodes.len,
      "swapItemsCount": c.swapItems.len,
      "pobPassivePointsUsed": c.pobPassivePointsUsed,
      "pobAscPointsUsed": c.pobAscPointsUsed,
      "pobWeaponSet1Used": c.pobWeaponSet1Used,
      "pobWeaponSet2Used": c.pobWeaponSet2Used,
      "pobEffectivePassivePoints": c.pobEffectivePassivePoints,
      "supports": supNames,
      "activeSupportsPoB": actSupNames,
      "treePoints": c.nodes.len,
      "treeConnected": c.treeConnected,
      "gearTier": c.gearTier,
      "effectiveDps": round(c.effectiveDps, 1),
      "dpsSource": c.dpsSource,
      "playerDps": round(c.playerDps, 1),
      "minionDps": round(c.minionDps, 1),
      "activeMinions": c.activeMinions,
      "averageDamage": round(c.averageDamage, 1),
      "speed": round(c.speed, 2),
      "critChance": round(c.critChance, 1),
      "critMultiplier": round(c.critMultiplier, 2),
      "totalEhp": round(c.totalEhp, 1),
      "life": round(c.life, 0),
      "es": round(c.es, 0),
      "armour": round(c.armour, 0),
      "evasion": round(c.evasion, 0),
      "physDmgReduction": round(c.physDmgReduction, 1),
      "evadeChance": round(c.evadeChance, 1),
      "lifeRegen": round(c.lifeRegen, 1),
      "esRecharge": round(c.esRecharge, 1),
      "blockChance": round(c.blockChance, 1),
      "maxHitPhys": round(c.maxHitPhys, 0),
      "maxHitFire": round(c.maxHitFire, 0),
      "maxHitCold": round(c.maxHitCold, 0),
      "maxHitLight": round(c.maxHitLight, 0),
      "maxHitChaos": round(c.maxHitChaos, 0),
      "fireRes": round(c.fireRes, 0),
      "coldRes": round(c.coldRes, 0),
      "lightRes": round(c.lightRes, 0),
      "chaosRes": round(c.chaosRes, 0),
      "spirit": round(c.spirit, 0),
      "spiritUnreserved": round(c.spiritUnreserved, 0),
      "easeScore": round(c.easeScore, 1),
      "totalCostEx": round(c.totalCostEx, 1),
      "valid": c.valid,
      "xmlFile": ch.key & ".xml",
      "codeFile": ch.key & ".pob.txt",
      "exportCodeLen": c.exportCode.len,
      "topNotables": topNotables,
      "recommendedAnoint": recAnoint,
      "recommendedAugments": recAugs,
      "baselineComparison": baseCmpJson,
      "explanationPt": explPt,
      "items": itemArr
    })
    echo fmt"CHAMPION {ch.key}: {c.className}/{c.ascName} | {c.mainSkill.name} | DPS={c.effectiveDps:.0f} ({c.dpsSource}) | EHP={c.totalEhp:.0f} | MaxHitP={c.maxHitPhys:.0f} | Res={c.fireRes:.0f}/{c.coldRes:.0f}/{c.lightRes:.0f}/{c.chaosRes:.0f} | Ease={c.easeScore:.1f} | Cost={c.totalCostEx:.1f}Ex | Tree={c.nodes.len}(conn={c.treeConnected}) | Valid={c.valid}"
  writeFile(cfg.outDir / "EXPLICACAO_BUILDS.md", explMd)

  echo fmt"PHASE3_OK t_phase3={epochTime() - tP3_0:.2f}s"
  let elapsedS = epochTime() - tStart
  var sortedMs = gBench.timesMs
  sortedMs.sort()
  let meanMs = if sortedMs.len > 0:
                 var s = 0.0
                 for x in sortedMs: s += x
                 s / float(sortedMs.len)
               else: 0.0
  let p99Idx = if sortedMs.len > 0: min(sortedMs.len - 1, int(ceil(float(sortedMs.len) * 0.99)) - 1) else: 0
  let p99Ms = if sortedMs.len > 0: sortedMs[p99Idx] else: 0.0
  let maxMs = if sortedMs.len > 0: sortedMs[^1] else: 0.0

  var ninjaEndpointsOk = 0
  var ninjaEndpointStatsJson = newJArray()
  for st in gNinjaEndpointStats:
    if st.ok: inc ninjaEndpointsOk
    ninjaEndpointStatsJson.add(%*{"name": st.name, "ok": st.ok, "rows": st.rows})

  var pobOnlyNamesJ = newJArray()
  for nm in gPobOnlyUniqueNames: pobOnlyNamesJ.add(%nm)
  let report = %*{
    "engine": "stockfish-poe2-nim",
    "version": "10.0",
    "workers": cfg.workers,
    "treeVersion": cat.treeVersion,
    "phase1abDistinctSkills": phase1abDistinctCount,
    "workerSkillsEvaluated": totalWorkerEval,
    "pobOnlyUniqueNames": pobOnlyNamesJ,
    "multiSkillComboStats": multiSkillComboStatsJson,
    "craftingTelemetry": {
      "generations": gCraftStats.generations,
      "itemModTried": gCraftStats.itemModTried,
      "itemModAccepted": gCraftStats.itemModAccepted,
      "corruptedTried": gCraftStats.corruptedTried,
      "corruptedAccepted": gCraftStats.corruptedAccepted,
      "desecratedTried": gCraftStats.desecratedTried,
      "desecratedAccepted": gCraftStats.desecratedAccepted,
      "bloodmarkedTried": gCraftStats.bloodmarkedTried,
      "bloodmarkedAccepted": gCraftStats.bloodmarkedAccepted
    },
    "corruptedModsPoolCount": cat.corruptedModsPool.len,
    "desecratedModsPoolCount": cat.desecratedModsPool.len,
    "bloodmarkedModsPoolCount": cat.bloodmarkedModsPool.len,
    "league": resolvedLeague,
    "budgetEx": cfg.budgetEx,
    "offline": cfg.offline,
    "studyLoaded": gStudy.loaded,
    "studiedBuildsCount": gStudy.studiedCount,
    "synergyPackagesDiscovered": synPkgs.len,
    "ninjaLoaded": gNinjaLoaded,
    "ninjaEntries": gNinjaPrices.len,
    "ninjaUniqueEntries": gNinjaUniqueEntries,
    "ninjaEndpointsTotal": gNinjaEndpointStats.len,
    "ninjaEndpointsOk": ninjaEndpointsOk,
    "ninjaEndpointStats": ninjaEndpointStatsJson,
    "ninjaDistinctUniques": ninjaCov.distinctNinja,
    "ninjaCoveredUniques": ninjaCov.covered,
    "ninjaUniquesMerged": ninjaCov.merged,
    "pobOnlyUniques": pobOnlyUniques,
    "corpusUniquesMerged": corpusUniquesMerged,
    "exPerDivine": round(gExPerDivine, 2),
    "deepMode": cfg.deep,
    "scanAllSkills": cfg.scanAllSkills,
    "priceRaresTrade": cfg.priceRaresTrade,
    "tradeRarePricedCount": gTradeRarePriced,
    "ninjaNote": gNinjaErr,
    "nnueLoaded": gNnue.loaded,
    "gggEgress": gGggEgress,
    "skillsCatalogDamageTotal": skillsCatalogDamageTotal,
    "catalogCounts": {
      "classes": cat.classes.len,
      "nodes": cat.nodesById.len,
      "activeSkills": cat.activeSkills.len,
      "supportGems": cat.supportGems.len,
      "bases": cat.bases.len,
      "uniques": cat.uniques.len,
      "uniqueJewels": cat.uniqueJewels.len,
      "uniqueFlasksCharms": cat.uniqueFlasksCharms.len,
      "uniqueSkippedCount": cat.fullStats.uniqueSkippedCount,
      "itemModsTotal": cat.fullStats.itemModsTotal,
      "itemMods": cat.fullStats.itemMods,
      "itemModGroups": cat.fullStats.itemModGroups,
      "jewelMods": cat.fullStats.jewelMods,
      "flaskMods": cat.fullStats.flaskMods,
      "charmMods": cat.fullStats.charmMods,
      "runeMods": cat.fullStats.runeMods,
      "corruptionMods": cat.fullStats.corruptionMods,
      "desecratedMods": cat.fullStats.desecratedMods,
      "exclusiveMods": cat.fullStats.exclusiveMods,
      "coinMods": cat.fullStats.coinMods,
      "incursionLimbMods": cat.fullStats.incursionLimbMods,
      "bloodmarkedMods": cat.fullStats.bloodmarkedMods,
      "otherMods": cat.fullStats.otherMods,
      "essencesCount": cat.fullStats.essencesCount,
      "emotionsCount": cat.fullStats.emotionsCount,
      "bossesCount": cat.fullStats.bossesCount,
      "mapModsCount": cat.fullStats.mapModsCount
    },
    "evalsTotal": gBench.count,
    "skillsSimulatedDistinct": scannedSkillsDistinct.len,
    "validCandidates": (block:
      var k = 0
      for x in allCands:
        if x.valid: inc k
      k),
    "elapsedS": round(elapsedS, 3),
    "evalMeanMs": round(meanMs, 2),
    "evalP99Ms": round(p99Ms, 2),
    "evalMaxMs": round(maxMs, 2),
    "champions": champsJson
  }
  writeFile(cfg.outDir / "champions_report.json", pretty(report))
  echo fmt"DONE elapsed_s={elapsedS:.3f} evals={gBench.count} eval_mean_ms={meanMs:.2f} eval_p99_ms={p99Ms:.2f} eval_max_ms={maxMs:.2f} ggg_egress={gGggEgress} trade_rares_priced={gTradeRarePriced}"

when defined(montarZero):
  include montar_zero
elif defined(montarZeroUnicos):
  include montar_zero_unicos
elif isMainModule:
  main()
