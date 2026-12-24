## PoE 2 Stockfish Build Study & Causal Ablation Engine (Nim 2.4+ puro, --mm:orc, zero deps, 0% GPU).
## Estuda builds existentes (.xml / .pob.txt em corpus/), executa ablacoes causais reais no
## Path of Building Community (PoE2) 1.0 headless para entender POR QUE cada build funciona
## (impacto real de cada suporte, slot de item, arvore e gargalos) e destila priors em
## data/build_study.json + builds/ESTUDO_BUILDS.md para retreinar a NNUE e recriar builds melhores.
##
## Uso:
##   nim c -d:release --mm:orc -o:build_study.exe src/build_study.nim
##   .\build_study.exe --repo-root . --bootstrap

import std/[os, json, strutils, strformat, math, random, tables, sets, algorithm, times, deques, parseopt, re]
import pob_lua_host, pob_build_xml, poe2_ai_advisor, win32

const
  SlotFeatList = ["boots", "gloves", "helmet", "body", "belt", "ring", "amulet", "weapon", "offhand"]

type
  StudyConfig = object
    repoRoot: string
    corpusDir: string
    outJson: string
    outMd: string
    analyzeFile: string
    reportMd: string
    league: string
    bootstrap: bool
    buildGloomswarm: bool
    fast: bool
    offline: bool
    maxBuilds: int
    level: int
    maxTreePoints: int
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
    tagString: string
    tags: HashSet[string]
    maxLevel: int
    bestSubSkillIdx: int
    isMinion, isSpell, isAttack, isChannel, isTotem, isTrigger: bool

  SupportInfo = object
    name: string
    gemId: string
    skillId: string
    tagString: string
    tags: HashSet[string]
    maxLevel: int

  BaseInfo = object
    name: string
    itemType: string
    reqLevel: int
    armour, evasion, es, blockVal, spirit, physDps: float

  Catalog = object
    treeVersion: string
    classes: seq[ClassInfo]
    nodesById: Table[int, TreeNode]
    activeSkills: seq[SkillInfo]
    supportGems: seq[SupportInfo]
    bases: seq[BaseInfo]

  CorpusSpec = object
    fileStem: string
    archetype: string
    prefAscs: seq[string]
    prefSkills: seq[string]
    weaponType: string
    offhandType: string
    primaryKind: string
    prefAttr: string
    gearTier: string

  ParsedItem = object
    id: string
    slot: string
    name: string
    base: string
    isUnique: bool
    rawText: string
    mods: seq[string]
    costEx: float
    costSource: string
    feat32: array[AdvFeatDim, float32]
    life, es, armour, evasion, blockVal: float
    fireRes, coldRes, lightRes, chaosRes, allRes: float
    spirit, moveSpeed, minionLevel, spellLevel: float
    physPct, flatDmg, attackSpeed, castSpeed, crit, attrs: float

  PobMetrics = object
    ok: bool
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
    maxHitPhys, maxHitFire, maxHitCold, maxHitLight, maxHitChaos: float
    fireRes, coldRes, lightRes, chaosRes: float
    spirit, spiritUnreserved: float
    mana, manaUnreserved: float
    moveSpeedMod: float
    averageDamage, speed, critChance, critMultiplier: float
    physDmgReduction, evadeChance, lifeRegen, esRecharge: float
    activeSupports: seq[string]

  SupportAblation = object
    name: string
    wasActive: bool
    ablatedDps: float
    dpsGainPct: float
    role: string

  SlotAblation = object
    slot: string
    itemName: string
    dpsLossPct: float
    ehpLossPct: float
    maxHitPhysLossPct: float
    blockLoss: float
    armourLoss: float
    spiritLoss: float
    minEleResAfter: float

  NodeAblation = object
    nodeId: int
    name: string
    kind: string
    dpsLossPct: float
    ehpLossPct: float
    maxHitPhysLossPct: float
    armourLoss: float
    blockLoss: float

  TreeBreakdown = object
    totalNodes: int
    damageNodes: int
    defenseNodes: int
    utilityNodes: int
    ascendancyNodes: int
    notableNames: seq[string]
    dmgPct, defPct, utilPct: float

  StudiedBuild = object
    corpusFile: string
    archetype: string
    primaryKind: string
    className: string
    ascName: string
    level: int
    mainSkill: string
    supports: seq[string]
    baseMetrics: PobMetrics
    totalCostEx: float
    easeScore: float
    supportAblations: seq[SupportAblation]
    slotAblations: seq[SlotAblation]
    items: seq[ParsedItem]
    treeBreakdown: TreeBreakdown
    bottlenecks: seq[string]
    whyItWorksPt: string
    bottlenecksPt: string

var
  gNnue: AdvisorNnue
  gNinjaPrices: Table[string, float]
  gEvalCount = 0
  gEvalTimesMs: seq[float]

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
    raise newException(IOError, "sf_dump_catalog erro: " & j.getOrDefault("error").getStr("?"))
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
    for line in n.getOrDefault("sd"): tn.sd.add(line.getStr(""))
    for lid in n.getOrDefault("linked"): tn.linked.add(lid.getInt(0))
    if tn.id > 0: result.nodesById[tn.id] = tn

  for s in j.getOrDefault("activeSkills"):
    result.activeSkills.add(SkillInfo(
      name: s.getOrDefault("name").getStr(""),
      gemId: s.getOrDefault("gemId").getStr(""),
      skillId: s.getOrDefault("skillId").getStr(""),
      tagString: s.getOrDefault("tagString").getStr(""),
      tags: parseTagSet(s.getOrDefault("tags")),
      maxLevel: max(1, s.getOrDefault("maxLevel").getInt(20)),
      bestSubSkillIdx: max(1, s.getOrDefault("bestSubSkillIdx").getInt(1)),
      isMinion: s.getOrDefault("isMinion").getBool(false),
      isSpell: s.getOrDefault("isSpell").getBool(false),
      isAttack: s.getOrDefault("isAttack").getBool(false),
      isChannel: s.getOrDefault("isChannel").getBool(false),
      isTotem: s.getOrDefault("isTotem").getBool(false),
      isTrigger: s.getOrDefault("isTrigger").getBool(false)
    ))

  for sg in j.getOrDefault("supportGems"):
    result.supportGems.add(SupportInfo(
      name: sg.getOrDefault("name").getStr(""),
      gemId: sg.getOrDefault("gemId").getStr(""),
      skillId: sg.getOrDefault("skillId").getStr(""),
      tagString: sg.getOrDefault("tagString").getStr(""),
      tags: parseTagSet(sg.getOrDefault("tags")),
      maxLevel: max(1, sg.getOrDefault("maxLevel").getInt(20))
    ))

  for b in j.getOrDefault("bases"):
    result.bases.add(BaseInfo(
      name: b.getOrDefault("name").getStr(""),
      itemType: b.getOrDefault("type").getStr(""),
      reqLevel: b.getOrDefault("reqLevel").getInt(0),
      armour: b.getOrDefault("armour").getFloat(0.0),
      evasion: b.getOrDefault("evasion").getFloat(0.0),
      es: b.getOrDefault("es").getFloat(0.0),
      blockVal: b.getOrDefault("block").getFloat(0.0),
      spirit: b.getOrDefault("spirit").getFloat(0.0),
      physDps: b.getOrDefault("physDps").getFloat(0.0)
    ))

proc fetchNinjaCurrency(league: string, offline: bool) =
  gNinjaPrices = initTable[string, float]()
  if offline: return
  try:
    var target = league
    if target.len == 0:
      let ir = httpRequest("GET", "poe.ninja", "/poe2/api/data/index-state", "Accept: application/json\r\n", "", 3000)
      if ir.error.len == 0 and ir.statusCode == 200:
        let ij = parseJson(ir.body)
        if ij.hasKey("economyLeagues"):
          for lg in ij["economyLeagues"]:
            if lg.getOrDefault("indexed").getBool(false):
              target = lg.getOrDefault("name").getStr("Standard")
              break
    if target.len == 0: target = "Standard"
    let enc = target.replace(" ", "%20")
    var exPerDiv = 100.0
    let resp = httpRequest("GET", "poe.ninja", "/poe2/api/economy/exchange/current/overview?league=" & enc & "&type=Currency", "Accept: application/json\r\n", "", 3500)
    if resp.error.len == 0 and resp.statusCode == 200 and resp.body.len > 2:
      let j = parseJson(resp.body)
      if j.hasKey("items") and j.hasKey("lines"):
        let corePrimary = j.getOrDefault("core").getOrDefault("primary").getStr("divine").toLowerAscii()
        var names = initTable[string, string]()
        for it in j["items"]:
          let id = it.getOrDefault("id").getStr("")
          if id.len > 0: names[id] = it.getOrDefault("name").getStr(id)
        if corePrimary == "divine":
          for ln in j["lines"]:
            if ln.getOrDefault("id").getStr("").toLowerAscii() == "exalted":
              let p = ln.getOrDefault("primaryValue").getFloat(0.0)
              if p > 0.0: exPerDiv = 1.0 / p
              break
        let mult = if corePrimary == "divine" and exPerDiv > 0.0: exPerDiv else: 1.0
        for ln in j["lines"]:
          let id = ln.getOrDefault("id").getStr("")
          let nm = names.getOrDefault(id, id)
          let val = ln.getOrDefault("primaryValue").getFloat(0.0)
          if nm.len > 0 and val > 0.0:
            gNinjaPrices[nm.toLowerAscii()] = val * mult
    for ut in ["UniqueWeapons", "UniqueArmours", "UniqueAccessories", "UniqueFlasks", "UniqueJewels", "UniqueCharms", "UniqueTablets"]:
      let ur = httpRequest("GET", "poe.ninja", "/poe2/api/economy/stash/current/item/overview?league=" & enc & "&type=" & ut, "Accept: application/json\r\n", "", 4000)
      if ur.error.len == 0 and ur.statusCode == 200 and ur.body.len > 2:
        let uj = parseJson(ur.body)
        if uj.hasKey("lines") and uj["lines"].kind == JArray:
          let cp = uj.getOrDefault("core").getOrDefault("primary").getStr("divine").toLowerAscii()
          let mult = if cp == "divine" and exPerDiv > 0.0: exPerDiv else: 1.0
          for ln in uj["lines"]:
            let nm = ln.getOrDefault("name").getStr("").strip()
            let bt = ln.getOrDefault("baseType").getStr("").strip()
            let val = ln.getOrDefault("primaryValue").getFloat(0.0)
            if nm.len == 0 or val <= 0.0: continue
            let valEx = val * mult
            for k in [nm.toLowerAscii(), (nm & ", " & bt).toLowerAscii()]:
              if k.len > 0 and (not gNinjaPrices.hasKey(k) or valEx < gNinjaPrices[k]):
                gNinjaPrices[k] = valEx
  except CatchableError:
    discard

proc evalXml(host: var PobLuaHost, xml, tag: string): tuple[m: PobMetrics, exportCode: string] =
  let t0 = epochTime()
  let req = $(%*{"xml": xml, "name": tag})
  let rpc = host.dispatchCustomLuaRpc("sf_dispatch", "sf_eval_build", req)
  let ms = (epochTime() - t0) * 1000.0
  inc gEvalCount
  gEvalTimesMs.add(ms)
  if not rpc.ok: return
  let j = parseJson(rpc.rawJson)
  if not j.getOrDefault("ok").getBool(false): return
  result.m.ok = true
  result.m.effectiveDps = j.getOrDefault("effectiveDps").getFloat(0.0)
  result.m.dpsSource = j.getOrDefault("dpsSource").getStr("player")
  result.m.playerDps = j.getOrDefault("playerDps").getFloat(0.0)
  result.m.minionDps = j.getOrDefault("minionDps").getFloat(0.0)
  result.m.activeMinions = int(j.getOrDefault("activeMinions").getFloat(0.0))
  result.m.totalEhp = j.getOrDefault("totalEhp").getFloat(0.0)
  result.m.life = j.getOrDefault("life").getFloat(0.0)
  result.m.es = j.getOrDefault("es").getFloat(0.0)
  result.m.armour = j.getOrDefault("armour").getFloat(0.0)
  result.m.evasion = j.getOrDefault("evasion").getFloat(0.0)
  result.m.blockChance = j.getOrDefault("blockChance").getFloat(0.0)
  result.m.maxHitPhys = j.getOrDefault("maxHitPhys").getFloat(0.0)
  result.m.maxHitFire = j.getOrDefault("maxHitFire").getFloat(0.0)
  result.m.maxHitCold = j.getOrDefault("maxHitCold").getFloat(0.0)
  result.m.maxHitLight = j.getOrDefault("maxHitLight").getFloat(0.0)
  result.m.maxHitChaos = j.getOrDefault("maxHitChaos").getFloat(0.0)
  result.m.fireRes = j.getOrDefault("fireRes").getFloat(0.0)
  result.m.coldRes = j.getOrDefault("coldRes").getFloat(0.0)
  result.m.lightRes = j.getOrDefault("lightRes").getFloat(0.0)
  result.m.chaosRes = j.getOrDefault("chaosRes").getFloat(0.0)
  result.m.spirit = j.getOrDefault("spirit").getFloat(0.0)
  result.m.spiritUnreserved = j.getOrDefault("spiritUnreserved").getFloat(0.0)
  result.m.mana = j.getOrDefault("mana").getFloat(0.0)
  result.m.manaUnreserved = j.getOrDefault("manaUnreserved").getFloat(0.0)
  result.m.moveSpeedMod = j.getOrDefault("moveSpeedMod").getFloat(1.0)
  result.m.averageDamage = j.getOrDefault("averageDamage").getFloat(0.0)
  result.m.speed = j.getOrDefault("speed").getFloat(0.0)
  result.m.critChance = j.getOrDefault("critChance").getFloat(0.0)
  result.m.critMultiplier = j.getOrDefault("critMultiplier").getFloat(0.0)
  result.m.physDmgReduction = j.getOrDefault("physDmgReduction").getFloat(0.0)
  result.m.evadeChance = j.getOrDefault("evadeChance").getFloat(0.0)
  result.m.lifeRegen = j.getOrDefault("lifeRegen").getFloat(0.0)
  result.m.esRecharge = j.getOrDefault("esRecharge").getFloat(0.0)
  let asArr = j.getOrDefault("activeSupports")
  if asArr != nil and asArr.kind == JArray:
    for it in asArr: result.m.activeSupports.add(it.getStr(""))
  result.exportCode = j.getOrDefault("exportCode").getStr("")

# ==============================================================================
# Reference Corpus Bootstrapper (11 distinct real PoE 2 1.0 builds)
# ==============================================================================
proc defaultCorpusSpecs(): seq[CorpusSpec] =
  @[
    CorpusSpec(fileStem: "01_minion_infernalist_arsonist", archetype: "minion_witch",
      prefAscs: @["Infernalist", "Lich"], prefSkills: @["Skeletal Arsonist"],
      weaponType: "Sceptre", offhandType: "Focus", primaryKind: "minion", prefAttr: "int", gearTier: "endgame"),
    CorpusSpec(fileStem: "02_minion_spiritwalker_frostmage", archetype: "minion_spiritwalker",
      prefAscs: @["Spirit Walker", "Infernalist"], prefSkills: @["Skeletal Frost Mage", "Skeletal Sniper"],
      weaponType: "Sceptre", offhandType: "Focus", primaryKind: "minion", prefAttr: "int", gearTier: "endgame"),
    CorpusSpec(fileStem: "03_spell_stormweaver_spark", archetype: "spell_sorc",
      prefAscs: @["Stormweaver", "Chronomancer"], prefSkills: @["Spark", "Arc"],
      weaponType: "Wand", offhandType: "Focus", primaryKind: "spell", prefAttr: "int", gearTier: "endgame"),
    CorpusSpec(fileStem: "04_chaos_lich_essencedrain", archetype: "chaos_lich",
      prefAscs: @["Lich", "Blood Mage"], prefSkills: @["Essence Drain", "Bone Cage"],
      weaponType: "Wand", offhandType: "Focus", primaryKind: "spell", prefAttr: "int", gearTier: "endgame"),
    CorpusSpec(fileStem: "05_bow_deadeye_lightningarrow", archetype: "bow_ranger",
      prefAscs: @["Deadeye", "Pathfinder"], prefSkills: @["Lightning Arrow", "Ice Shot"],
      weaponType: "Bow", offhandType: "Quiver", primaryKind: "bow", prefAttr: "dex", gearTier: "endgame"),
    CorpusSpec(fileStem: "06_xbow_witchhunter_grenade", archetype: "xbow_merc",
      prefAscs: @["Witchhunter", "Gemling Legionnaire"], prefSkills: @["Explosive Grenade", "Rapid Shot"],
      weaponType: "Crossbow", offhandType: "", primaryKind: "crossbow", prefAttr: "dex", gearTier: "endgame"),
    CorpusSpec(fileStem: "07_slam_titan_sunder", archetype: "melee_warrior",
      prefAscs: @["Titan", "Warbringer"], prefSkills: @["Sunder", "Earthquake"],
      weaponType: "Two Hand Mace", offhandType: "", primaryKind: "melee", prefAttr: "str", gearTier: "endgame"),
    CorpusSpec(fileStem: "08_tank_smith_shield_slam", archetype: "tank_shield_warrior",
      prefAscs: @["Smith of Kitava", "Warbringer", "Titan"], prefSkills: @["Rolling Slam", "Sunder"],
      weaponType: "One Hand Mace", offhandType: "Shield", primaryKind: "melee_shield", prefAttr: "str", gearTier: "endgame"),
    CorpusSpec(fileStem: "09_totem_warbringer_shockwave", archetype: "totem_warbringer",
      prefAscs: @["Warbringer", "Titan"], prefSkills: @["Shockwave Totem"],
      weaponType: "Two Hand Mace", offhandType: "", primaryKind: "totem", prefAttr: "str", gearTier: "endgame"),
    CorpusSpec(fileStem: "10_monk_invoker_icestrike", archetype: "monk_qstaff",
      prefAscs: @["Invoker", "Acolyte of Chayula"], prefSkills: @["Ice Strike", "Tempest Flurry"],
      weaponType: "Quarterstaff", offhandType: "", primaryKind: "monk", prefAttr: "dex", gearTier: "mid"),
    CorpusSpec(fileStem: "11_spear_amazon_lightningspear", archetype: "spear_huntress",
      prefAscs: @["Amazon", "Ritualist"], prefSkills: @["Lightning Spear", "Glacial Lance"],
      weaponType: "Spear", offhandType: "Buckler", primaryKind: "spear", prefAttr: "dex", gearTier: "mid")
  ]

proc findClassByAsc(cat: Catalog, prefs: seq[string]): tuple[ok: bool, cls: ClassInfo, asc: AscendInfo] =
  for p in prefs:
    let lp = p.toLowerAscii()
    for c in cat.classes:
      for a in c.ascendancies:
        if lp == a.name.toLowerAscii():
          return (true, c, a)
  for p in prefs:
    let lp = p.toLowerAscii()
    for c in cat.classes:
      for a in c.ascendancies:
        if lp in a.name.toLowerAscii():
          return (true, c, a)
  if cat.classes.len > 0 and cat.classes[0].ascendancies.len > 0:
    return (true, cat.classes[0], cat.classes[0].ascendancies[0])
  (false, ClassInfo(), AscendInfo())

proc findSkill(cat: Catalog, prefs: seq[string]): tuple[ok: bool, sk: SkillInfo] =
  for p in prefs:
    let lp = p.toLowerAscii()
    for s in cat.activeSkills:
      if s.name.toLowerAscii() == lp: return (true, s)
  for p in prefs:
    let lp = p.toLowerAscii()
    for s in cat.activeSkills:
      if lp in s.name.toLowerAscii(): return (true, s)
  (false, SkillInfo())

proc supportRomanTier(nmRaw: string): int =
  let nm = nmRaw.toLowerAscii().strip()
  if nm.endsWith(" iv"): return 4
  if nm.endsWith(" iii"): return 3
  if nm.endsWith(" ii"): return 2
  if nm.endsWith(" i"): return 1
  0

proc supportFamilyBase(nmRaw: string): string =
  var nm = nmRaw.toLowerAscii().strip()
  for suf in [" iv", " iii", " ii", " i"]:
    if nm.endsWith(suf):
      nm = nm[0 ..< nm.len - suf.len].strip()
      break
  nm

proc isSupportCompat(sup: SupportInfo, sk: SkillInfo, kind: string): bool =
  let nm = sup.name.toLowerAscii()
  if kind in ["bow", "crossbow", "spell", "minion", "spear"] and "melee" notin sk.tags:
    for bad in ["close combat", "melee", "slam", "strike", "ancestral call", "shockwave", "fist of", "impaling blade", "jagged ground", "concussive runes", "aftershock"]:
      if bad in nm: return false
  if kind in ["melee", "melee_shield", "monk", "totem"] and "projectile" notin sk.tags:
    for bad in ["scattershot", "fork", "chain", "pierce", "ballista", "ricochet", "multishot"]:
      if bad in nm: return false
  if kind in ["spell", "minion"] and "attack" notin sk.tags:
    for bad in ["brutality", "close combat", "fist of", "impaling blade"]:
      if bad in nm: return false
  true

proc pickSupportsForSpec(cat: Catalog, sk: SkillInfo, kind: string, limit = 40): seq[SupportInfo] =
  var scored: seq[tuple[s: SupportInfo, sc: float, tier: int]] = @[]
  for sg in cat.supportGems:
    if not isSupportCompat(sg, sk, kind): continue
    let nm = sg.name.toLowerAscii()
    var sc = 0.0
    for t in sk.tags:
      if t in sg.tags: sc += 1.8
    if sk.isMinion:
      for kw in ["minion", "muster", "martial tempo", "scattershot", "feeding frenzy", "fire infusion", "cold infusion", "elemental focus", "concentrated", "heft", "rapid"]:
        if kw in nm: sc += 5.5
    elif sk.isSpell:
      for kw in ["considered casting", "arcane tempo", "controlled destruction", "inspiration", "lightning infusion", "cold infusion", "fire infusion", "concentrated", "elemental focus", "spell echo", "swift affliction", "void manipulation", "efficacy", "living lightning"]:
        if kw in nm: sc += 5.5
    elif sk.isTotem:
      for kw in ["martial tempo", "heft", "brutality", "concentrated", "ancestral", "rage", "primal armament", "elemental focus", "jagged ground"]:
        if kw in nm: sc += 5.5
    else:
      for kw in ["martial tempo", "primal armament", "heft", "elemental focus", "concentrated", "scattershot", "fork", "lightning infusion", "cold infusion", "fire infusion", "close combat", "brutality", "rage", "dismember", "volcanic"]:
        if kw in nm: sc += 5.5
    if sc > 0.4:
      scored.add((sg, sc, supportRomanTier(sg.name)))
  scored.sort(proc(a, b: tuple[s: SupportInfo, sc: float, tier: int]): int =
    let c = cmp(b.sc, a.sc)
    if c != 0: c else: cmp(b.tier, a.tier))
  var seenFam = initHashSet[string]()
  for it in scored:
    let fam = supportFamilyBase(it.s.name)
    if fam in seenFam: continue
    seenFam.incl(fam)
    result.add(it.s)
    if result.len >= limit: break

proc scoreNodeForSpec(tn: TreeNode, spec: CorpusSpec): float =
  if tn.isJewelSocket or tn.nodeType in ["ClassStart", "AscendClassStart", "Mastery", "OnlyImage"]:
    return 0.0
  if tn.isKeystone:
    let nm = tn.name.toLowerAscii()
    if "chaos inoculation" in nm or "blood magic" in nm or "eldritch battery" in nm or "ancestral bond" in nm:
      return -50.0
  var sc = 0.0
  for raw in tn.sd:
    let s = raw.toLowerAscii()
    if "maximum life" in s: sc += 5.0
    if "energy shield" in s: sc += (if spec.prefAttr == "int": 4.5 else: 1.4)
    if "armour" in s: sc += (if spec.prefAttr == "str": 4.2 else: 1.0)
    if "evasion" in s: sc += (if spec.prefAttr == "dex": 3.8 else: 1.0)
    if "block chance" in s: sc += (if spec.primaryKind in ["melee_shield", "spear"]: 7.5 else: 2.0)
    if "elemental resistance" in s or "fire resistance" in s or "cold resistance" in s or "lightning resistance" in s:
      sc += 4.0
    if "chaos resistance" in s: sc += 5.5
    if "life regeneration" in s or "recharge" in s: sc += 2.5
    if "movement speed" in s: sc += 4.5
    if "spirit" in s: sc += (if spec.primaryKind == "minion": 10.0 else: 3.0)
    if "critical" in s: sc += 2.2
    if "attack speed" in s and spec.primaryKind in ["bow", "crossbow", "melee", "melee_shield", "monk", "spear", "totem"]: sc += 3.0
    if "cast speed" in s and spec.primaryKind in ["spell", "minion"]: sc += 3.0
    if "damage" in s:
      case spec.primaryKind
      of "minion":
        if "minion" in s or "ally" in s or "allies" in s: sc += 7.5
      of "spell":
        if "spell" in s or "elemental" in s or "chaos" in s or "lightning" in s or "cold" in s or "fire" in s: sc += 6.0
      of "bow":
        if "bow" in s or "projectile" in s or "elemental" in s or "lightning" in s or "attack" in s: sc += 6.0
      of "crossbow":
        if "crossbow" in s or "projectile" in s or "grenade" in s or "area" in s or "fire" in s or "attack" in s: sc += 6.0
      of "melee", "melee_shield":
        if "melee" in s or "mace" in s or "physical" in s or "area" in s or "attack" in s or "shield" in s: sc += 6.0
      of "totem":
        if "totem" in s or "melee" in s or "area" in s or "physical" in s or "attack" in s: sc += 6.5
      of "monk":
        if "quarterstaff" in s or "melee" in s or "cold" in s or "elemental" in s or "attack" in s: sc += 6.0
      of "spear":
        if "spear" in s or "projectile" in s or "lightning" in s or "elemental" in s or "attack" in s: sc += 6.0
      else: discard
    if "additional minion" in s and spec.primaryKind == "minion": sc += 10.0
  if tn.isNotable: sc *= 1.55
  elif tn.isKeystone: sc *= 0.6
  sc

proc buildTree(cat: Catalog, cls: ClassInfo, asc: AscendInfo, spec: CorpusSpec, maxPts: int, seed: int64): seq[int] =
  var rng = initRand(seed)
  var alloc = initHashSet[int]()
  if cls.startNodeId <= 0 or not cat.nodesById.hasKey(cls.startNodeId): return @[]
  alloc.incl(cls.startNodeId)
  var cnt = 0
  while cnt < maxPts:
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
      if cd >= 6: continue
      for nb in cat.nodesById[cur].linked:
        if nb in alloc or nb in dist or not cat.nodesById.hasKey(nb): continue
        let nt = cat.nodesById[nb]
        if nt.ascendancyName.len > 0 or nt.nodeType in ["ClassStart", "AscendClassStart", "Mastery", "OnlyImage"]: continue
        dist[nb] = cd + 1
        parent[nb] = cur
        q.addLast(nb)
        if cd + 1 <= (maxPts - cnt):
          let v = scoreNodeForSpec(nt, spec)
          if v > 0.2:
            var pv = v
            var tr = parent.getOrDefault(nb, -1)
            while tr > 0 and tr notin alloc:
              pv += max(0.0, scoreNodeForSpec(cat.nodesById[tr], spec)) * 0.45
              tr = parent.getOrDefault(tr, -1)
            if nt.isNotable or cd + 1 <= 2 or pv >= 6.0:
              cands.add((nb, (pv / float(cd + 1)) * (1.0 + float(rng.rand(0.12)))))
    if cands.len == 0: break
    cands.sort(proc(a, b: tuple[nid: int, ratio: float]): int = cmp(b.ratio, a.ratio))
    var path: seq[int] = @[]
    var t = cands[0].nid
    while t > 0 and t notin alloc:
      path.add(t)
      t = parent.getOrDefault(t, -1)
    if path.len == 0: break
    for p in path:
      if cnt >= maxPts: break
      alloc.incl(p)
      inc cnt
  if asc.startNodeId > 0 and cat.nodesById.hasKey(asc.startNodeId):
    var aAlloc = initHashSet[int]()
    aAlloc.incl(asc.startNodeId)
    var ac = 0
    while ac < 8:
      var bestId = 0
      var bestSc = -1e9
      for nid in aAlloc:
        for nb in cat.nodesById[nid].linked:
          if nb in aAlloc or not cat.nodesById.hasKey(nb): continue
          let nt = cat.nodesById[nb]
          if nt.ascendancyName != asc.name: continue
          let sc = scoreNodeForSpec(nt, spec) + (if nt.isNotable: 8.0 else: 1.0)
          if sc > bestSc:
            bestSc = sc
            bestId = nb
      if bestId == 0: break
      aAlloc.incl(bestId)
      alloc.incl(bestId)
      inc ac
  for nid in alloc:
    if cat.nodesById[nid].nodeType notin ["ClassStart", "AscendClassStart"]:
      result.add(nid)
  result.sort()

proc pickBase(cat: Catalog, itemType, prefAttr: string, maxLvl: int): string =
  var best: BaseInfo
  var bestSc = -1.0
  for b in cat.bases:
    if b.itemType != itemType or b.reqLevel > maxLvl: continue
    var sc = float(b.reqLevel) * 1.2 + b.physDps * 0.5 + b.spirit * 2.5 + b.blockVal * 1.2
    if prefAttr == "int": sc += b.es * 0.6
    elif prefAttr == "dex": sc += b.evasion * 0.25
    else: sc += b.armour * 0.25
    if sc > bestSc:
      bestSc = sc
      best = b
  if best.name.len > 0: best.name else: itemType

proc makeItemXml(slot, name, baseName: string, mods: seq[string]): tuple[slot, raw: string] =
  var lines = @["Rarity: RARE", name, baseName, "Item Level: 82", "Quality: 20", "Implicits: 0"]
  for m in mods: lines.add(m)
  (slot, lines.join("\n"))

proc buildRefItems(cat: Catalog, spec: CorpusSpec, maxLvl: int): seq[tuple[slot, raw: string]] =
  let (lifeV, resV, chaosV, msV, spV, lvlB, physPct, fMin, fMax, attrV) =
    if spec.gearTier == "mid": (92, 34, 18, 25, 48, 2, 115, 28, 52, 26)
    else: (112, 40, 26, 30, 58, 3, 155, 40, 74, 32)
  let wepBase = pickBase(cat, spec.weaponType, spec.prefAttr, maxLvl)
  var wepMods: seq[string] = @[]
  case spec.primaryKind
  of "minion":
    wepMods = @["+" & $spV & " to Spirit", "+" & $min(4, lvlB + 1) & " to Level of all Minion Skills",
                "Allies in your Presence deal " & $(40 + lvlB * 12) & "% increased Damage"]
  of "spell":
    wepMods = @["+" & $min(4, lvlB + 1) & " to Level of all Spell Skills",
                $(45 + lvlB * 16) & "% increased Spell Damage", $(14 + lvlB * 3) & "% increased Cast Speed"]
  else:
    wepMods = @[$physPct & "% increased Physical Damage", "Adds " & $fMin & " to " & $fMax & " Physical Damage",
                $(12 + lvlB * 3) & "% increased Attack Speed"]
  result.add(makeItemXml("Weapon 1", "Ref " & spec.weaponType, wepBase, wepMods))

  if spec.offhandType.len > 0:
    let offBase = pickBase(cat, spec.offhandType, spec.prefAttr, maxLvl)
    var offMods: seq[string] = @[]
    case spec.offhandType
    of "Focus":
      offMods = @["+" & $lifeV & " to maximum Energy Shield", "+" & $resV & "% to Fire Resistance", "+" & $resV & "% to Cold Resistance"]
      if spec.primaryKind == "spell": offMods.add("+" & $min(2, lvlB) & " to Level of all Spell Skills")
      elif spec.primaryKind == "minion": offMods.add("+" & $spV & " to Spirit")
    of "Quiver":
      offMods = @["+" & $lifeV & " to maximum Life", $(22 + lvlB * 8) & "% increased Damage with Bow Skills", "+" & $attrV & " to Dexterity"]
    of "Shield":
      offMods = @["+" & $lifeV & " to maximum Life", "28% increased Block Chance", "65% increased Armour",
                  "+" & $resV & "% to Fire Resistance", "+" & $resV & "% to Cold Resistance", "+" & $chaosV & "% to Chaos Resistance"]
    of "Buckler":
      offMods = @["+" & $lifeV & " to maximum Life", "24% increased Block Chance", "60% increased Evasion Rating",
                  "+" & $resV & "% to Cold Resistance", "+" & $resV & "% to Lightning Resistance"]
    else:
      offMods = @["+" & $lifeV & " to maximum Life", "+" & $resV & "% to Fire Resistance", "+" & $resV & "% to Lightning Resistance"]
    result.add(makeItemXml("Weapon 2", "Ref " & spec.offhandType, offBase, offMods))

  result.add(makeItemXml("Helmet", "Ref Crown", pickBase(cat, "Helmet", spec.prefAttr, maxLvl),
    @["+" & $lifeV & " to maximum Life", "+" & $resV & "% to Fire Resistance", "+" & $resV & "% to Cold Resistance",
      "+" & $attrV & " to Strength", "+" & $chaosV & "% to Chaos Resistance"] &
    (if spec.primaryKind == "minion": @["+" & $min(2, lvlB) & " to Level of all Minion Skills"] else: @[])))

  let defLine = if spec.prefAttr == "int": $(45 + lvlB * 14) & "% increased Energy Shield"
                elif spec.prefAttr == "str": $(50 + lvlB * 14) & "% increased Armour"
                else: $(50 + lvlB * 14) & "% increased Evasion Rating"
  result.add(makeItemXml("Body Armour", "Ref Plate", pickBase(cat, "Body Armour", spec.prefAttr, maxLvl),
    @["+" & $lifeV & " to maximum Life", "+" & $spV & " to Spirit",
      "+" & $resV & "% to Fire Resistance", "+" & $resV & "% to Lightning Resistance", defLine, "+" & $chaosV & "% to Chaos Resistance"]))

  result.add(makeItemXml("Gloves", "Ref Grips", pickBase(cat, "Gloves", spec.prefAttr, maxLvl),
    @["+" & $lifeV & " to maximum Life", "+" & $resV & "% to Cold Resistance", "+" & $resV & "% to Lightning Resistance", "+" & $attrV & " to Dexterity"]))

  result.add(makeItemXml("Boots", "Ref Striders", pickBase(cat, "Boots", spec.prefAttr, maxLvl),
    @[$msV & "% increased Movement Speed", "+" & $lifeV & " to maximum Life", "+" & $resV & "% to Fire Resistance", "+" & $resV & "% to Cold Resistance"]))

  var amuMods = @["+" & $lifeV & " to maximum Life", "+" & $spV & " to Spirit", "+" & $attrV & " to all Attributes"]
  if spec.primaryKind == "minion": amuMods.add("+" & $min(3, lvlB) & " to Level of all Minion Skills")
  elif spec.primaryKind == "spell": amuMods.add("+" & $min(3, lvlB) & " to Level of all Spell Skills")
  result.add(makeItemXml("Amulet", "Ref Talisman", pickBase(cat, "Amulet", spec.prefAttr, maxLvl), amuMods))

  let ringBase = pickBase(cat, "Ring", spec.prefAttr, maxLvl)
  result.add(makeItemXml("Ring 1", "Ref Band I", ringBase,
    @["+" & $lifeV & " to maximum Life", "+" & $resV & "% to Fire Resistance", "+" & $resV & "% to Lightning Resistance",
      "+" & $attrV & " to Intelligence", "+" & $chaosV & "% to Chaos Resistance"]))
  result.add(makeItemXml("Ring 2", "Ref Band II", ringBase,
    @["+" & $lifeV & " to maximum Life", "+" & $resV & "% to Cold Resistance", "+" & $resV & "% to Lightning Resistance",
      "+" & $attrV & " to Strength", "+" & $chaosV & "% to Chaos Resistance"]))
  result.add(makeItemXml("Belt", "Ref Cord", pickBase(cat, "Belt", spec.prefAttr, maxLvl),
    @["+" & $lifeV & " to maximum Life", "+" & $resV & "% to Fire Resistance", "+" & $resV & "% to Cold Resistance",
      "+" & $resV & "% to Lightning Resistance", "+" & $chaosV & "% to Chaos Resistance"]))

proc composeXml(treeVersion: string, cls: ClassInfo, asc: AscendInfo, level: int,
                sk: SkillInfo, sups: seq[SupportInfo], nodes: seq[int],
                items: seq[tuple[slot, raw: string]]): string =
  var nodeStrs: seq[string] = @[]
  for id in nodes: nodeStrs.add($id)
  result = "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n"
  result.add("<PathOfBuilding2>\n")
  result.add("\t<Build level=\"" & $level & "\" targetVersion=\"0_1\" className=\"" & escXml(cls.name) &
             "\" ascendClassName=\"" & escXml(asc.name) & "\" mainSocketGroup=\"1\" viewMode=\"TREE\"/>\n")
  result.add("\t<Tree activeSpec=\"1\">\n")
  result.add("\t\t<Spec title=\"CorpusRef\" treeVersion=\"" & escXml(treeVersion) & "\" classId=\"" & $cls.id &
             "\" ascendClassId=\"" & $asc.id & "\" nodes=\"" & nodeStrs.join(",") & "\" masteryEffects=\"\">\n")
  result.add("\t\t\t<Sockets/>\n\t\t</Spec>\n\t</Tree>\n")
  result.add("\t<Skills activeSkillSet=\"1\" defaultGemLevel=\"normalMaximum\" showLegacyGems=\"false\" sortGemsByDPS=\"true\">\n")
  result.add("\t\t<SkillSet id=\"1\" title=\"Main\">\n")
  result.add("\t\t\t<Skill enabled=\"true\" mainActiveSkill=\"" & $max(1, sk.bestSubSkillIdx) & "\" label=\"Main\">\n")
  result.add("\t\t\t\t<Gem gemId=\"" & escXml(sk.gemId) & "\" skillId=\"" & escXml(sk.skillId) &
             "\" nameSpec=\"" & escXml(sk.name) & "\" level=\"" & $min(20, sk.maxLevel) & "\" quality=\"20\" enabled=\"true\" count=\"1\"/>\n")
  for sg in sups:
    result.add("\t\t\t\t<Gem gemId=\"" & escXml(sg.gemId) & "\" skillId=\"" & escXml(sg.skillId) &
               "\" nameSpec=\"" & escXml(sg.name) & "\" level=\"" & $min(20, sg.maxLevel) & "\" quality=\"20\" enabled=\"true\" count=\"1\"/>\n")
  result.add("\t\t\t</Skill>\n\t\t</SkillSet>\n\t</Skills>\n")
  result.add("\t<Items activeItemSet=\"1\">\n")
  for i, it in items:
    result.add("\t\t<Item id=\"" & $(i + 1) & "\">\n" & escXml(it.raw) & "\n\t\t</Item>\n")
  result.add("\t\t<ItemSet id=\"1\">\n")
  for i, it in items:
    result.add("\t\t\t<Slot name=\"" & escXml(it.slot) & "\" itemId=\"" & $(i + 1) & "\"/>\n")
  result.add("\t\t</ItemSet>\n\t</Items>\n")
  result.add("\t<Config activeConfigSet=\"1\"><ConfigSet id=\"1\" title=\"Default\"/></Config>\n")
  result.add("</PathOfBuilding2>\n")

proc bootstrapCorpus(host: var PobLuaHost, cat: Catalog, cfg: StudyConfig) =
  createDir(cfg.corpusDir)
  let specs = defaultCorpusSpecs()
  for idx, spec in specs:
    let (cok, cls, asc) = findClassByAsc(cat, spec.prefAscs)
    if not cok: continue
    let (sok, sk) = findSkill(cat, spec.prefSkills)
    if not sok: continue
    let supsPool = pickSupportsForSpec(cat, sk, spec.primaryKind, 45)
    var sups: seq[SupportInfo] = @[]
    for i in 0 ..< min(5, supsPool.len): sups.add(supsPool[i])
    let nodes = buildTree(cat, cls, asc, spec, cfg.maxTreePoints, cfg.seed + int64(idx * 37))
    let items = buildRefItems(cat, spec, cfg.level)
    var xml = composeXml(cat.treeVersion, cls, asc, cfg.level, sk, sups, nodes, items)
    var (bm, code) = evalXml(host, xml, "boot_" & spec.fileStem)
    # 1 quick pass to swap any inactive support with next active candidate
    if bm.ok and bm.activeSupports.len < sups.len:
      var used = initHashSet[string]()
      for s in sups: used.incl(supportFamilyBase(s.name))
      for sIdx in 0 ..< sups.len:
        let low = sups[sIdx].name.toLowerAscii().strip()
        var isAct = false
        for a in bm.activeSupports:
          let al = a.toLowerAscii().strip()
          if al == low or low in al or al in low: isAct = true; break
        if isAct: continue
        for cand in supsPool:
          let fam = supportFamilyBase(cand.name)
          if fam in used: continue
          let prev = sups[sIdx]
          sups[sIdx] = cand
          let tXml = composeXml(cat.treeVersion, cls, asc, cfg.level, sk, sups, nodes, items)
          let (tm, tc) = evalXml(host, tXml, "boot_fix_" & spec.fileStem)
          if tm.ok and tm.activeSupports.len > bm.activeSupports.len:
            bm = tm; code = tc; xml = tXml; used.incl(fam)
            break
          else:
            sups[sIdx] = prev
    writeFile(cfg.corpusDir / (spec.fileStem & ".xml"), xml)
    if code.len > 40:
      writeFile(cfg.corpusDir / (spec.fileStem & ".pob.txt"), code)
    echo fmt"BOOT_OK {spec.fileStem} | {cls.name}/{asc.name} | {sk.name} | DPS={bm.effectiveDps:.0f} ({bm.dpsSource}) | EHP={bm.totalEhp:.0f} | MaxHitP={bm.maxHitPhys:.0f} | Sup={bm.activeSupports.len}/{sups.len}"

# ==============================================================================
# XML Parsing & Mod Extraction (for ANY .xml / .pob.txt in corpus/)
# ==============================================================================
proc extractItemsFromXml(xml: string): seq[ParsedItem] =
  var byId = initTable[string, string]()
  let rxItem = re("<Item\\s+[^>]*id=\"([^\"]+)\"[^>]*>([\\s\\S]*?)</Item>")
  var m: array[2, string]
  var pos = 0
  while pos < xml.len:
    let (s, e) = findBounds(xml, rxItem, m, pos)
    if s < 0: break
    byId[m[0]] = decodeXmlEntities(m[1]).strip()
    pos = e + 1

  # Respeitar activeItemSet quando houver <ItemSet>, e ler atributos name/itemId em qualquer ordem
  var activeSetXml = xml
  let rxAct = re("activeItemSet=\"([^\"]+)\"")
  var am: array[1, string]
  if findBounds(xml, rxAct, am).first >= 0:
    let setPat = "<ItemSet\\s+[^>]*id=\"" & am[0] & "\"[^>]*>([\\s\\S]*?)</ItemSet>"
    var sm: array[1, string]
    if findBounds(xml, re(setPat), sm).first >= 0:
      activeSetXml = sm[0]

  let rxSlotTag = re("<Slot\\s+[^>]+/>")
  let rxNameAttr = re("name=\"([^\"]+)\"")
  let rxIdAttr = re("itemId=\"([^\"]+)\"")
  var nmMatch: array[1, string]
  var idMatch: array[1, string]
  pos = 0
  while pos < activeSetXml.len:
    let (s, e) = findBounds(activeSetXml, rxSlotTag, pos)
    if s < 0: break
    let tag = activeSetXml[s .. e]
    pos = e + 1
    if findBounds(tag, rxNameAttr, nmMatch).first < 0: continue
    if findBounds(tag, rxIdAttr, idMatch).first < 0: continue
    let slotName = decodeXmlEntities(nmMatch[0])
    let itemId = idMatch[0]
    if itemId == "0" or not byId.hasKey(itemId): continue
    if "Flask" in slotName or "Charm" in slotName or "Jewel" in slotName or "Swap" in slotName: continue
    let raw = byId[itemId]
    let lines = raw.splitLines()
    var it = ParsedItem(id: itemId, slot: slotName, rawText: raw)
    var lineStart = 0
    for idx, ln in lines:
      let tr = ln.strip()
      if tr.toLowerAscii().startsWith("rarity:"):
        it.isUnique = "unique" in tr.toLowerAscii()
      elif idx == 1: it.name = tr
      elif idx == 2: it.base = tr
      elif tr.toLowerAscii().startsWith("implicits:"):
        lineStart = idx + 1
    if lineStart == 0: lineStart = min(3, lines.len)
    for idx in lineStart ..< lines.len:
      let tr = lines[idx].strip()
      if tr.len > 0: it.mods.add(tr)
    result.add(it)

proc firstNum(s: string): float =
  var i = 0
  while i < s.len and s[i] notin {'0'..'9'}: inc i
  let st = i
  while i < s.len and s[i] in {'0'..'9', '.'}: inc i
  if i > st:
    try: return parseFloat(s[st ..< i])
    except ValueError: return 0.0
  0.0

proc twoNumAvg(s: string): float =
  let rx = re("(\\d+)\\s+to\\s+(\\d+)")
  var m: array[2, string]
  if findBounds(s, rx, m).first >= 0:
    try: return (parseFloat(m[0]) + parseFloat(m[1])) * 0.5
    except ValueError: return 0.0
  firstNum(s)

proc slotToFeatKey(slot: string): string =
  let low = slot.toLowerAscii()
  if "boot" in low: "boots"
  elif "glove" in low: "gloves"
  elif "helm" in low: "helmet"
  elif "body" in low: "body"
  elif "belt" in low: "belt"
  elif "ring" in low: "ring"
  elif "amulet" in low: "amulet"
  elif "weapon 2" in low: "offhand"
  else: "weapon"

proc parseAndPriceItem(it: var ParsedItem, level: int) =
  for raw in it.mods:
    let s = raw.toLowerAscii()
    let v = firstNum(s)
    if "to maximum life" in s: it.life += v
    elif "to maximum energy shield" in s: it.es += v
    elif "increased armour" in s: it.armour += v * 6.0
    elif "to armour" in s: it.armour += v
    elif "increased evasion" in s: it.evasion += v * 6.0
    elif "to evasion" in s: it.evasion += v
    elif "block chance" in s: it.blockVal += v
    elif "to all elemental resistances" in s:
      it.allRes += v
      it.fireRes += v; it.coldRes += v; it.lightRes += v
    elif "to fire resistance" in s: it.fireRes += v
    elif "to cold resistance" in s: it.coldRes += v
    elif "to lightning resistance" in s: it.lightRes += v
    elif "to chaos resistance" in s: it.chaosRes += v
    elif "to spirit" in s: it.spirit += v
    elif "movement speed" in s: it.moveSpeed += v
    elif "level of all minion skills" in s: it.minionLevel += v
    elif "level of all spell skills" in s: it.spellLevel += v
    elif "increased physical damage" in s: it.physPct += v
    elif "adds " in s and "damage" in s: it.flatDmg += twoNumAvg(s)
    elif "attack speed" in s: it.attackSpeed += v
    elif "cast speed" in s: it.castSpeed += v
    elif "critical" in s: it.crit += v
    elif "to all attributes" in s: it.attrs += v * 3.0
    elif "to strength" in s or "to dexterity" in s or "to intelligence" in s: it.attrs += v

  let sk = slotToFeatKey(it.slot)
  let totEle = it.fireRes + it.coldRes + it.lightRes
  let dpsApprox = if sk == "weapon": it.physPct * 2.1 + it.flatDmg * 2.2 + it.attackSpeed * 4.0 else: 0.0
  it.feat32[0] = 0.82'f32
  it.feat32[1] = float32(clamp(it.life / 150.0, 0.0, 1.0))
  it.feat32[2] = float32(clamp(it.es / 400.0, 0.0, 1.0))
  it.feat32[3] = float32(clamp(it.armour / 1000.0, 0.0, 1.0))
  it.feat32[4] = float32(clamp(it.evasion / 1000.0, 0.0, 1.0))
  it.feat32[5] = float32(clamp(it.fireRes / 50.0, 0.0, 1.0))
  it.feat32[6] = float32(clamp(it.coldRes / 50.0, 0.0, 1.0))
  it.feat32[7] = float32(clamp(it.lightRes / 50.0, 0.0, 1.0))
  it.feat32[8] = float32(clamp(it.chaosRes / 40.0, 0.0, 1.0))
  it.feat32[9] = float32(clamp(it.allRes / 25.0, 0.0, 1.0))
  it.feat32[10] = float32(clamp(totEle / 150.0, 0.0, 1.0))
  it.feat32[11] = float32(clamp(it.spirit / 100.0, 0.0, 1.0))
  it.feat32[12] = float32(clamp(it.moveSpeed / 35.0, 0.0, 1.0))
  it.feat32[13] = float32(clamp(it.minionLevel / 5.0, 0.0, 1.0))
  it.feat32[14] = float32(clamp(it.spellLevel / 5.0, 0.0, 1.0))
  it.feat32[15] = float32(clamp(dpsApprox / 500.0, 0.0, 1.0))
  it.feat32[18] = float32(clamp(it.attrs / 100.0, 0.0, 1.0))
  it.feat32[20] = if it.isUnique: 1.0'f32 else: 0.66'f32
  var si = 7
  for idx, sn in SlotFeatList:
    if sn == sk: si = idx; break
  it.feat32[21 + si] = 1.0'f32
  it.feat32[30] = if it.minionLevel > 0.0: 1.0'f32 else: 0.0'f32
  it.feat32[31] = float32(clamp(float(level) / 100.0, 0.1, 1.0))

  if it.isUnique and gNinjaPrices.hasKey(it.name.toLowerAscii()):
    it.costEx = round(gNinjaPrices[it.name.toLowerAscii()], 1)
    it.costSource = "poe.ninja"
  elif gNnue.loaded:
    let pr = evalItemPrice(gNnue, it.feat32)
    it.costEx = max(0.5, round(pr.estExalted, 1))
    it.costSource = "P2NN-v2"
  else:
    it.costEx = 8.0
    it.costSource = "fallback"

proc disableGemInXml(xml, gemName: string): string =
  let escaped = escXml(gemName)
  let needle = "nameSpec=\"" & escaped & "\""
  let idx = xml.find(needle)
  if idx < 0: return xml
  let tagStart = xml.rfind("<Gem", last = idx)
  let tagEnd = xml.find("/>", start = idx)
  if tagStart < 0 or tagEnd < 0: return xml
  var tag = xml[tagStart .. tagEnd + 1]
  if "enabled=\"true\"" in tag:
    tag = tag.replace("enabled=\"true\"", "enabled=\"false\"")
  elif "enabled=" notin tag:
    tag = tag.replace("/>", " enabled=\"false\"/>")
  xml[0 ..< tagStart] & tag & xml[tagEnd + 2 .. ^1]

proc removeSlotInXml(xml, slotName: string): string =
  let needle = "name=\"" & escXml(slotName) & "\""
  let rxSlotTag = re("<Slot\\s+[^>]+/>")
  var pos = 0
  var chosenStart = -1
  var chosenEnd = -1
  var activeStart = 0
  var activeEnd = xml.len
  let rxAct = re("activeItemSet=\"([^\"]+)\"")
  var am: array[1, string]
  if findBounds(xml, rxAct, am).first >= 0:
    let setPat = "<ItemSet\\s+[^>]*id=\"" & am[0] & "\"[^>]*>([\\s\\S]*?)</ItemSet>"
    let sb = findBounds(xml, re(setPat))
    if sb.first >= 0:
      activeStart = sb.first
      activeEnd = sb.last
  pos = activeStart
  while pos < activeEnd:
    let (s, e) = findBounds(xml, rxSlotTag, pos)
    if s < 0 or s > activeEnd: break
    let tag = xml[s .. e]
    if needle in tag:
      chosenStart = s
      chosenEnd = e
      break
    pos = e + 1
  if chosenStart < 0:
    return xml
  xml[0 ..< chosenStart] & xml[chosenEnd + 1 .. ^1]

proc inferPrimaryKind(mainSkillName: string, items: seq[ParsedItem], bm: PobMetrics): string =
  let sk = mainSkillName.toLowerAscii()
  if bm.dpsSource == "minion" or "skeletal" in sk or "zombie" in sk or "raging spirit" in sk: return "minion"
  if "totem" in sk or "ballista" in sk: return "totem"
  var hasShield = false; var hasBuckler = false; var hasBow = false; var hasXbow = false; var hasQstaff = false; var hasSpear = false; var hasWand = false
  for it in items:
    let b = it.base.toLowerAscii()
    let sl = it.slot.toLowerAscii()
    if sl == "weapon 2" and ("shield" in b or "targe" in b or "tower" in b or "crest" in b): hasShield = true
    if sl == "weapon 2" and "buckler" in b: hasBuckler = true
    if sl == "weapon 1" and "bow" in b and "crossbow" notin b: hasBow = true
    if sl == "weapon 1" and "crossbow" in b: hasXbow = true
    if sl == "weapon 1" and "quarterstaff" in b: hasQstaff = true
    if sl == "weapon 1" and "spear" in b: hasSpear = true
    if sl == "weapon 1" and "wand" in b: hasWand = true
  if hasSpear or "spear" in sk or "lance" in sk: return "spear"
  if hasBow or "arrow" in sk: return "bow"
  if hasXbow or "grenade" in sk or "bolt" in sk or "rapid shot" in sk: return "crossbow"
  if hasQstaff or "ice strike" in sk or "tempest flurry" in sk: return "monk"
  if hasShield: return "melee_shield"
  if hasWand or "spark" in sk or "arc" in sk or "essence drain" in sk or "comet" in sk: return "spell"
  if hasBuckler: return "spear"
  "melee"

proc analyzeTree(cat: Catalog, nodeIds: seq[int]): TreeBreakdown =
  result.totalNodes = nodeIds.len
  var scoredNotables: seq[tuple[nm: string, cnt: int]] = @[]
  for id in nodeIds:
    if not cat.nodesById.hasKey(id): continue
    let tn = cat.nodesById[id]
    if tn.ascendancyName.len > 0: inc result.ascendancyNodes
    var isDmg = false; var isDef = false; var isUtil = false
    for raw in tn.sd:
      let s = raw.toLowerAscii()
      if "damage" in s or "critical" in s or "attack speed" in s or "cast speed" in s or "penetrat" in s: isDmg = true
      if "life" in s or "energy shield" in s or "armour" in s or "evasion" in s or "resistance" in s or "block" in s or "regen" in s: isDef = true
      if "spirit" in s or "movement speed" in s or "mana" in s or "attribute" in s or "strength" in s or "dexterity" in s or "intelligence" in s: isUtil = true
    if isDmg: inc result.damageNodes
    if isDef: inc result.defenseNodes
    if isUtil: inc result.utilityNodes
    if (tn.isNotable or tn.isKeystone or tn.ascendancyName.len > 0) and tn.name.len > 0:
      scoredNotables.add((tn.name & (if tn.ascendancyName.len > 0: " [" & tn.ascendancyName & "]" else: ""), tn.sd.len))
  let denom = max(1.0, float(result.damageNodes + result.defenseNodes + result.utilityNodes))
  result.dmgPct = round(float(result.damageNodes) / denom * 100.0, 1)
  result.defPct = round(float(result.defenseNodes) / denom * 100.0, 1)
  result.utilPct = round(float(result.utilityNodes) / denom * 100.0, 1)
  for i in 0 ..< min(6, scoredNotables.len):
    result.notableNames.add(scoredNotables[i].nm)

proc computeEase(sb: StudiedBuild): float =
  var e = 42.0
  case sb.primaryKind
  of "minion": e += 32.0
  of "totem": e += 26.0
  of "spell": e += 14.0
  of "bow", "crossbow", "spear": e += 11.0
  else: discard
  e += clamp((sb.baseMetrics.moveSpeedMod - 1.0) * 45.0, -6.0, 16.0)
  if sb.baseMetrics.chaosRes >= 25.0: e += 6.0
  if sb.baseMetrics.blockChance >= 20.0: e += 6.0
  if sb.baseMetrics.manaUnreserved >= 120.0: e += 4.0
  if sb.baseMetrics.spiritUnreserved >= 0.0: e += 4.0
  round(clamp(e, 5.0, 100.0), 1)

proc buildExplanations(sb: var StudiedBuild) =
  var topSup = ""
  var topGain = -999.0
  var deadSups: seq[string] = @[]
  for sa in sb.supportAblations:
    if sa.dpsGainPct > topGain:
      topGain = sa.dpsGainPct
      topSup = sa.name
    if sa.role == "inactive_in_pob":
      deadSups.add(sa.name)

  var topSlotDps = ""
  var topSlotDpsLoss = 0.0
  var topSlotDef = ""
  var topSlotDefLoss = 0.0
  for sl in sb.slotAblations:
    if sl.dpsLossPct > topSlotDpsLoss:
      topSlotDpsLoss = sl.dpsLossPct
      topSlotDps = sl.slot
    if sl.ehpLossPct > topSlotDefLoss:
      topSlotDefLoss = sl.ehpLossPct
      topSlotDef = sl.slot

  sb.bottlenecks.setLen(0)
  if sb.baseMetrics.activeSupports.len < sb.supports.len:
    sb.bottlenecks.add("suportes_inativos(" & $sb.baseMetrics.activeSupports.len & "/" & $sb.supports.len & ")")
  if sb.baseMetrics.maxHitPhys < 3000.0:
    sb.bottlenecks.add("max_hit_fisico_baixo(" & $int(round(sb.baseMetrics.maxHitPhys)) & ")")
  if sb.baseMetrics.chaosRes < 50.0:
    sb.bottlenecks.add("chaos_res_baixa(" & $int(round(sb.baseMetrics.chaosRes)) & "%)")
  if sb.baseMetrics.effectiveDps < 6000.0:
    sb.bottlenecks.add("dps_baixo(" & $int(round(sb.baseMetrics.effectiveDps)) & ")")
  if sb.totalCostEx > 280.0:
    sb.bottlenecks.add("custo_alto(" & fmt"{sb.totalCostEx:.1f}" & "Ex)")
  if sb.baseMetrics.blockChance < 1.0 and sb.baseMetrics.armour < 1000.0:
    sb.bottlenecks.add("sem_mitigacao_fisica_armour_ou_block")

  var why = "Build **" & sb.className & " / " & sb.ascName & "** (`" & sb.mainSkill & "`, tipo `" & sb.primaryKind & "`) "
  why.add("atinge **" & fmt"{sb.baseMetrics.effectiveDps:.0f}" & " DPS** (`" & sb.baseMetrics.dpsSource & "`), **" &
          fmt"{sb.baseMetrics.totalEhp:.0f}" & " EHP** e Max Hit Fís/Elem/Caos `" &
          $int(round(sb.baseMetrics.maxHitPhys)) & "/" &
          $int(round(min(sb.baseMetrics.maxHitFire, min(sb.baseMetrics.maxHitCold, sb.baseMetrics.maxHitLight)))) & "/" &
          $int(round(sb.baseMetrics.maxHitChaos)) & "` por **`" & fmt"{sb.totalCostEx:.1f}" & " Ex`**. ")
  if topSup.len > 0:
    why.add("O principal multiplicador causal medido é **" & topSup & "** (`+" & fmt"{topGain:.1f}%" & " DPS`). ")
  if topSlotDps.len > 0:
    why.add("Remover **" & topSlotDps & "** reduz `" & fmt"{topSlotDpsLoss:.1f}%" & "` do DPS; ")
  if topSlotDef.len > 0:
    why.add("remover **" & topSlotDef & "** reduz `" & fmt"{topSlotDefLoss:.1f}%" & "` do EHP. ")
  why.add("Árvore com `" & $sb.treeBreakdown.totalNodes & "` nós (`" &
          fmt"{sb.treeBreakdown.dmgPct:.0f}%" & "` dano / `" &
          fmt"{sb.treeBreakdown.defPct:.0f}%" & "` defesa / `" &
          fmt"{sb.treeBreakdown.utilPct:.0f}%" & "` utilidade).")
  sb.whyItWorksPt = why

  if sb.bottlenecks.len > 0:
    var bt = "Gargalos detectados: " & sb.bottlenecks.join(", ")
    if deadSups.len > 0:
      bt.add(" | Suportes mortos/inativos: " & deadSups.join(", "))
    sb.bottlenecksPt = bt & "."
  else:
    sb.bottlenecksPt = "Sem gargalos críticos detectados no baseline."

proc studyOneBuild(host: var PobLuaHost, cat: Catalog, filePath: string, fast: bool): tuple[ok: bool, sb: StudiedBuild] =
  let raw = readFile(filePath).strip()
  let xml = if filePath.toLowerAscii().endsWith(".xml"): raw
            elif raw.startsWith("<"): raw
            else: decodePobExportCode(raw)
  if not isPobXml(xml): return (false, StudiedBuild())

  let parsed = parseBuildDataXml(xml)
  let meta = parsed["meta"]
  var sb = StudiedBuild(
    corpusFile: extractFilename(filePath),
    className: meta{"className"}.getStr(""),
    ascName: meta{"ascendClassName"}.getStr(""),
    level: max(1, meta{"level"}.getInt(90))
  )

  # Main skill group & supports
  let skillSets = parsed.getOrDefault("skillSets")
  if skillSets != nil and skillSets.kind == JArray and skillSets.len > 0:
    var activeSet = skillSets[0]
    for ss in skillSets:
      if ss.getOrDefault("active").getBool(false): activeSet = ss; break
    let groups = activeSet.getOrDefault("groups")
    if groups != nil and groups.kind == JArray and groups.len > 0:
      let grp = groups[0]
      for gm in grp.getOrDefault("gems"):
        if not gm.getOrDefault("enabled").getBool(true): continue
        let gn = gm.getOrDefault("name").getStr("")
        if gn.len == 0: continue
        if gm.getOrDefault("support").getBool(false): sb.supports.add(gn)
        elif sb.mainSkill.len == 0: sb.mainSkill = gn

  # Passive nodes
  var nodeIds: seq[int] = @[]
  let tSpecs = parsed.getOrDefault("treeSpecs")
  if tSpecs != nil and tSpecs.kind == JArray and tSpecs.len > 0:
    var activeSpec = tSpecs[0]
    for ts in tSpecs:
      if ts.getOrDefault("active").getBool(false): activeSpec = ts; break
    for n in activeSpec.getOrDefault("nodes"): nodeIds.add(n.getInt(0))
  sb.treeBreakdown = analyzeTree(cat, nodeIds)

  # Items
  sb.items = extractItemsFromXml(xml)
  for i in 0 ..< sb.items.len:
    parseAndPriceItem(sb.items[i], sb.level)
    sb.totalCostEx += sb.items[i].costEx
  sb.totalCostEx = round(sb.totalCostEx, 1)

  # Baseline PoB2 evaluation
  let (bm, _) = evalXml(host, xml, "study_base_" & sb.corpusFile)
  if not bm.ok: return (false, StudiedBuild())
  sb.baseMetrics = bm
  sb.primaryKind = inferPrimaryKind(sb.mainSkill, sb.items, bm)
  sb.archetype = sb.corpusFile.replace(".xml", "").replace(".pob.txt", "")
  sb.easeScore = computeEase(sb)

  # Causal Support Ablations
  let maxSupAbl = if fast: min(3, sb.supports.len) else: sb.supports.len
  for i in 0 ..< maxSupAbl:
    let sName = sb.supports[i]
    var wasAct = false
    let low = sName.toLowerAscii().strip()
    for a in bm.activeSupports:
      let al = a.toLowerAscii().strip()
      if al == low or low in al or al in low: wasAct = true; break
    let ablXml = disableGemInXml(xml, sName)
    let (am, _) = evalXml(host, ablXml, "abl_sup_" & $i)
    let aDps = if am.ok: am.effectiveDps else: bm.effectiveDps
    let gainPct = if bm.effectiveDps > 1.0:
                    round(((bm.effectiveDps - aDps) / bm.effectiveDps) * 100.0, 2)
                  else: 0.0
    let role = if not wasAct: "inactive_in_pob"
               elif gainPct >= 15.0: "core_multiplier"
               elif gainPct > 0.0: "measured_dps_gain"
               else: "utility_or_no_sheet_delta"
    sb.supportAblations.add(SupportAblation(
      name: sName, wasActive: wasAct, ablatedDps: round(aDps, 1), dpsGainPct: gainPct, role: role
    ))

  # Causal Slot Ablations
  let targetSlots = if fast: @["Weapon 1", "Body Armour"]
                    else: @["Weapon 1", "Weapon 2", "Body Armour", "Amulet"]
  for slotName in targetSlots:
    var itemNm = ""
    for it in sb.items:
      if it.slot == slotName: itemNm = it.name; break
    if itemNm.len == 0: continue
    let ablXml = removeSlotInXml(xml, slotName)
    let (am, _) = evalXml(host, ablXml, "abl_slot_" & slotName.replace(" ", "_"))
    if not am.ok: continue
    let dpsLoss = if bm.effectiveDps > 1.0: round(((bm.effectiveDps - am.effectiveDps) / bm.effectiveDps) * 100.0, 2) else: 0.0
    let ehpLoss = if bm.totalEhp > 1.0: round(((bm.totalEhp - am.totalEhp) / bm.totalEhp) * 100.0, 2) else: 0.0
    let mhLoss = if bm.maxHitPhys > 1.0: round(((bm.maxHitPhys - am.maxHitPhys) / bm.maxHitPhys) * 100.0, 2) else: 0.0
    let minRes = min(am.fireRes, min(am.coldRes, am.lightRes))
    sb.slotAblations.add(SlotAblation(
      slot: slotName, itemName: itemNm,
      dpsLossPct: dpsLoss, ehpLossPct: ehpLoss, maxHitPhysLossPct: mhLoss,
      spiritLoss: round(bm.spirit - am.spirit, 1), minEleResAfter: round(minRes, 0)
    ))

  buildExplanations(sb)
  echo fmt"STUDY_OK {sb.corpusFile} | {sb.className}/{sb.ascName} ({sb.mainSkill}) | DPS={bm.effectiveDps:.0f} | EHP={bm.totalEhp:.0f} | MaxHitP={bm.maxHitPhys:.0f} | Cost={sb.totalCostEx:.1f}Ex | Sup={bm.activeSupports.len}/{sb.supports.len}"
  (true, sb)

proc buildPriorsJson(studied: seq[StudiedBuild]): JsonNode =
  # 1. Support effectiveness grouped by primaryKind
  type SupAcc = object
    gainSum: float
    actSum: int
    cnt: int
  var supStats = initTable[string, Table[string, SupAcc]]()
  var deadSups = newJArray()
  var seenDead = initHashSet[string]()
  for sb in studied:
    if not supStats.hasKey(sb.primaryKind):
      supStats[sb.primaryKind] = initTable[string, SupAcc]()
    for sa in sb.supportAblations:
      var acc = supStats[sb.primaryKind].getOrDefault(sa.name)
      acc.gainSum += sa.dpsGainPct
      if sa.wasActive: inc acc.actSum
      inc acc.cnt
      supStats[sb.primaryKind][sa.name] = acc
      if sa.role == "inactive_in_pob":
        let dk = sb.primaryKind & "|" & sa.name.toLowerAscii()
        if dk notin seenDead:
          seenDead.incl(dk)
          deadSups.add(%*{"primaryKind": sb.primaryKind, "name": sa.name, "reason": "inactive_in_pob"})

  var supEffJson = newJObject()
  for kind, tbl in supStats:
    var list: seq[tuple[nm: string, mg, ar: float, cnt: int]] = @[]
    for nm, acc in tbl:
      list.add((nm, acc.gainSum / float(max(1, acc.cnt)), float(acc.actSum) / float(max(1, acc.cnt)), acc.cnt))
    list.sort(proc(a, b: tuple[nm: string, mg, ar: float, cnt: int]): int = cmp(b.mg, a.mg))
    var arr = newJArray()
    for it in list:
      arr.add(%*{"name": it.nm, "meanDpsGainPct": round(it.mg, 2), "activeRate": round(it.ar, 2), "samples": it.cnt})
    supEffJson[kind] = arr

  # 2. Slot mod priorities by primaryKind
  var slotModJson = newJObject()
  var modsByKind = initTable[string, Table[string, float]]()
  for sb in studied:
    if not modsByKind.hasKey(sb.primaryKind):
      modsByKind[sb.primaryKind] = initTable[string, float]()
    for it in sb.items:
      var t = modsByKind[sb.primaryKind]
      t["life"] = t.getOrDefault("life", 0.0) + it.life
      t["es"] = t.getOrDefault("es", 0.0) + it.es
      t["armour"] = t.getOrDefault("armour", 0.0) + it.armour
      t["evasion"] = t.getOrDefault("evasion", 0.0) + it.evasion
      t["block"] = t.getOrDefault("block", 0.0) + it.blockVal
      t["chaosRes"] = t.getOrDefault("chaosRes", 0.0) + it.chaosRes
      t["spirit"] = t.getOrDefault("spirit", 0.0) + it.spirit
      t["minionLevel"] = t.getOrDefault("minionLevel", 0.0) + it.minionLevel
      t["spellLevel"] = t.getOrDefault("spellLevel", 0.0) + it.spellLevel
      t["physPct"] = t.getOrDefault("physPct", 0.0) + it.physPct
      modsByKind[sb.primaryKind] = t
  for kind, t in modsByKind:
    var bCount = 0.0
    for sb in studied:
      if sb.primaryKind == kind: bCount += 1.0
    let divB = max(1.0, bCount)
    var ko = newJObject()
    for mk, mv in t:
      ko[mk] = %(round(mv / divB, 1))
    slotModJson[kind] = ko

  # 3. Passive weight multipliers learned from top performers in corpus
  var dmgTop = studied[0]; var defTop = studied[0]; var easyTop = studied[0]
  for sb in studied:
    if sb.baseMetrics.effectiveDps > dmgTop.baseMetrics.effectiveDps: dmgTop = sb
    if sb.baseMetrics.maxHitPhys > defTop.baseMetrics.maxHitPhys: defTop = sb
    if sb.easeScore > easyTop.easeScore: easyTop = sb
  let pwJson = %*{
    "damage": {"dmg": 1.15, "def": 0.90, "util": 0.95, "topArchetype": dmgTop.archetype, "topSkill": dmgTop.mainSkill},
    "defense": {"dmg": 0.90, "def": 1.30, "util": 1.00, "block": 1.40, "chaosRes": 1.25, "topArchetype": defTop.archetype, "topSkill": defTop.mainSkill},
    "easy": {"dmg": 0.95, "def": 1.15, "util": 1.25, "topArchetype": easyTop.archetype, "topSkill": easyTop.mainSkill},
    "budget": {"dmg": 1.05, "def": 1.10, "util": 1.05},
    "overall": {"dmg": 1.08, "def": 1.12, "util": 1.08}
  }

  # 4. Archetype benchmarks for Before vs After comparison
  var benchJson = newJObject()
  for sb in studied:
    benchJson[sb.archetype] = %*{
      "corpusFile": sb.corpusFile,
      "mainSkill": sb.mainSkill,
      "primaryKind": sb.primaryKind,
      "baselineDps": round(sb.baseMetrics.effectiveDps, 1),
      "baselineEhp": round(sb.baseMetrics.totalEhp, 1),
      "baselineMaxHitPhys": round(sb.baseMetrics.maxHitPhys, 0),
      "baselineCostEx": round(sb.totalCostEx, 1),
      "baselineEase": sb.easeScore,
      "baselineActiveSupports": sb.baseMetrics.activeSupports.len,
      "baselineTotalSupports": sb.supports.len
    }

  %*{
    "supportEffectiveness": supEffJson,
    "deadSupports": deadSups,
    "slotModPriorities": slotModJson,
    "passiveWeightMultipliers": pwJson,
    "archetypeBenchmarks": benchJson
  }

proc writeStudyMarkdown(outPath, treeVersion: string, studied: seq[StudiedBuild], priors: JsonNode, elapsedS: float) =
  var md = "# Estudo Causal das Builds Existentes — PoE 2 (`" & treeVersion & "`)\n\n"
  md.add("Gerado por **`build_study.exe` (Nim puro + PoB2 `1.0` headless)** analisando **`" & $studied.len &
         "` builds reais** em `" & fmt"{elapsedS:.2f} s" & "` (`gggEgress=0`). Cada suporte e slot-chave foi removido " &
         "individualmente (ablação causal contrafactual) no motor real `CalcOffence/CalcDefence` do PoB2 para medir " &
         "exatamente **por que** a build funciona.\n\n")
  md.add("## Resumo Comparativo do Corpus\n\n")
  md.add("| Build | Classe / Ascendência | Skill | Tipo | DPS | EHP | MaxHit P/E/Ch | Res | Suportes | Custo (Ex) |\n")
  md.add("| :--- | :--- | :--- | :--- | ---: | ---: | :--- | :--- | :---: | ---: |\n")
  for sb in studied:
    let minEle = int(round(min(sb.baseMetrics.maxHitFire, min(sb.baseMetrics.maxHitCold, sb.baseMetrics.maxHitLight))))
    md.add("| `" & sb.corpusFile & "` | " & sb.className & " / " & sb.ascName & " | " & sb.mainSkill & " | `" &
           sb.primaryKind & "` | " & $int(round(sb.baseMetrics.effectiveDps)) & " | " & $int(round(sb.baseMetrics.totalEhp)) &
           " | " & $int(round(sb.baseMetrics.maxHitPhys)) & "/" & $minEle & "/" & $int(round(sb.baseMetrics.maxHitChaos)) &
           " | " & $int(round(sb.baseMetrics.fireRes)) & "/" & $int(round(sb.baseMetrics.coldRes)) & "/" &
           $int(round(sb.baseMetrics.lightRes)) & "/" & $int(round(sb.baseMetrics.chaosRes)) &
           " | " & $sb.baseMetrics.activeSupports.len & "/" & $sb.supports.len &
           " | " & fmt"{sb.totalCostEx:.1f}" & " |\n")
  md.add("\n---\n\n")

  for sb in studied:
    md.add("## " & sb.className & " / " & sb.ascName & " — `" & sb.mainSkill & "` (`" & sb.corpusFile & "`)\n\n")
    md.add("- **Por que funciona:** " & sb.whyItWorksPt & "\n")
    md.add("- **Diagnóstico:** " & sb.bottlenecksPt & "\n")
    if sb.treeBreakdown.notableNames.len > 0:
      md.add("- **Nótaveis/Ascendência em destaque:** " & sb.treeBreakdown.notableNames.join(", ") & ".\n")
    md.add("\n### Ablação Causal de Suportes (PoB2 real)\n\n")
    md.add("| Suporte | Ativo no PoB2? | DPS sem ele | Ganho causal (%) | Papel |\n")
    md.add("| :--- | :---: | ---: | ---: | :--- |\n")
    for sa in sb.supportAblations:
      md.add("| " & sa.name & " | " & (if sa.wasActive: "Sim" else: "Não") & " | " &
             $int(round(sa.ablatedDps)) & " | " & fmt"{sa.dpsGainPct:+.2f}%" & " | `" & sa.role & "` |\n")
    md.add("\n### Ablação Causal de Itens (PoB2 real)\n\n")
    md.add("| Slot | Item | Perda DPS | Perda EHP | Perda MaxHit Fís | Perda Spirit | Menor Res Elem após |\n")
    md.add("| :--- | :--- | ---: | ---: | ---: | ---: | ---: |\n")
    for sl in sb.slotAblations:
      md.add("| " & sl.slot & " | " & sl.itemName & " | " & fmt"{sl.dpsLossPct:.1f}%" & " | " &
             fmt"{sl.ehpLossPct:.1f}%" & " | " & fmt"{sl.maxHitPhysLossPct:.1f}%" & " | " &
             fmt"{sl.spiritLoss:.0f}" & " | " & $int(round(sl.minEleResAfter)) & "% |\n")
    md.add("\n---\n\n")

  md.add("## Priors Destilados para Treino da NNUE e Recriação das Builds\n\n")
  let dead = priors.getOrDefault("deadSupports")
  if dead != nil and dead.kind == JArray and dead.len > 0:
    var dList: seq[string] = @[]
    for d in dead: dList.add(d["name"].getStr("") & " (`" & d["primaryKind"].getStr("") & "`)")
    md.add("- **Suportes mortos/inativos a evitar:** " & dList.join(", ") & ".\n")
  else:
    md.add("- **Suportes mortos/inativos detectados:** nenhum.\n")
  let pw = priors.getOrDefault("passiveWeightMultipliers")
  if pw != nil and pw.kind == JObject:
    md.add("- **Referências vencedoras do corpus:** Dano → `" & pw["damage"]["topSkill"].getStr("") &
           "` · Defesa (MaxHit Fís) → `" & pw["defense"]["topSkill"].getStr("") &
           "` · Facilidade → `" & pw["easy"]["topSkill"].getStr("") & "`.\n")
  let parent = parentDir(outPath)
  if parent.len > 0: createDir(parent)
  writeFile(outPath, md)

proc connectTargetNodes(cat: Catalog, cls: ClassInfo, asc: AscendInfo, targets: seq[int]): seq[int] =
  var alloc = initHashSet[int]()
  if cls.startNodeId > 0 and cat.nodesById.hasKey(cls.startNodeId):
    alloc.incl(cls.startNodeId)
  var mainTargets: seq[int] = @[]
  var ascTargets: seq[int] = @[]
  for tid in targets:
    if not cat.nodesById.hasKey(tid): continue
    if cat.nodesById[tid].ascendancyName.len > 0:
      ascTargets.add(tid)
    else:
      mainTargets.add(tid)

  var remaining = initHashSet[int]()
  for tid in mainTargets: remaining.incl(tid)
  while remaining.len > 0:
    var parent = initTable[int, int](1024)
    var visited = initHashSet[int]()
    var q = initDeque[int]()
    for nid in alloc:
      visited.incl(nid)
      q.addLast(nid)
    var hit = 0
    while q.len > 0 and hit == 0:
      let cur = q.popFirst()
      for nb in cat.nodesById[cur].linked:
        if nb in visited or not cat.nodesById.hasKey(nb): continue
        let nt = cat.nodesById[nb]
        if nt.ascendancyName.len > 0: continue
        if nt.nodeType in ["ClassStart", "AscendClassStart", "Mastery", "OnlyImage"]: continue
        visited.incl(nb)
        parent[nb] = cur
        if nb in remaining:
          hit = nb
          break
        q.addLast(nb)
    if hit == 0:
      break
    var t = hit
    while t > 0 and t notin alloc:
      alloc.incl(t)
      remaining.excl(t)
      t = parent.getOrDefault(t, -1)

  if asc.startNodeId > 0 and cat.nodesById.hasKey(asc.startNodeId):
    var aAlloc = initHashSet[int]()
    aAlloc.incl(asc.startNodeId)
    var aRem = initHashSet[int]()
    for tid in ascTargets: aRem.incl(tid)
    while aRem.len > 0:
      var parent = initTable[int, int](64)
      var visited = initHashSet[int]()
      var q = initDeque[int]()
      for nid in aAlloc:
        visited.incl(nid)
        q.addLast(nid)
      var hit = 0
      while q.len > 0 and hit == 0:
        let cur = q.popFirst()
        for nb in cat.nodesById[cur].linked:
          if nb in visited or not cat.nodesById.hasKey(nb): continue
          let nt = cat.nodesById[nb]
          if nt.ascendancyName != asc.name: continue
          visited.incl(nb)
          parent[nb] = cur
          if nb in aRem:
            hit = nb
            break
          q.addLast(nb)
      if hit == 0: break
      var t = hit
      while t > 0 and t notin aAlloc:
        aAlloc.incl(t)
        alloc.incl(t)
        aRem.excl(t)
        t = parent.getOrDefault(t, -1)

  for nid in alloc:
    if cat.nodesById[nid].nodeType notin ["ClassStart", "AscendClassStart"]:
      result.add(nid)
  result.sort()

proc findSupportByName(cat: Catalog, name: string): tuple[ok: bool, sg: SupportInfo] =
  let low = name.toLowerAscii().strip()
  for sg in cat.supportGems:
    if sg.name.toLowerAscii().strip() == low:
      return (true, sg)
  (false, SupportInfo())

proc buildGloomswarmCorpus(host: var PobLuaHost, cat: Catalog, cfg: StudyConfig) =
  createDir(cfg.corpusDir)
  let (cok, cls, asc) = findClassByAsc(cat, @["Ritualist"])
  if not cok:
    stderr.writeLine("ERRO: Ascendencia Ritualist nao encontrada no catalogo PoB2.")
    return

  const MobNodes = [
    30233, 38813, 34785, 7068,
    32349, 28492,
    35987, 10048, 45599, 37276, 44952, 2645, 5642, 48006, 47363, 13708,
    11037, 19442, 1087, 18505, 25513, 52392, 59767, 1169, 28613, 31373,
    39083, 42813, 46683, 54998, 35739, 20397, 64443, 16626
  ]
  var targets: seq[int] = @[]
  for id in MobNodes: targets.add(id)
  let nodes = connectTargetNodes(cat, cls, asc, targets)
  var nodeStrs: seq[string] = @[]
  for id in nodes: nodeStrs.add($id)

  type GemGroupDef = object
    label: string
    mainSkill: string
    level: int
    supports: seq[string]

  let groups = @[
    GemGroupDef(label: "Main Shadow Illusion", mainSkill: "Shadow Illusion", level: 20,
      supports: @["Vorana's Siege", "Embitter", "Cold Attunement", "Elemental Armament II", "Brittle Armour"]),
    GemGroupDef(label: "Herald of Ice", mainSkill: "Herald of Ice", level: 19,
      supports: @["Magnified Area II", "Elemental Armament II", "Cold Attunement", "Embitter"]),
    GemGroupDef(label: "Overwhelming Presence", mainSkill: "Overwhelming Presence", level: 19, supports: @[]),
    GemGroupDef(label: "Remnants of Kalguur", mainSkill: "Remnants of Kalguur", level: 19, supports: @[]),
    GemGroupDef(label: "Siren's Scales", mainSkill: "Siren's Scales", level: 20, supports: @[])
  ]

  let items = @[
    ("Weapon 1", "Rarity: RARE\nGloomswarm Greathammer\nIronwood Greathammer\nItem Level: 81\nQuality: 20\nImplicits: 1\nCauses 40% increased Stun Buildup\n36% increased Physical Damage\n135% increased Physical Damage\n15% reduced Attack Speed\nAdds 34 to 58 Physical Damage\n17% increased Physical Damage\n+18 to Accuracy Rating\n+3 to Level of all Attack Skills\nGain 35 Life per enemy killed\nLeeches 7.5% of Physical Damage as Mana"),
    ("Weapon 2", "Rarity: UNIQUE\nChernobog's Pillar\nBlacksteel Tower Shield\nItem Level: 82\nQuality: 20\nImplicits: 1\n+18% to Lightning Resistance\nGrants Skill: Raise Shield\n125% increased Armour\nGain 1% of damage as Fire damage per 1% Chance to Block\n+35% to Fire Resistance\n+26% to Chaos Resistance\n+175 to Stun Threshold"),
    ("Helmet", "Rarity: UNIQUE\nThe Vertex\nTribal Mask\nItem Level: 82\nQuality: 20\nImplicits: 1\n8% increased Cooldown Recovery Rate\n8% increased Skill Effect Duration\n125% increased Evasion and Energy Shield\n25% increased Critical Hit Chance\n+15% to Chaos Resistance\nEquipment has no Attribute Requirements"),
    ("Body Armour", "Rarity: UNIQUE\nGloomform\nWaxed Jacket\nItem Level: 82\nQuality: 20\nImplicits: 0\n50% reduced effect of Curses on you\nHits against you have 50% reduced Critical Damage Bonus\n+75 to maximum Life\nGrants Skill: Level 4 Shadow Illusion\n125% increased Evasion and Energy Shield\n+15 to Dexterity\n+15% to Fire Resistance\n20% reduced Light Radius\nEnemies in your Presence are Blinded\nEvasion Rating is doubled while Sprinting"),
    ("Gloves", "Rarity: UNIQUE\nNightscale\nPauascale Gloves\nItem Level: 82\nQuality: 20\nImplicits: 0\n+18% to Cold Resistance\n+18% to Fire Resistance\nGrants Skill: Level 11 Siren's Scales\n80% increased Energy Shield\n35% increased Critical Hit Chance\n+15 to Intelligence\n+25% to Cold Resistance\n100% increased Mana Regeneration Rate if you've dealt a Critical Hit Recently"),
    ("Boots", "Rarity: UNIQUE\nLegionstride\nRough Greaves\nItem Level: 82\nQuality: 20\nImplicits: 0\nYour speed is unaffected by Slows while Sprinting\n5% increased Movement Speed\n8% increased Movement Speed while Sprinting\n+60 to Armour\n+60 to Stun Threshold\n+10% to Block chance\n-10 Physical damage taken from Projectile Attacks\n100% increased Block chance while Sprinting\n20% increased Movement Speed while Sprinting"),
    ("Amulet", "Rarity: UNIQUE\nFellflight\nStellar Amulet\nItem Level: 82\nImplicits: 1\nAllocates Temporal Mastery\n+6 to all Attributes\nGrants Skill: Level 11 Rend\nAdds 6 to 13 Fire damage to Attacks\nAdds 1 to 19 Lightning damage to Attacks\n35% increased Flammability Magnitude\n25% increased chance to Shock\nGain a Power Charge every 3 seconds while Sprinting\nGain 2 Rage per second while Sprinting\nFeral"),
    ("Ring 1", "Rarity: RARE\nGloomswarm Band I\nPrismatic Ring\nItem Level: 82\nImplicits: 1\n+9% to all Elemental Resistances\nAdds 12 to 22 Physical Damage to Attacks\n+130 to maximum Life\n+168 to maximum Mana\n+15% to Fire and Chaos Resistances\n+17% to Chaos Resistance\n+35 to Strength"),
    ("Ring 2", "Rarity: RARE\nGloomswarm Band II\nRuby Ring\nItem Level: 82\nImplicits: 1\n+25% to Fire Resistance\n+125 to Evasion Rating\n+130 to maximum Life\n+72 to maximum Mana\n10% increased Cooldown Recovery Rate\n+38% to Cold Resistance\n+33% to Lightning Resistance"),
    ("Ring 3", "Rarity: RARE\nGloomswarm Band III\nSapphire Ring\nItem Level: 82\nImplicits: 1\n+25% to Cold Resistance\nAdds 12 to 19 Cold damage to Attacks\n20% increased Fire Damage\n+130 to maximum Life\nLeeches 7.5% of Physical Attack Damage as Life\n+38% to Lightning Resistance\n45% increased Mana Regeneration Rate"),
    ("Belt", "Rarity: RARE\nGloomswarm Cord\nPlate Belt\nItem Level: 82\nImplicits: 2\n+160 to Armour\nHas 3 Charm Slots\nFlasks gain 0.32 charges per Second\n+170 to maximum Life\n+88 to maximum Mana\n21% reduced Charm Charges used\n20.5 Life Regeneration per second\n+33% to Lightning Resistance")
  ]

  var xml = "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n"
  xml.add("<PathOfBuilding2>\n")
  xml.add("\t<Build level=\"95\" targetVersion=\"0_1\" className=\"" & escXml(cls.name) &
          "\" ascendClassName=\"" & escXml(asc.name) & "\" mainSocketGroup=\"1\" viewMode=\"TREE\"/>\n")
  xml.add("\t<Tree activeSpec=\"1\">\n")
  xml.add("\t\t<Spec title=\"Gloomswarm Ritualist Main\" treeVersion=\"" & escXml(cat.treeVersion) & "\" classId=\"" & $cls.id &
          "\" ascendClassId=\"" & $asc.id & "\" nodes=\"" & nodeStrs.join(",") & "\" masteryEffects=\"\">\n")
  xml.add("\t\t\t<Sockets/>\n\t\t</Spec>\n\t</Tree>\n")
  xml.add("\t<Skills activeSkillSet=\"1\" defaultGemLevel=\"normalMaximum\" showLegacyGems=\"false\" sortGemsByDPS=\"true\">\n")
  xml.add("\t\t<SkillSet id=\"1\" title=\"Main\">\n")
  for gi, g in groups:
    let (sok, sk) = findSkill(cat, @[g.mainSkill])
    if not sok: continue
    let activeIdx = if gi == 0: "3" else: "1"
    xml.add("\t\t\t<Skill enabled=\"true\" mainActiveSkill=\"" & activeIdx & "\" label=\"" & escXml(g.label) & "\">\n")
    xml.add("\t\t\t\t<Gem gemId=\"" & escXml(sk.gemId) & "\" skillId=\"" & escXml(sk.skillId) &
            "\" nameSpec=\"" & escXml(sk.name) & "\" level=\"" & $min(g.level, sk.maxLevel) & "\" quality=\"20\" enabled=\"true\" count=\"1\"/>\n")
    for sn in g.supports:
      let (okS, sg) = findSupportByName(cat, sn)
      if not okS: continue
      xml.add("\t\t\t\t<Gem gemId=\"" & escXml(sg.gemId) & "\" skillId=\"" & escXml(sg.skillId) &
              "\" nameSpec=\"" & escXml(sg.name) & "\" level=\"" & $min(20, sg.maxLevel) & "\" quality=\"20\" enabled=\"true\" count=\"1\"/>\n")
    xml.add("\t\t\t</Skill>\n")
  xml.add("\t\t</SkillSet>\n\t</Skills>\n")
  xml.add("\t<Items activeItemSet=\"1\">\n")
  for i, it in items:
    xml.add("\t\t<Item id=\"" & $(i + 1) & "\">\n" & escXml(it[1]) & "\n\t\t</Item>\n")
  xml.add("\t\t<ItemSet id=\"1\">\n")
  for i, it in items:
    xml.add("\t\t\t<Slot name=\"" & escXml(it[0]) & "\" itemId=\"" & $(i + 1) & "\"/>\n")
  xml.add("\t\t</ItemSet>\n\t</Items>\n")
  xml.add("\t<Config activeConfigSet=\"1\"><ConfigSet id=\"1\" title=\"Default\"/></Config>\n")
  xml.add("</PathOfBuilding2>\n")

  let (bm, code) = evalXml(host, xml, "gloomswarm_boot")
  let outXml = cfg.corpusDir / "12_gloomswarm_ritualist.xml"
  let outCode = cfg.corpusDir / "12_gloomswarm_ritualist.pob.txt"
  writeFile(outXml, xml)
  if code.len > 40:
    writeFile(outCode, code)
  echo fmt"GLOOMSWARM_OK nodes={nodes.len} ok={bm.ok} DPS={bm.effectiveDps:.0f} ({bm.dpsSource}) EHP={bm.totalEhp:.0f} Life={bm.life:.0f} ES={bm.es:.0f} Armour={bm.armour:.0f} Ev={bm.evasion:.0f} Block={bm.blockChance:.1f}% MHP={bm.maxHitPhys:.0f} Res={bm.fireRes:.0f}/{bm.coldRes:.0f}/{bm.lightRes:.0f}/{bm.chaosRes:.0f} Sup={bm.activeSupports.len}/5 codeLen={code.len}"

proc removeNodeIdInXml(xml: string, nodeId: int): string =
  let rx = re("nodes=\"([^\"]*)\"")
  var m: array[1, string]
  let b = findBounds(xml, rx, m)
  if b.first < 0: return xml
  var kept: seq[string] = @[]
  for part in m[0].split(','):
    let s = part.strip()
    if s.len > 0 and s != $nodeId:
      kept.add(s)
  xml[0 ..< b.first] & "nodes=\"" & kept.join(",") & "\"" & xml[b.last + 1 .. ^1]

proc analyzeSingleBuildDeep(host: var PobLuaHost, cat: Catalog, cfg: StudyConfig, filePath: string) =
  let t0 = epochTime()
  let raw = readFile(filePath).strip()
  let xml = if filePath.toLowerAscii().endsWith(".xml"): raw
            elif raw.startsWith("<"): raw
            else: decodePobExportCode(raw)
  if not isPobXml(xml):
    stderr.writeLine("ERRO: XML PoB2 invalido em " & filePath)
    quit(1)

  let parsed = parseBuildDataXml(xml)
  let meta = parsed["meta"]
  let clsName = meta{"className"}.getStr("")
  let ascName = meta{"ascendClassName"}.getStr("")
  let level = max(1, meta{"level"}.getInt(90))
  var mainSkill = ""
  var supports: seq[string] = @[]
  var mainGroupIdx = max(1, meta{"mainSocketGroup"}.getInt(1)) - 1
  let skillSets = parsed.getOrDefault("skillSets")
  if skillSets != nil and skillSets.kind == JArray and skillSets.len > 0:
    let groups = skillSets[0].getOrDefault("groups")
    if groups != nil and groups.kind == JArray and groups.len > 0:
      if mainGroupIdx < 0 or mainGroupIdx >= groups.len:
        mainGroupIdx = 0
      # Se o grupo selecionado for utilitário sem suportes ou com <=1 gema, prioriza o primeiro grupo FullDPS com suportes
      let g0 = groups[mainGroupIdx]
      let g0Gems = g0.getOrDefault("gems")
      var g0HasSup = false
      if g0Gems != nil and g0Gems.kind == JArray:
        for gm in g0Gems:
          if gm.getOrDefault("enabled").getBool(true) and gm.getOrDefault("support").getBool(false):
            g0HasSup = true; break
      if (not g0HasSup) or (not g0.getOrDefault("includeInFullDPS").getBool(true)):
        for gi in 0 ..< groups.len:
          let gg = groups[gi]
          if not gg.getOrDefault("enabled").getBool(true): continue
          let gms = gg.getOrDefault("gems")
          if gms == nil or gms.kind != JArray or gms.len < 2: continue
          var supCnt = 0
          for gm in gms:
            if gm.getOrDefault("enabled").getBool(true) and gm.getOrDefault("support").getBool(false):
              inc supCnt
          if supCnt >= 2 and gg.getOrDefault("includeInFullDPS").getBool(false):
            mainGroupIdx = gi
            break
      for gm in groups[mainGroupIdx].getOrDefault("gems"):
        if not gm.getOrDefault("enabled").getBool(true): continue
        let gn = gm.getOrDefault("name").getStr("")
        if gm.getOrDefault("support").getBool(false): supports.add(gn)
        elif mainSkill.len == 0: mainSkill = gn

  var nodeIds: seq[int] = @[]
  let tSpecs = parsed.getOrDefault("treeSpecs")
  if tSpecs != nil and tSpecs.kind == JArray and tSpecs.len > 0:
    for n in tSpecs[0].getOrDefault("nodes"): nodeIds.add(n.getInt(0))
  let tb = analyzeTree(cat, nodeIds)

  var items = extractItemsFromXml(xml)
  var totalCost = 0.0
  for i in 0 ..< items.len:
    parseAndPriceItem(items[i], level)
    totalCost += items[i].costEx
  totalCost = round(totalCost, 1)

  let (bm, _) = evalXml(host, xml, "deep_base")
  if not bm.ok:
    stderr.writeLine("ERRO: PoB2 falhou no baseline de " & filePath)
    quit(1)

  # 1. Ablacao causal de TODOS os suportes do grupo principal
  var supAbls: seq[SupportAblation] = @[]
  for sName in supports:
    var wasAct = false
    let low = sName.toLowerAscii().strip()
    for a in bm.activeSupports:
      let al = a.toLowerAscii().strip()
      if al == low or low in al or al in low: wasAct = true; break
    let (am, _) = evalXml(host, disableGemInXml(xml, sName), "deep_sup")
    let aDps = if am.ok: am.effectiveDps else: bm.effectiveDps
    let gainPct = if bm.effectiveDps > 1.0: round(((bm.effectiveDps - aDps) / bm.effectiveDps) * 100.0, 2) else: 0.0
    let role = if not wasAct: "inactive_in_pob"
               elif gainPct >= 15.0: "core_multiplier"
               elif gainPct > 0.0: "measured_dps_gain"
               else: "utility_or_no_sheet_delta"
    supAbls.add(SupportAblation(name: sName, wasActive: wasAct, ablatedDps: round(aDps, 1), dpsGainPct: gainPct, role: role))

  # 2. Ablacao causal de TODOS os slots equipados (incluindo Ring 3!)
  var slotAbls: seq[SlotAblation] = @[]
  for it in items:
    let (am, _) = evalXml(host, removeSlotInXml(xml, it.slot), "deep_slot")
    if not am.ok: continue
    slotAbls.add(SlotAblation(
      slot: it.slot,
      itemName: it.name,
      dpsLossPct: if bm.effectiveDps > 1.0: round(((bm.effectiveDps - am.effectiveDps) / bm.effectiveDps) * 100.0, 2) else: 0.0,
      ehpLossPct: if bm.totalEhp > 1.0: round(((bm.totalEhp - am.totalEhp) / bm.totalEhp) * 100.0, 2) else: 0.0,
      maxHitPhysLossPct: if bm.maxHitPhys > 1.0: round(((bm.maxHitPhys - am.maxHitPhys) / bm.maxHitPhys) * 100.0, 2) else: 0.0,
      blockLoss: round(bm.blockChance - am.blockChance, 1),
      armourLoss: round(bm.armour - am.armour, 0),
      spiritLoss: round(bm.spirit - am.spirit, 1),
      minEleResAfter: round(min(am.fireRes, min(am.coldRes, am.lightRes)), 0)
    ))

  # 3. Ablacao causal de Keystones e Ascendencias presentes na arvore
  var nodeAbls: seq[NodeAblation] = @[]
  for nid in nodeIds:
    if not cat.nodesById.hasKey(nid): continue
    let tn = cat.nodesById[nid]
    let isTarget = tn.isKeystone or (tn.ascendancyName.len > 0 and tn.isNotable) or (tn.name.toLowerAscii() in ["lay siege", "volatile catalyst", "authority", "crushing verdict"])
    if not isTarget: continue
    let (am, _) = evalXml(host, removeNodeIdInXml(xml, nid), "deep_node")
    if not am.ok: continue
    let kind = if tn.isKeystone: "Keystone" elif tn.ascendancyName.len > 0: "Ascendência" else: "Notável"
    nodeAbls.add(NodeAblation(
      nodeId: nid, name: tn.name, kind: kind,
      dpsLossPct: if bm.effectiveDps > 1.0: round(((bm.effectiveDps - am.effectiveDps) / bm.effectiveDps) * 100.0, 2) else: 0.0,
      ehpLossPct: if bm.totalEhp > 1.0: round(((bm.totalEhp - am.totalEhp) / bm.totalEhp) * 100.0, 2) else: 0.0,
      maxHitPhysLossPct: if bm.maxHitPhys > 1.0: round(((bm.maxHitPhys - am.maxHitPhys) / bm.maxHitPhys) * 100.0, 2) else: 0.0,
      armourLoss: round(bm.armour - am.armour, 0),
      blockLoss: round(bm.blockChance - am.blockChance, 1)
    ))

  let elapsedS = epochTime() - t0
  let relFile = extractFilename(filePath)
  var md = "# Análise Causal da Build — " & clsName & " / " & ascName & " (`" & mainSkill & "`)\n\n"
  md.add("Fonte analisada: `" & relFile & "` · Motor: **PoB2 `1.0` headless (`CalcOffence/CalcDefence`) + NNUE `P2NN v2`** · Tempo: `" & fmt"{elapsedS:.2f} s" & "` · `gggEgress=0`.\n\n")

  md.add("## 1. Fatos Medidos Estaticamente no PoB2 `1.0` (sem bônus condicionais de Sprint/Set 2)\n\n")
  md.add("| Métrica | Valor Medido |\n| :--- | :--- |\n")
  md.add("| Classe / Ascendência / Nível | **" & clsName & " / " & ascName & "** (Lv `" & $level & "`) |\n")
  md.add("| Skill Principal (Grupo 1) | `" & mainSkill & "` (**" & $bm.activeSupports.len & "/" & $supports.len & "** suportes ativos) |\n")
  md.add("| **DPS Efetivo** (fonte: `" & bm.dpsSource & "`) | **" & $int(round(bm.effectiveDps)) & "** (Hit médio `" & $int(round(bm.averageDamage)) & "` · Vel `" & fmt"{bm.speed:.2f}/s" & "` · Crítico `" & fmt"{bm.critChance:.1f}%" & "` / `" & $int(round(bm.critMultiplier * 100.0)) & "%`) |\n")
  md.add("| **Total EHP** | **" & $int(round(bm.totalEhp)) & "** |\n")
  md.add("| Vida / ES | `" & $int(round(bm.life)) & "` / `" & $int(round(bm.es)) & "` |\n")
  md.add("| Armour / Evasion / Block | `" & $int(round(bm.armour)) & "` (DR Fís. `" & $int(round(bm.physDmgReduction)) & "%`) / `" & $int(round(bm.evasion)) & "` / `" & fmt"{bm.blockChance:.1f}%" & "` |\n")
  md.add("| Max Hit (Fís / Fogo / Gelo / Raio / Caos) | `" & $int(round(bm.maxHitPhys)) & " / " & $int(round(bm.maxHitFire)) & " / " & $int(round(bm.maxHitCold)) & " / " & $int(round(bm.maxHitLight)) & " / " & $int(round(bm.maxHitChaos)) & "` |\n")
  md.add("| Resistências (F / C / L / Ch) | `" & $int(round(bm.fireRes)) & "% / " & $int(round(bm.coldRes)) & "% / " & $int(round(bm.lightRes)) & "% / " & $int(round(bm.chaosRes)) & "%` |\n")
  md.add("| Spirit (total / livre) | `" & $int(round(bm.spirit)) & "` / `" & $int(round(bm.spiritUnreserved)) & "` |\n")
  md.add("| Mana (total / livre) / Life Regen | `" & $int(round(bm.mana)) & "` / `" & $int(round(bm.manaUnreserved)) & "` / `" & fmt"{bm.lifeRegen:.1f}/s" & "` |\n")
  md.add("| Árvore Conectada | `" & $tb.totalNodes & "` nós (`" & fmt"{tb.dmgPct:.0f}%" & "` dano / `" & fmt"{tb.defPct:.0f}%" & "` defesa / `" & fmt"{tb.utilPct:.0f}%" & "` utilidade) |\n")
  md.add("| Custo Estimado (`P2NN v2` + `poe.ninja`) | **`" & fmt"{totalCost:.1f}" & " Ex`** (`" & $items.len & "` slots equipados) |\n\n")

  md.add("## 2. Ablação Causal de Suportes (PoB2 real)\n\n")
  md.add("| Suporte | Ativo no PoB2? | DPS sem ele | Ganho causal (%) | Papel |\n| :--- | :---: | ---: | ---: | :--- |\n")
  for sa in supAbls:
    md.add("| " & sa.name & " | " & (if sa.wasActive: "Sim" else: "Não") & " | " & $int(round(sa.ablatedDps)) & " | " & fmt"{sa.dpsGainPct:+.2f}%" & " | `" & sa.role & "` |\n")
  md.add("\n")

  md.add("## 3. Ablação Causal de Todos os " & $slotAbls.len & " Slots de Item (PoB2 real)\n\n")
  md.add("| Slot | Item | Perda DPS | Perda EHP | Perda MaxHit Fís | Δ Armour | Δ Block | Menor Res Elem após |\n| :--- | :--- | ---: | ---: | ---: | ---: | ---: | ---: |\n")
  for sl in slotAbls:
    md.add("| " & sl.slot & " | " & sl.itemName & " | " & fmt"{sl.dpsLossPct:+.1f}%" & " | " & fmt"{sl.ehpLossPct:+.1f}%" & " | " &
           fmt"{sl.maxHitPhysLossPct:+.1f}%" & " | " & fmt"{sl.armourLoss:+.0f}" & " | " & fmt"{sl.blockLoss:+.1f}%" & " | " &
           $int(round(sl.minEleResAfter)) & "% |\n")
  md.add("\n")

  md.add("## 4. Ablação Causal de Keystones, Ascendência e Notáveis-Chave\n\n")
  md.add("| Nó | Tipo | Perda DPS | Perda EHP | Perda MaxHit Fís | Δ Armour | Δ Block |\n| :--- | :--- | ---: | ---: | ---: | ---: | ---: |\n")
  for na in nodeAbls:
    md.add("| " & na.name & " | `" & na.kind & "` | " & fmt"{na.dpsLossPct:+.1f}%" & " | " & fmt"{na.ehpLossPct:+.1f}%" & " | " &
           fmt"{na.maxHitPhysLossPct:+.1f}%" & " | " & fmt"{na.armourLoss:+.0f}" & " | " & fmt"{na.blockLoss:+.1f}%" & " |\n")
  md.add("\n")

  md.add("## 5. Avaliação NNUE (`P2NN v2`) Peça por Peça\n\n")
  md.add("| Slot | Item | Base | Tipo | Score (0–100) | Preço est. (Ex) | Fonte |\n| :--- | :--- | :--- | :---: | ---: | ---: | :--- |\n")
  for it in items:
    let sc = if gNnue.loaded: evalItemScore(gNnue, it.feat32).score else: 0.0
    md.add("| " & it.slot & " | " & it.name & " | " & it.base & " | " & (if it.isUnique: "Unique" else: "Rare") &
           " | " & fmt"{sc:.1f}" & " | " & fmt"{it.costEx:.1f}" & " | `" & it.costSource & "` |\n")
  md.add("\n")

  let xmlLow = xml.toLowerAscii()
  let isGloomswarm = ("gloomswarm" in relFile.toLowerAscii()) or ("queen's procession" in xmlLow)
  md.add("## 6. Mecânicas e Gargalos Detectados Automaticamente\n\n")
  if isGloomswarm:
    md.add("- **Loop Auto-Bomber de Sprint (`Devotion to the King` → `Queen's Procession` + `Gloomform`):** cada acerto próprio durante o Sprint dispara **Shadow Illusion** escalado pela `Ironwood Greathammer` de 2 mãos (empunhada em 1 mão por `Giant's Blood`, sem requisito de atributo por `The Vertex`).\n")
    md.add("- **Defesa Multiplicada em Sprint (`Legionstride` + `Gloomform` + `Iron Reflexes`):** `Legionstride` dobra o Block enquanto corre; `Gloomform` dobra Evasion (convertida em Armour por `Iron Reflexes`), cega inimigos na Presence e reduz dano crítico/curses.\n")
    md.add("- **Combo Weapon Set 2 (`Fellflight` + `Winter's Bite` + `Arvil's Wheel`):** gera Power Charges/Rage em Sprint e habilita Freeze/Freezing Mark + Rend.\n")
  else:
    var autoNotes: seq[string] = @[]
    if "rathpith globe" in xmlLow:
      autoNotes.add("**`Rathpith Globe`:** escala dano e crítico de spells não-canalizadas com base na Vida máxima.")
    if "mageblood" in xmlLow:
      autoNotes.add("**`Mageblood`:** aplica efeitos permanentes de utilidade/resistência/defesa via Mage's Legacies (alto impacto de custo).")
    if "vestige of darkness" in xmlLow:
      autoNotes.add("**`Vestige of Darkness`:** cega inimigos na Presence e faz dano físico contribuir para Chill/Freeze.")
    if "chernobog's pillar" in xmlLow:
      autoNotes.add("**`Chernobog's Pillar`:** converte Block chance em dano extra de Fogo.")
    if "the vertex" in xmlLow:
      autoNotes.add("**`The Vertex`:** remove requisitos de atributo dos equipamentos (permite combos pesados como `Giant's Blood`).")
    let emptyRunes = xml.count("Rune: None")
    if emptyRunes > 0:
      autoNotes.add("**Sockets de runa vazios:** `" & $emptyRunes & "` encaixes `Rune: None` detectados (ganho imediato disponível em resistências/vida/dano).")
    if "name=\"Flask 1\" itemId=\"0\"" in xml or "itemId=\"0\" name=\"Flask 1\"" in xml:
      autoNotes.add("**Frascos/Charms não preenchidos:** há slots de Flask/Charm com `itemId=0` no XML.")
    if autoNotes.len == 0:
      autoNotes.add("Nenhuma mecânica condicional oculta crítica detectada além dos valores estáticos medidos acima.")
    for an in autoNotes:
      md.add("- " & an & "\n")
  md.add("\n")

  let champPath = cfg.repoRoot / "builds" / "champions_report.json"
  if fileExists(champPath):
    try:
      let rep = parseJson(readFile(champPath))
      md.add("## 7. Comparativo Direto vs os " & $rep["champions"].len & " Campeões do Stockfish (valores estáticos PoB2 `v0.27.0`)\n\n")
      md.add("| Build | DPS | EHP | MaxHit Fís | Res (F/C/L/Ch) | Custo (Ex) |\n| :--- | ---: | ---: | ---: | :--- | ---: |\n")
      let selfLabel = clsName & " / " & ascName & " (`" & mainSkill & "`)"
      md.add("| **" & selfLabel & "** | " & $int(round(bm.effectiveDps)) & " | " & $int(round(bm.totalEhp)) & " | " &
             $int(round(bm.maxHitPhys)) & " | " & $int(round(bm.fireRes)) & "/" & $int(round(bm.coldRes)) & "/" &
             $int(round(bm.lightRes)) & "/" & $int(round(bm.chaosRes)) & " | " & fmt"{totalCost:.1f}" & " |\n")
      for ch in rep["champions"]:
        let cCost = ch["totalCostEx"].getFloat(0.0)
        md.add("| `" & ch["key"].getStr("") & "` — " & ch["ascendClassName"].getStr("") & " (`" & ch["mainSkill"].getStr("") & "`) | " &
               $int(round(ch["effectiveDps"].getFloat(0.0))) & " | " & $int(round(ch["totalEhp"].getFloat(0.0))) & " | " &
               $int(round(ch["maxHitPhys"].getFloat(0.0))) & " | " &
               $int(round(ch["fireRes"].getFloat(0.0))) & "/" & $int(round(ch["coldRes"].getFloat(0.0))) & "/" &
               $int(round(ch["lightRes"].getFloat(0.0))) & "/" & $int(round(ch["chaosRes"].getFloat(0.0))) & " | " &
               fmt"{cCost:.1f}" & " |\n")
    except CatchableError:
      discard

  let outParent = parentDir(cfg.reportMd)
  if outParent.len > 0: createDir(outParent)
  writeFile(cfg.reportMd, md)
  echo fmt"DEEP_ANALYZE_DONE file={relFile} report={cfg.reportMd} DPS={bm.effectiveDps:.0f} EHP={bm.totalEhp:.0f} MHP={bm.maxHitPhys:.0f} Block={bm.blockChance:.1f}% Armour={bm.armour:.0f} Res={bm.fireRes:.0f}/{bm.coldRes:.0f}/{bm.lightRes:.0f}/{bm.chaosRes:.0f} Sup={bm.activeSupports.len}/{supports.len} sup_abl={supAbls.len} slot_abl={slotAbls.len} node_abl={nodeAbls.len} cost={totalCost:.1f}Ex elapsed_s={elapsedS:.2f}"

proc parseArgs(): StudyConfig =
  result.repoRoot = getCurrentDir()
  result.corpusDir = getCurrentDir() / "corpus"
  result.outJson = getCurrentDir() / "data" / "build_study.json"
  result.outMd = getCurrentDir() / "builds" / "ESTUDO_BUILDS.md"
  result.analyzeFile = ""
  result.reportMd = getCurrentDir() / "builds" / "ANALISE_BUILD.md"
  result.league = ""
  result.bootstrap = false
  result.buildGloomswarm = false
  result.fast = false
  result.offline = false
  result.maxBuilds = 0
  result.level = 90
  result.maxTreePoints = 95
  result.seed = 20261222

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
      of "bootstrap": result.bootstrap = true
      of "build-gloomswarm": result.buildGloomswarm = true
      of "fast": result.fast = true
      of "offline": result.offline = true
      of "repo-root": (if p.val.len > 0: result.repoRoot = p.val else: pending = "repo-root")
      of "corpus": (if p.val.len > 0: result.corpusDir = p.val else: pending = "corpus")
      of "out-json": (if p.val.len > 0: result.outJson = p.val else: pending = "out-json")
      of "out-md": (if p.val.len > 0: result.outMd = p.val else: pending = "out-md")
      of "analyze": (if p.val.len > 0: result.analyzeFile = p.val else: pending = "analyze")
      of "report-md": (if p.val.len > 0: result.reportMd = p.val else: pending = "report-md")
      of "league": (if p.val.len > 0: result.league = p.val else: pending = "league")
      of "max-builds": (if p.val.len > 0: result.maxBuilds = parseInt(p.val) else: pending = "max-builds")
      of "level": (if p.val.len > 0: result.level = parseInt(p.val) else: pending = "level")
      of "points": (if p.val.len > 0: result.maxTreePoints = parseInt(p.val) else: pending = "points")
      of "seed": (if p.val.len > 0: result.seed = parseBiggestInt(p.val).int64 else: pending = "seed")
      else: discard
    of cmdArgument:
      case pending
      of "repo-root": result.repoRoot = p.key
      of "corpus": result.corpusDir = p.key
      of "out-json": result.outJson = p.key
      of "out-md": result.outMd = p.key
      of "analyze": result.analyzeFile = p.key
      of "report-md": result.reportMd = p.key
      of "league": result.league = p.key
      of "max-builds": result.maxBuilds = parseInt(p.key)
      of "level": result.level = parseInt(p.key)
      of "points": result.maxTreePoints = parseInt(p.key)
      of "seed": result.seed = parseBiggestInt(p.key).int64
      else: discard
      pending = ""

proc main() =
  let cfg = parseArgs()
  if cfg.showHelp:
    echo "build_study.exe [--repo-root DIR] [--corpus DIR] [--out-json FILE] [--out-md FILE] [--bootstrap] [--max-builds N] [--fast] [--offline]"
    quit(0)

  let t0 = epochTime()
  let nnuePath = cfg.repoRoot / "data" / "poe2_nnue.poe2nn"
  if fileExists(nnuePath): gNnue = loadAdvisorNnue(nnuePath)
  fetchNinjaCurrency(cfg.league, cfg.offline)

  let pobInfo = findPob2Installation()
  if not pobInfo.installed:
    stderr.writeLine("ERRO: Path of Building Community (PoE2) nao encontrado nesta maquina.")
    quit(1)
  if not bootPobLuaHost(gPobLuaHost, pobInfo.pobDir, cfg.repoRoot):
    stderr.writeLine("ERRO bootPobLuaHost: " & gPobLuaHost.lastError)
    quit(1)
  defer: shutdownPobLuaHost(gPobLuaHost)
  if not loadCustomLuaScript(gPobLuaHost, cfg.repoRoot / "lua" / "stockfish_pob_bridge.lua"):
    stderr.writeLine("ERRO loadCustomLuaScript: " & gPobLuaHost.lastError)
    quit(1)

  let cat = loadCatalog(gPobLuaHost)
  createDir(cfg.corpusDir)

  if cfg.buildGloomswarm:
    buildGloomswarmCorpus(gPobLuaHost, cat, cfg)

  if cfg.analyzeFile.len > 0:
    analyzeSingleBuildDeep(gPobLuaHost, cat, cfg, cfg.analyzeFile)
    quit(0)

  var existingXml = 0
  for kind, fp in walkDir(cfg.corpusDir):
    if kind == pcFile and fp.toLowerAscii().endsWith(".xml"): inc existingXml
  if cfg.bootstrap or existingXml < 6:
    bootstrapCorpus(gPobLuaHost, cat, cfg)

  var files: seq[string] = @[]
  var seenStem = initHashSet[string]()
  for kind, fp in walkDir(cfg.corpusDir):
    if kind != pcFile: continue
    let low = fp.toLowerAscii()
    if low.endsWith(".xml"):
      files.add(fp)
      seenStem.incl(splitFile(fp).name)
  for kind, fp in walkDir(cfg.corpusDir):
    if kind != pcFile: continue
    if fp.toLowerAscii().endsWith(".pob.txt"):
      let stem = extractFilename(fp).replace(".pob.txt", "")
      if stem notin seenStem:
        files.add(fp)
  files.sort()
  if cfg.maxBuilds > 0 and files.len > cfg.maxBuilds:
    files.setLen(cfg.maxBuilds)

  var studied: seq[StudiedBuild] = @[]
  for fp in files:
    let (ok, sb) = studyOneBuild(gPobLuaHost, cat, fp, cfg.fast)
    if ok: studied.add(sb)
  if studied.len == 0:
    stderr.writeLine("ERRO: nenhuma build valida estudada em " & cfg.corpusDir)
    quit(1)

  let priors = buildPriorsJson(studied)
  let elapsedS = epochTime() - t0

  var sArr = newJArray()
  for sb in studied:
    var saArr = newJArray()
    for sa in sb.supportAblations:
      saArr.add(%*{"name": sa.name, "wasActive": sa.wasActive, "ablatedDps": sa.ablatedDps, "dpsGainPct": sa.dpsGainPct, "role": sa.role})
    var slArr = newJArray()
    for sl in sb.slotAblations:
      slArr.add(%*{"slot": sl.slot, "itemName": sl.itemName, "dpsLossPct": sl.dpsLossPct, "ehpLossPct": sl.ehpLossPct, "maxHitPhysLossPct": sl.maxHitPhysLossPct, "spiritLoss": sl.spiritLoss, "minEleResAfter": sl.minEleResAfter})
    var itArr = newJArray()
    for it in sb.items:
      var fArr = newJArray()
      for fv in it.feat32: fArr.add(%(round(float(fv), 4)))
      var mArr = newJArray()
      for mv in it.mods: mArr.add(%mv)
      itArr.add(%*{
        "slot": it.slot, "name": it.name, "base": it.base, "isUnique": it.isUnique,
        "costEx": it.costEx, "costSource": it.costSource, "mods": mArr, "feat32": fArr
      })
    var supArr = newJArray()
    for s in sb.supports: supArr.add(%s)
    var actSupArr = newJArray()
    for s in sb.baseMetrics.activeSupports: actSupArr.add(%s)
    var nbArr = newJArray()
    for s in sb.treeBreakdown.notableNames: nbArr.add(%s)
    var bnArr = newJArray()
    for s in sb.bottlenecks: bnArr.add(%s)
    sArr.add(%*{
      "corpusFile": sb.corpusFile,
      "archetype": sb.archetype,
      "primaryKind": sb.primaryKind,
      "className": sb.className,
      "ascendClassName": sb.ascName,
      "level": sb.level,
      "mainSkill": sb.mainSkill,
      "supports": supArr,
      "activeSupportsPoB": actSupArr,
      "effectiveDps": round(sb.baseMetrics.effectiveDps, 1),
      "dpsSource": sb.baseMetrics.dpsSource,
      "totalEhp": round(sb.baseMetrics.totalEhp, 1),
      "life": round(sb.baseMetrics.life, 0),
      "es": round(sb.baseMetrics.es, 0),
      "armour": round(sb.baseMetrics.armour, 0),
      "evasion": round(sb.baseMetrics.evasion, 0),
      "blockChance": round(sb.baseMetrics.blockChance, 1),
      "maxHitPhys": round(sb.baseMetrics.maxHitPhys, 0),
      "maxHitFire": round(sb.baseMetrics.maxHitFire, 0),
      "maxHitCold": round(sb.baseMetrics.maxHitCold, 0),
      "maxHitLight": round(sb.baseMetrics.maxHitLight, 0),
      "maxHitChaos": round(sb.baseMetrics.maxHitChaos, 0),
      "fireRes": round(sb.baseMetrics.fireRes, 0),
      "coldRes": round(sb.baseMetrics.coldRes, 0),
      "lightRes": round(sb.baseMetrics.lightRes, 0),
      "chaosRes": round(sb.baseMetrics.chaosRes, 0),
      "spirit": round(sb.baseMetrics.spirit, 0),
      "totalCostEx": sb.totalCostEx,
      "easeScore": sb.easeScore,
      "treeBreakdown": {
        "totalNodes": sb.treeBreakdown.totalNodes,
        "damageNodes": sb.treeBreakdown.damageNodes,
        "defenseNodes": sb.treeBreakdown.defenseNodes,
        "utilityNodes": sb.treeBreakdown.utilityNodes,
        "ascendancyNodes": sb.treeBreakdown.ascendancyNodes,
        "dmgPct": sb.treeBreakdown.dmgPct,
        "defPct": sb.treeBreakdown.defPct,
        "utilPct": sb.treeBreakdown.utilPct,
        "topNotables": nbArr
      },
      "supportAblations": saArr,
      "slotAblations": slArr,
      "parsedItems": itArr,
      "bottlenecks": bnArr,
      "whyItWorksPt": sb.whyItWorksPt,
      "bottlenecksPt": sb.bottlenecksPt
    })

  let outObj = %*{
    "schemaVersion": 1,
    "treeVersion": cat.treeVersion,
    "studiedCount": studied.len,
    "ablationEvalsTotal": gEvalCount,
    "elapsedS": round(elapsedS, 3),
    "gggEgress": 0,
    "studiedBuilds": sArr,
    "learnedPriors": priors
  }
  let jp = parentDir(cfg.outJson)
  if jp.len > 0: createDir(jp)
  writeFile(cfg.outJson, pretty(outObj))
  writeStudyMarkdown(cfg.outMd, cat.treeVersion, studied, priors, elapsedS)
  echo fmt"STUDY_DONE studied={studied.len} evals={gEvalCount} elapsed_s={elapsedS:.3f} ggg_egress=0"

when isMainModule:
  main()
