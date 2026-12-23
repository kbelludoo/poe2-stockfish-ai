## Algorithmic Synergy-Graph & Multi-Piece Combo Miner for PoE 2 1.0 (pure Nim, zero deps).
## Scans REAL PoB2 1.0 node/unique/skill text to automatically discover constraint-solver
## pairs (e.g. Giant's Blood <-> The Vertex), scaling synergies (Block -> Fire/Dmg via
## Chernobog's Pillar + Legionstride + Lay Siege), Evasion->Armour (Iron Reflexes),
## 3-Ring Ritualist (Unfurled Finger + Mystic Attunement), and hidden high-multiplier
## sub-skills (Shadow Illusion sub-skill 3, Shockwave Totem sub-skill 2).
## ZERO hardcoded node IDs — every ID and unique name is discovered from PoB2 text!

import std/[strutils]

type
  SynNode* = object
    id*: int
    name*: string
    ascendancyName*: string
    isKeystone*: bool
    isNotable*: bool
    sd*: seq[string]

  SynSkill* = object
    name*: string
    skillId*: string
    isTotem*: bool
    isAttack*: bool
    isSpell*: bool
    isMinion*: bool
    subSkillCount*: int
    bestSubSkillIdx*: int
    bestSubSkillId*: string
    baseMultiplierLv20*: float
    weaponTypes*: seq[string]

  SynUnique* = object
    name*: string
    base*: string
    itemType*: string
    slot*: string
    reqLevel*: int
    raw*: string

  EarnedConfig* = object
    name*: string
    kind*: string  # "bool" or "number"
    val*: string
    source*: string

  SynergyPackage* = object
    id*: string
    title*: string
    reasonPt*: string
    archetypeKey*: string
    primaryKind*: string
    prefAttr*: string
    prefAscs*: seq[string]
    mainSkillName*: string
    mainActiveSkillIdx*: int
    weaponType*: string
    offhandType*: string
    enableRing3*: bool
    forcedNodeIds*: seq[int]
    uniqueNames*: seq[string]
    earnedConfigs*: seq[EarnedConfig]

proc joinedSd(n: SynNode): string =
  n.sd.join(" ").toLowerAscii()

proc addUniqueId(dst: var seq[int], id: int) =
  if id > 0 and id notin dst:
    dst.add(id)

proc addUniqueStr(dst: var seq[string], s: string) =
  if s.len > 0 and s notin dst:
    dst.add(s)

proc addEarnedCfg(dst: var seq[EarnedConfig], name, kind, val, source: string) =
  for ec in dst:
    if ec.name == name: return
  dst.add(EarnedConfig(name: name, kind: kind, val: val, source: source))

proc discoverSynergyPackages*(nodes: seq[SynNode], skills: seq[SynSkill], uniques: seq[SynUnique]): seq[SynergyPackage] =
  # 1. Indexar mecanicas reais a partir do texto do PoB2 1.0 (zero IDs fixos)
  var giantsBloodId = 0
  var ironReflexesId = 0
  var laySiegeId = 0
  var unfurledFingerId = 0
  var mysticAttunementId = 0
  var ritualistAsc = ""

  for n in nodes:
    let tx = joinedSd(n)
    if n.isKeystone:
      if "two-handed" in tx and "one hand" in tx and "triple attribute" in tx:
        giantsBloodId = n.id
      elif "converts all evasion rating to armour" in tx:
        ironReflexesId = n.id
    elif n.isNotable and n.ascendancyName.len == 0:
      if "damage per 1% chance to block" in tx or ("increased damage" in tx and "chance to block" in tx and "lay siege" in n.name.toLowerAscii()):
        laySiegeId = n.id
    elif n.ascendancyName.len > 0:
      if "+1 ring slot" in tx or "additional ring" in tx:
        unfurledFingerId = n.id
        ritualistAsc = n.ascendancyName
      elif "equipped rings" in tx and "25%" in tx:
        mysticAttunementId = n.id

  # Fallback sem nome de unique especifico: busca por propriedade mecanica
  var noAttrHelm = ""
  var blockDmgShield = ""
  var sprintBlockBoots = ""
  var sprintEvBody = ""
  var sprintRageAmulet = ""
  var highEvBody = ""
  var highEvScore = 0

  for u in uniques:
    let r = u.raw.toLowerAscii()
    let sl = u.slot
    if sl == "Helmet" and "no attribute requirements" in r:
      noAttrHelm = u.name
    elif sl == "Weapon 2" and u.itemType == "Shield" and "per 1% chance to block" in r:
      blockDmgShield = u.name
    elif sl == "Boots" and "block chance" in r and "sprinting" in r:
      sprintBlockBoots = u.name
    elif sl == "Body Armour" and ("while sprinting" in r or "smoke cloud" in r or "blinded" in r) and "evasion" in r:
      if sprintEvBody.len == 0 or "gloomform" in u.name.toLowerAscii():
        sprintEvBody = u.name
    elif sl == "Amulet" and "while sprinting" in r and ("rage" in r or "power charge" in r):
      sprintRageAmulet = u.name
    if sl == "Body Armour" and "evasion" in r:
      if "queen of the forest" in u.name.toLowerAscii():
        highEvBody = u.name
        highEvScore = 100
      elif highEvScore < 50 and "evasion rating" in r and "increased" in r:
        highEvBody = u.name
        highEvScore = 40

  # Detectar sub-skills ocultas de alto multiplicador compativeis com Two Hand Mace (zero hardcode de nome!)
  proc supportsWeapon(sk: SynSkill, wt: string): bool =
    if sk.weaponTypes.len == 0: return true
    let lowWt = wt.toLowerAscii()
    for w in sk.weaponTypes:
      if w.toLowerAscii() == lowWt: return true
    false

  var bestHiddenAttack: SynSkill
  var bestHiddenMult = 0.0
  var bestTotemSub: SynSkill
  var bestTotemMult = -1.0
  for sk in skills:
    if sk.bestSubSkillIdx > 1 and supportsWeapon(sk, "Two Hand Mace"):
      if sk.isTotem:
        if sk.baseMultiplierLv20 > bestTotemMult:
          bestTotemMult = sk.baseMultiplierLv20
          bestTotemSub = sk
      elif (not sk.isMinion) and (sk.baseMultiplierLv20 >= 8.0) and (sk.baseMultiplierLv20 > bestHiddenMult):
        bestHiddenMult = sk.baseMultiplierLv20
        bestHiddenAttack = sk

  # Pacote 1: Constraint-Solver Giant's Blood + No-Attr Helm + Block Shield/Boots + Sub-skill oculta + 3-Ring Ritualist
  if giantsBloodId > 0 and noAttrHelm.len > 0 and blockDmgShield.len > 0 and bestHiddenAttack.name.len > 0:
    var p = SynergyPackage(
      id: "syn_giantsblood_shadow_ritualist",
      title: "Giant's Blood + Sub-Skill Oculta + Block/Sprint (Auto-Descoberto)",
      reasonPt: "Grafo detectou Giant's Blood <-> " & noAttrHelm & " (zera STR triplicada), " &
                blockDmgShield & " + Lay Siege (escala Block em dano), " &
                "e sub-skill #" & $bestHiddenAttack.bestSubSkillIdx & " de " & bestHiddenAttack.name &
                " (mult Lv20 = " & $bestHiddenAttack.baseMultiplierLv20 & "x).",
      archetypeKey: "syn_shadow_ritualist",
      primaryKind: "melee_shield",
      prefAttr: "str",
      prefAscs: (if ritualistAsc.len > 0: @[ritualistAsc, "Titan"] else: @["Ritualist", "Titan"]),
      mainSkillName: bestHiddenAttack.name,
      mainActiveSkillIdx: bestHiddenAttack.bestSubSkillIdx,
      weaponType: "Two Hand Mace",
      offhandType: "Shield",
      enableRing3: unfurledFingerId > 0
    )
    addUniqueId(p.forcedNodeIds, giantsBloodId)
    addUniqueId(p.forcedNodeIds, ironReflexesId)
    addUniqueId(p.forcedNodeIds, laySiegeId)
    addUniqueId(p.forcedNodeIds, unfurledFingerId)
    addUniqueId(p.forcedNodeIds, mysticAttunementId)
    addUniqueStr(p.uniqueNames, noAttrHelm)
    addUniqueStr(p.uniqueNames, blockDmgShield)
    addUniqueStr(p.uniqueNames, sprintBlockBoots)
    addUniqueStr(p.uniqueNames, sprintEvBody)
    addUniqueStr(p.uniqueNames, sprintRageAmulet)
    result.add(p)

  # Pacote 2: Giant's Blood + 2H Mace + Shield Block Slam (Warrior / Titan / Smith)
  if giantsBloodId > 0 and noAttrHelm.len > 0 and blockDmgShield.len > 0:
    var p = SynergyPackage(
      id: "syn_giantsblood_block_slam",
      title: "Giant's Blood 2H Mace + Tower Shield Slam",
      reasonPt: "Combo Giant's Blood + " & noAttrHelm & " permite empunhar Two Hand Mace com " &
                blockDmgShield & " e converter Block em dano (Lay Siege + Block Shield).",
      archetypeKey: "syn_gb_block_slam",
      primaryKind: "melee_shield",
      prefAttr: "str",
      prefAscs: @["Titan", "Smith of Kitava", "Warbringer"],
      mainSkillName: "Sunder",
      mainActiveSkillIdx: 1,
      weaponType: "Two Hand Mace",
      offhandType: "Shield",
      enableRing3: false
    )
    addUniqueId(p.forcedNodeIds, giantsBloodId)
    addUniqueId(p.forcedNodeIds, laySiegeId)
    addUniqueStr(p.uniqueNames, noAttrHelm)
    addUniqueStr(p.uniqueNames, blockDmgShield)
    addUniqueStr(p.uniqueNames, sprintBlockBoots)
    result.add(p)

  # Pacote 3: Sub-skill oculta de Totem (ex.: Shockwave Totem #2)
  if bestTotemSub.name.len > 0:
    let p = SynergyPackage(
      id: "syn_totem_subskill_warbringer",
      title: "Totem com Sub-Skill de Dano (#" & $bestTotemSub.bestSubSkillIdx & ")",
      reasonPt: "Detector de sub-skills descobriu " & bestTotemSub.name & " sub-skill #" &
                $bestTotemSub.bestSubSkillIdx & " (" & bestTotemSub.bestSubSkillId & ") que realmente calcula DPS no PoB2.",
      archetypeKey: "syn_totem_quake",
      primaryKind: "totem",
      prefAttr: "str",
      prefAscs: @["Warbringer", "Titan"],
      mainSkillName: bestTotemSub.name,
      mainActiveSkillIdx: bestTotemSub.bestSubSkillIdx,
      weaponType: "Two Hand Mace",
      offhandType: "",
      enableRing3: false
    )
    result.add(p)

  # Pacote 4: Iron Reflexes + High-Evasion Body + Shield Fortress
  if ironReflexesId > 0 and highEvBody.len > 0:
    var p = SynergyPackage(
      id: "syn_iron_reflexes_fortress",
      title: "Fortaleza Iron Reflexes + Evasion Body + Shield",
      reasonPt: "Iron Reflexes converte toda Evasion de " & highEvBody & " em Armour real contra hits físicos.",
      archetypeKey: "syn_ir_fortress",
      primaryKind: "melee_shield",
      prefAttr: "str",
      prefAscs: @["Smith of Kitava", "Warbringer", "Titan"],
      mainSkillName: "Rolling Slam",
      mainActiveSkillIdx: 1,
      weaponType: "One Hand Mace",
      offhandType: "Shield",
      enableRing3: false
    )
    addUniqueId(p.forcedNodeIds, ironReflexesId)
    addUniqueId(p.forcedNodeIds, laySiegeId)
    addUniqueStr(p.uniqueNames, highEvBody)
    addUniqueStr(p.uniqueNames, blockDmgShield)
    result.add(p)

  # Pacote 5: Ritualist 3-Ring Caster (Unfurled Finger + Mystic Attunement)
  if unfurledFingerId > 0 and mysticAttunementId > 0:
    var p = SynergyPackage(
      id: "syn_ritualist_3ring_caster",
      title: "Ritualist 3 Anéis (+25% Mystic Attunement)",
      reasonPt: "Unfurled Finger adiciona Ring 3 e Mystic Attunement amplifica os 3 anéis + amuleto em +25%.",
      archetypeKey: "syn_ritualist_caster",
      primaryKind: "spell",
      prefAttr: "int",
      prefAscs: (if ritualistAsc.len > 0: @[ritualistAsc] else: @["Ritualist"]),
      mainSkillName: "Essence Drain",
      mainActiveSkillIdx: 1,
      weaponType: "Wand",
      offhandType: "Focus",
      enableRing3: true
    )
    addUniqueId(p.forcedNodeIds, unfurledFingerId)
    addUniqueId(p.forcedNodeIds, mysticAttunementId)
    result.add(p)

proc collectEarnedConfigs*(
  itemRawTexts: seq[string],
  activeSupports: seq[string],
  blockChance: float,
  baseCfgs: seq[EarnedConfig],
  utilitySkillNames: seq[string] = @[]
): seq[EarnedConfig] =
  result = baseCfgs
  var hasSprint = false
  var hasBlind = false
  var hasBlockedRecent = false
  var hasItemRage = false
  var hasItemPowerCharge = false
  for raw in itemRawTexts:
    let low = raw.toLowerAscii()
    if "while sprinting" in low: hasSprint = true
    if "blinded" in low or "smoke cloud" in low: hasBlind = true
    if "blocked recently" in low: hasBlockedRecent = true
    if "gain" in low and "rage" in low: hasItemRage = true
    if "gain a power charge" in low: hasItemPowerCharge = true
  var hasRage = false
  var hasShock = false
  for s in activeSupports:
    let sl = s.toLowerAscii()
    if "rage" in sl: hasRage = true
    if "static shocks" in sl or "overcharge" in sl or "conduction" in sl: hasShock = true
  var hasWither = false
  for u in utilitySkillNames:
    let ul = u.toLowerAscii()
    if "withering presence" in ul: hasWither = true
  if hasRage or hasItemRage:
    addEarnedCfg(result, "multiplierRage", "number", "25", (if hasRage: "Suporte Rage ativo" else: "Item gera Rage"))
  if hasItemPowerCharge:
    addEarnedCfg(result, "usePowerCharges", "bool", "true", "Item gera Power Charges")
  if hasWither:
    addEarnedCfg(result, "multiplierWitheredStackCount", "number", "10", "Withering Presence ativo")
  if hasShock:
    addEarnedCfg(result, "conditionEnemyShocked", "bool", "true", "Suporte de Shock ativo")
  if hasBlind:
    addEarnedCfg(result, "conditionEnemyBlinded", "bool", "true", "Item cega inimigos na Presence / Smoke Cloud")
  if hasSprint:
    addEarnedCfg(result, "conditionSprinting", "bool", "true", "Item com modificador while Sprinting")
  if hasBlockedRecent and blockChance >= 20.0:
    addEarnedCfg(result, "conditionBlockedRecently", "bool", "true", "Mod blocked recently + Block >= 20%")

proc earnedConfigsToJsonStr*(cfgs: seq[EarnedConfig]): string =
  var parts: seq[string] = @[]
  for ec in cfgs:
    parts.add(ec.name & "=" & ec.val)
  parts.join(", ")

proc discoverAtomicBundles*(nodes: seq[SynNode], uniques: seq[SynUnique]): seq[tuple[name: string, uniqueNames: seq[string], forcedNodeIds: seq[int]]] =
  var noAttrHelm = ""
  var blockShield = ""
  var sprintBoots = ""
  var evBody = ""
  for u in uniques:
    let r = u.raw.toLowerAscii()
    if u.slot == "Helmet" and "no attribute requirements" in r: noAttrHelm = u.name
    elif u.slot == "Weapon 2" and u.itemType == "Shield" and "per 1% chance to block" in r: blockShield = u.name
    elif u.slot == "Boots" and "block chance" in r and "sprinting" in r: sprintBoots = u.name
    elif u.slot == "Body Armour" and "blinded" in r and "evasion" in r: evBody = u.name
  var ironRefId = 0
  var laySiegeId = 0
  for n in nodes:
    let tx = joinedSd(n)
    if n.isKeystone and "converts all evasion rating to armour" in tx: ironRefId = n.id
    elif n.isNotable and "damage per 1% chance to block" in tx: laySiegeId = n.id
  if blockShield.len > 0 and sprintBoots.len > 0:
    var fids: seq[int] = @[]
    addUniqueId(fids, laySiegeId)
    result.add(("block_scaling_bundle", @[blockShield, sprintBoots], fids))
  if evBody.len > 0 and ironRefId > 0:
    result.add(("iron_reflexes_blind_bundle", @[evBody], @[ironRefId]))
  if noAttrHelm.len > 0 and blockShield.len > 0:
    result.add(("no_attr_shield_bundle", @[noAttrHelm, blockShield], @[]))
