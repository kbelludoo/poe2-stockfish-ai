## Algorithmic Synergy-Graph & Multi-Piece Combo Miner for PoE 2 1.0 (pure Nim, zero deps).
## Scans REAL PoB2 1.0 node/unique/skill text to automatically discover constraint-solver
## pairs (e.g. Giant's Blood <-> The Vertex), scaling synergies (Block -> Fire/Dmg via
## Chernobog's Pillar + Legionstride + Lay Siege), Evasion->Armour (Iron Reflexes),
## 3-Ring Ritualist (Unfurled Finger + Mystic Attunement), and hidden high-multiplier
## sub-skills (Shadow Illusion sub-skill 3, Shockwave Totem sub-skill 2).
## ZERO hardcoded node IDs Ã¢â‚¬â€ every ID and unique name is discovered from PoB2 text!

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
    secondaryMetaName*: string
    secondarySkillName*: string
    secondaryCount*: int
    weaponType*: string
    offhandType*: string
    gearMode*: string
    immortalCandidate*: bool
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
  # Defensive / Immortal mechanics discovered from real PoB2 1.0 node text (zero hardcoded IDs)
  var chaosInocId = 0
  var turtleCharmId = 0
  var renlyTrainingId = 0
  var implodingImpactsId = 0
  var smithMasterworkId = 0
  var forgedInFlameId = 0
  var coalStokerId = 0
  var internalLayerId = 0
  var moltenSymbolId = 0
  var heatproofingId = 0
  var dedicationKitavaId = 0
  var flowingMetalId = 0
  var chayulaGiftId = 0
  var sacredRitualsId = 0
  var fourthTeachingId = 0
  var unnaturalResId = 0
  var sanguimancyId = 0
  var bloodBarbsId = 0
  var graspingWoundsId = 0
  var deadeyeProjId = 0
  var stormweaverArcId = 0

  for n in nodes:
    let tx = joinedSd(n)
    let an = n.ascendancyName.toLowerAscii()
    if n.isKeystone:
      if "two-handed" in tx and "one hand" in tx and "triple attribute" in tx:
        giantsBloodId = n.id
      elif "converts all evasion rating to armour" in tx:
        ironReflexesId = n.id
      elif "maximum life is 1" in tx and "immune to chaos" in tx:
        chaosInocId = n.id
    elif n.isNotable and n.ascendancyName.len == 0:
      if "damage per 1% chance to block" in tx or ("increased damage" in tx and "chance to block" in tx and "lay siege" in n.name.toLowerAscii()):
        laySiegeId = n.id
      elif "+2% to maximum fire resistance" in tx:
        unnaturalResId = n.id
    elif n.ascendancyName.len > 0:
      if "+1 ring slot" in tx or "additional ring" in tx:
        unfurledFingerId = n.id
        ritualistAsc = n.ascendancyName
      elif "equipped rings" in tx and "25%" in tx:
        mysticAttunementId = n.id
      elif "warbringer" in an:
        if "maximum block chance is 75%" in tx: turtleCharmId = n.id
        elif "35% base chance to block" in tx: renlyTrainingId = n.id
        elif "break enemy armour to below 0" in tx: implodingImpactsId = n.id
      elif "smith of kitava" in an:
        if "can only use a normal body armour" in tx: smithMasterworkId = n.id
        elif "maximum fire resistance also grant maximum cold and lightning" in tx: forgedInFlameId = n.id
        elif "modifiers to fire resistance also grant cold and lightning" in tx: coalStokerId = n.id
        elif "100% reduced critical damage bonus" in tx: internalLayerId = n.id
        elif "25% of physical damage from hits taken as fire" in tx: moltenSymbolId = n.id
        elif "unaffected by damaging ailments" in tx: heatproofingId = n.id
        elif "100% of armour also applies to chaos" in tx: dedicationKitavaId = n.id
        elif "50% of armour also applies to elemental" in tx: flowingMetalId = n.id
      elif "acolyte of chayula" in an:
        if "20% of physical damage taken as chaos" in tx: chayulaGiftId = n.id
      elif "disciple of varashta" in an:
        if "60% of your current energy shield is added to your armour" in tx: sacredRitualsId = n.id
        elif "-1 second to base energy shield recharge delay" in tx: fourthTeachingId = n.id
      elif "blood mage" in an:
        if "sanguimancy" in n.name.toLowerAscii() or "life remnants" in tx: sanguimancyId = n.id
        elif "blood barbs" in n.name.toLowerAscii() or ("elemental damage" in tx and "bleed" in tx): bloodBarbsId = n.id
        elif "grasping wounds" in n.name.toLowerAscii() or "loss of life" in tx: graspingWoundsId = n.id
      elif "deadeye" in an and n.isNotable and deadeyeProjId == 0:
        if "tailwind" in tx or "additional projectile" in tx: deadeyeProjId = n.id
      elif "stormweaver" in an and n.isNotable and stormweaverArcId == 0:
        if "arcane surge" in tx or "elemental storm" in tx or "two shocks" in tx: stormweaverArcId = n.id

  # Fallback sem nome de unique especifico: busca por propriedade mecanica
  var noAttrHelm = ""
  var blockDmgShield = ""
  var sprintBlockBoots = ""
  var sprintEvBody = ""
  var sprintRageAmulet = ""
  var highEvBody = ""
  var highEvScore = 0
  var rathpithFocus = ""
  var vestigeHelm = ""
  var magebloodBelt = ""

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
    if sl == "Weapon 2" and "per 100 maximum life" in r and "non-channelling spells" in r:
      rathpithFocus = u.name
    elif sl == "Helmet" and "enemies in your presence are blinded" in r and "chill" in r:
      vestigeHelm = u.name
    elif sl == "Belt" and ("mage's legacies" in r or "legacy of amethyst" in r):
      magebloodBelt = u.name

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
      reasonPt: "Iron Reflexes converte toda Evasion de " & highEvBody & " em Armour real contra hits fÃƒÂ­sicos.",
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

  # Pacotes Imortais + Dano Maximo (v6 Ã¢â‚¬â€ descobertos automaticamente por texto real do PoB2 1.0)
  if turtleCharmId > 0 and renlyTrainingId > 0 and giantsBloodId > 0 and noAttrHelm.len > 0 and blockDmgShield.len > 0 and bestHiddenAttack.name.len > 0:
    var p = SynergyPackage(
      id: "imm_warbringer_75block_shadow",
      title: "Warbringer 75% Block Fortress + Shadow Illusion#3",
      reasonPt: "Turtle Charm (75% Max Block) + Renly's Training (35% Base Block) + Chernobog's Pillar + Lay Siege + Giant's Blood/The Vertex + " & bestHiddenAttack.name & " #" & $bestHiddenAttack.bestSubSkillIdx & ".",
      archetypeKey: "imm_wb_block_shadow",
      primaryKind: "melee_shield",
      prefAttr: "str",
      prefAscs: @["Warbringer"],
      mainSkillName: bestHiddenAttack.name,
      mainActiveSkillIdx: bestHiddenAttack.bestSubSkillIdx,
      weaponType: "Two Hand Mace",
      offhandType: "Shield",
      gearMode: "max_block",
      immortalCandidate: true
    )
    addUniqueId(p.forcedNodeIds, turtleCharmId)
    addUniqueId(p.forcedNodeIds, renlyTrainingId)
    addUniqueId(p.forcedNodeIds, implodingImpactsId)
    addUniqueId(p.forcedNodeIds, giantsBloodId)
    addUniqueId(p.forcedNodeIds, ironReflexesId)
    addUniqueId(p.forcedNodeIds, laySiegeId)
    addUniqueStr(p.uniqueNames, noAttrHelm)
    addUniqueStr(p.uniqueNames, blockDmgShield)
    addUniqueStr(p.uniqueNames, sprintBlockBoots)
    addUniqueStr(p.uniqueNames, sprintEvBody)
    addUniqueStr(p.uniqueNames, sprintRageAmulet)
    result.add(p)

  if smithMasterworkId > 0 and forgedInFlameId > 0 and giantsBloodId > 0 and noAttrHelm.len > 0 and blockDmgShield.len > 0 and bestHiddenAttack.name.len > 0:
    var p = SynergyPackage(
      id: "imm_smith_maxres_shadow",
      title: "Smith of Kitava Max-Res + Crit Immune + Shadow Illusion#3",
      reasonPt: "Smith's Masterwork (Normal Body Armour) + Internal Layer (Crit Immune) + Molten Symbol (25% Phys->Fire) + Forged in Flame (Max Fire->All) + Dedication to Kitava/Flowing Metal + Giant's Blood/The Vertex + Chernobog + " & bestHiddenAttack.name & " #" & $bestHiddenAttack.bestSubSkillIdx & ".",
      archetypeKey: "imm_smith_shadow",
      primaryKind: "melee_shield",
      prefAttr: "str",
      prefAscs: @["Smith of Kitava"],
      mainSkillName: bestHiddenAttack.name,
      mainActiveSkillIdx: bestHiddenAttack.bestSubSkillIdx,
      weaponType: "Two Hand Mace",
      offhandType: "Shield",
      gearMode: "smith_normal_body",
      immortalCandidate: true
    )
    addUniqueId(p.forcedNodeIds, smithMasterworkId)
    addUniqueId(p.forcedNodeIds, forgedInFlameId)
    addUniqueId(p.forcedNodeIds, coalStokerId)
    addUniqueId(p.forcedNodeIds, internalLayerId)
    addUniqueId(p.forcedNodeIds, moltenSymbolId)
    addUniqueId(p.forcedNodeIds, heatproofingId)
    addUniqueId(p.forcedNodeIds, dedicationKitavaId)
    addUniqueId(p.forcedNodeIds, flowingMetalId)
    addUniqueId(p.forcedNodeIds, unnaturalResId)
    addUniqueId(p.forcedNodeIds, giantsBloodId)
    addUniqueId(p.forcedNodeIds, laySiegeId)
    addUniqueStr(p.uniqueNames, noAttrHelm)
    addUniqueStr(p.uniqueNames, blockDmgShield)
    addUniqueStr(p.uniqueNames, sprintBlockBoots)
    addUniqueStr(p.uniqueNames, sprintRageAmulet)
    result.add(p)

  if chaosInocId > 0 and chayulaGiftId > 0 and giantsBloodId > 0 and noAttrHelm.len > 0 and blockDmgShield.len > 0 and bestHiddenAttack.name.len > 0:
    var p = SynergyPackage(
      id: "imm_chayula_ci_shadow",
      title: "Acolyte of Chayula CI (100% Chaos+Bleed Immune + 20% Phys->0) + Shadow Illusion#3",
      reasonPt: "Chaos Inoculation (Life=1, imune a Chaos e Bleed) + Chayula's Gift (20% Phys taken as Chaos -> ANULADO!) + Pure ES + Giant's Blood/The Vertex + Chernobog + " & bestHiddenAttack.name & " #" & $bestHiddenAttack.bestSubSkillIdx & ".",
      archetypeKey: "imm_chayula_ci_shadow",
      primaryKind: "melee_shield",
      prefAttr: "int",
      prefAscs: @["Acolyte of Chayula"],
      mainSkillName: bestHiddenAttack.name,
      mainActiveSkillIdx: bestHiddenAttack.bestSubSkillIdx,
      weaponType: "Two Hand Mace",
      offhandType: "Shield",
      gearMode: "ci_es",
      immortalCandidate: true
    )
    addUniqueId(p.forcedNodeIds, chaosInocId)
    addUniqueId(p.forcedNodeIds, chayulaGiftId)
    addUniqueId(p.forcedNodeIds, giantsBloodId)
    addUniqueId(p.forcedNodeIds, laySiegeId)
    addUniqueStr(p.uniqueNames, noAttrHelm)
    addUniqueStr(p.uniqueNames, blockDmgShield)
    addUniqueStr(p.uniqueNames, sprintBlockBoots)
    addUniqueStr(p.uniqueNames, sprintRageAmulet)
    result.add(p)

  if chaosInocId > 0 and sacredRitualsId > 0 and giantsBloodId > 0 and noAttrHelm.len > 0 and blockDmgShield.len > 0 and bestHiddenAttack.name.len > 0:
    var p = SynergyPackage(
      id: "imm_varashta_ci_shadow",
      title: "Disciple of Varashta CI (60% ES->Armour) + Shadow Illusion#3",
      reasonPt: "Chaos Inoculation (imune a Chaos e Bleed) + Sacred Rituals (60% do ES vira Armour!) + The Fourth Teaching + Pure ES + Giant's Blood/The Vertex + Chernobog + " & bestHiddenAttack.name & " #" & $bestHiddenAttack.bestSubSkillIdx & ".",
      archetypeKey: "imm_varashta_ci_shadow",
      primaryKind: "melee_shield",
      prefAttr: "int",
      prefAscs: @["Disciple of Varashta"],
      mainSkillName: bestHiddenAttack.name,
      mainActiveSkillIdx: bestHiddenAttack.bestSubSkillIdx,
      weaponType: "Two Hand Mace",
      offhandType: "Shield",
      gearMode: "ci_es",
      immortalCandidate: true
    )
    addUniqueId(p.forcedNodeIds, chaosInocId)
    addUniqueId(p.forcedNodeIds, sacredRitualsId)
    addUniqueId(p.forcedNodeIds, fourthTeachingId)
    addUniqueId(p.forcedNodeIds, giantsBloodId)
    addUniqueId(p.forcedNodeIds, laySiegeId)
    addUniqueStr(p.uniqueNames, noAttrHelm)
    addUniqueStr(p.uniqueNames, blockDmgShield)
    addUniqueStr(p.uniqueNames, sprintBlockBoots)
    addUniqueStr(p.uniqueNames, sprintRageAmulet)
    result.add(p)

  if turtleCharmId > 0 and renlyTrainingId > 0 and giantsBloodId > 0 and noAttrHelm.len > 0 and blockDmgShield.len > 0:
    var p = SynergyPackage(
      id: "imm_warbringer_75block_sunder",
      title: "Warbringer 75% Block Fortress + Sunder",
      reasonPt: "Turtle Charm (75% Max Block) + Renly's Training (35% Base Block) + Chernobog's Pillar + Lay Siege + Giant's Blood/The Vertex + Sunder.",
      archetypeKey: "imm_wb_block_sunder",
      primaryKind: "melee_shield",
      prefAttr: "str",
      prefAscs: @["Warbringer"],
      mainSkillName: "Sunder",
      mainActiveSkillIdx: 1,
      weaponType: "Two Hand Mace",
      offhandType: "Shield",
      gearMode: "max_block",
      immortalCandidate: true
    )
    addUniqueId(p.forcedNodeIds, turtleCharmId)
    addUniqueId(p.forcedNodeIds, renlyTrainingId)
    addUniqueId(p.forcedNodeIds, implodingImpactsId)
    addUniqueId(p.forcedNodeIds, giantsBloodId)
    addUniqueId(p.forcedNodeIds, laySiegeId)
    addUniqueStr(p.uniqueNames, noAttrHelm)
    addUniqueStr(p.uniqueNames, blockDmgShield)
    addUniqueStr(p.uniqueNames, sprintBlockBoots)
    addUniqueStr(p.uniqueNames, sprintRageAmulet)
    result.add(p)

  # Pacotes Imortais + Dano Maximo v8.0 (skills reais de alto DPS no PoB2 v0.27.0)
  if turtleCharmId > 0 and renlyTrainingId > 0 and giantsBloodId > 0 and noAttrHelm.len > 0 and blockDmgShield.len > 0:
    var p = SynergyPackage(
      id: "imm_warbringer_75block_hammer",
      title: "Warbringer 75% Block Fortress + Hammer of the Gods",
      reasonPt: "Turtle Charm (75% Max Block) + Renly's Training (35% Base Block) + Chernobog's Pillar + Lay Siege + Giant's Blood/The Vertex + Hammer of the Gods.",
      archetypeKey: "imm_wb_block_hammer",
      primaryKind: "melee_shield",
      prefAttr: "str",
      prefAscs: @["Warbringer"],
      mainSkillName: "Hammer of the Gods",
      mainActiveSkillIdx: 1,
      weaponType: "Two Hand Mace",
      offhandType: "Shield",
      gearMode: "max_block",
      immortalCandidate: true
    )
    addUniqueId(p.forcedNodeIds, turtleCharmId)
    addUniqueId(p.forcedNodeIds, renlyTrainingId)
    addUniqueId(p.forcedNodeIds, implodingImpactsId)
    addUniqueId(p.forcedNodeIds, giantsBloodId)
    addUniqueId(p.forcedNodeIds, ironReflexesId)
    addUniqueId(p.forcedNodeIds, laySiegeId)
    addUniqueStr(p.uniqueNames, noAttrHelm)
    addUniqueStr(p.uniqueNames, blockDmgShield)
    addUniqueStr(p.uniqueNames, sprintBlockBoots)
    addUniqueStr(p.uniqueNames, sprintEvBody)
    addUniqueStr(p.uniqueNames, sprintRageAmulet)
    result.add(p)

  if smithMasterworkId > 0 and forgedInFlameId > 0 and giantsBloodId > 0 and noAttrHelm.len > 0 and blockDmgShield.len > 0:
    var p = SynergyPackage(
      id: "imm_smith_maxres_sunder",
      title: "Smith of Kitava Max-Res + Crit/Ailment Immune + Sunder",
      reasonPt: "Smith's Masterwork (Normal Body Armour) + Internal Layer (Crit Immune) + Heatproofing (Ailment Immune) + Molten Symbol (25% Phys->Fire) + Forged in Flame (Max Fire->All) + Dedication to Kitava/Flowing Metal + Giant's Blood/The Vertex + Chernobog + Sunder.",
      archetypeKey: "imm_smith_sunder",
      primaryKind: "melee_shield",
      prefAttr: "str",
      prefAscs: @["Smith of Kitava"],
      mainSkillName: "Sunder",
      mainActiveSkillIdx: 1,
      weaponType: "Two Hand Mace",
      offhandType: "Shield",
      gearMode: "smith_normal_body",
      immortalCandidate: true
    )
    addUniqueId(p.forcedNodeIds, smithMasterworkId)
    addUniqueId(p.forcedNodeIds, forgedInFlameId)
    addUniqueId(p.forcedNodeIds, coalStokerId)
    addUniqueId(p.forcedNodeIds, internalLayerId)
    addUniqueId(p.forcedNodeIds, moltenSymbolId)
    addUniqueId(p.forcedNodeIds, heatproofingId)
    addUniqueId(p.forcedNodeIds, dedicationKitavaId)
    addUniqueId(p.forcedNodeIds, flowingMetalId)
    addUniqueId(p.forcedNodeIds, unnaturalResId)
    addUniqueId(p.forcedNodeIds, giantsBloodId)
    addUniqueId(p.forcedNodeIds, laySiegeId)
    addUniqueStr(p.uniqueNames, noAttrHelm)
    addUniqueStr(p.uniqueNames, blockDmgShield)
    addUniqueStr(p.uniqueNames, sprintBlockBoots)
    addUniqueStr(p.uniqueNames, sprintRageAmulet)
    result.add(p)

  if smithMasterworkId > 0 and forgedInFlameId > 0 and giantsBloodId > 0 and noAttrHelm.len > 0 and blockDmgShield.len > 0:
    var p = SynergyPackage(
      id: "imm_smith_maxres_hammer",
      title: "Smith of Kitava Max-Res + Crit/Ailment Immune + Hammer of the Gods",
      reasonPt: "Smith's Masterwork (Normal Body Armour) + Internal Layer (Crit Immune) + Heatproofing (Ailment Immune) + Molten Symbol (25% Phys->Fire) + Forged in Flame (Max Fire->All) + Dedication to Kitava/Flowing Metal + Giant's Blood/The Vertex + Chernobog + Hammer of the Gods.",
      archetypeKey: "imm_smith_hammer",
      primaryKind: "melee_shield",
      prefAttr: "str",
      prefAscs: @["Smith of Kitava"],
      mainSkillName: "Hammer of the Gods",
      mainActiveSkillIdx: 1,
      weaponType: "Two Hand Mace",
      offhandType: "Shield",
      gearMode: "smith_normal_body",
      immortalCandidate: true
    )
    addUniqueId(p.forcedNodeIds, smithMasterworkId)
    addUniqueId(p.forcedNodeIds, forgedInFlameId)
    addUniqueId(p.forcedNodeIds, coalStokerId)
    addUniqueId(p.forcedNodeIds, internalLayerId)
    addUniqueId(p.forcedNodeIds, moltenSymbolId)
    addUniqueId(p.forcedNodeIds, heatproofingId)
    addUniqueId(p.forcedNodeIds, dedicationKitavaId)
    addUniqueId(p.forcedNodeIds, flowingMetalId)
    addUniqueId(p.forcedNodeIds, unnaturalResId)
    addUniqueId(p.forcedNodeIds, giantsBloodId)
    addUniqueId(p.forcedNodeIds, laySiegeId)
    addUniqueStr(p.uniqueNames, noAttrHelm)
    addUniqueStr(p.uniqueNames, blockDmgShield)
    addUniqueStr(p.uniqueNames, sprintBlockBoots)
    addUniqueStr(p.uniqueNames, sprintRageAmulet)
    result.add(p)

  if chaosInocId > 0 and chayulaGiftId > 0:
    var p = SynergyPackage(
      id: "imm_chayula_ci_icestrike",
      title: "Acolyte of Chayula CI (100% Chaos+Bleed Immune + 20% Phys->0) + Ice Strike",
      reasonPt: "Chaos Inoculation (Life=1, imune a Chaos e Bleed) + Chayula's Gift (20% Phys taken as Chaos -> anulado!) + Pure ES + Ice Strike (Quarterstaff).",
      archetypeKey: "imm_chayula_ci_icestrike",
      primaryKind: "monk",
      prefAttr: "dex",
      prefAscs: @["Acolyte of Chayula"],
      mainSkillName: "Ice Strike",
      mainActiveSkillIdx: 1,
      weaponType: "Quarterstaff",
      offhandType: "",
      gearMode: "ci_es",
      immortalCandidate: true
    )
    addUniqueId(p.forcedNodeIds, chaosInocId)
    addUniqueId(p.forcedNodeIds, chayulaGiftId)
    if noAttrHelm.len > 0: addUniqueStr(p.uniqueNames, noAttrHelm)
    result.add(p)

  if chaosInocId > 0 and sacredRitualsId > 0:
    var p = SynergyPackage(
      id: "imm_varashta_ci_spark",
      title: "Disciple of Varashta CI (60% ES->Armour) + Spark",
      reasonPt: "Chaos Inoculation (Life=1, imune a Chaos e Bleed) + Sacred Rituals (60% do ES vira Armour!) + The Fourth Teaching + Pure ES + Spark.",
      archetypeKey: "imm_varashta_ci_spark",
      primaryKind: "spell",
      prefAttr: "int",
      prefAscs: @["Disciple of Varashta"],
      mainSkillName: "Spark",
      mainActiveSkillIdx: 1,
      weaponType: "Wand",
      offhandType: "Focus",
      gearMode: "ci_es",
      immortalCandidate: true
    )
    addUniqueId(p.forcedNodeIds, chaosInocId)
    addUniqueId(p.forcedNodeIds, sacredRitualsId)
    addUniqueId(p.forcedNodeIds, fourthTeachingId)
    if noAttrHelm.len > 0: addUniqueStr(p.uniqueNames, noAttrHelm)
    result.add(p)

  # 4 pacotes adicionais de endgame / mirror-tier (PoB2 v0.27.0)
  if rathpithFocus.len > 0 and (sanguimancyId > 0 or bloodBarbsId > 0):
    var p = SynergyPackage(
      id: "syn_bloodmage_rathpith_exsang",
      title: "Blood Mage Rathpith Globe + Exsanguinate",
      reasonPt: "Sanguimancy + Blood Barbs + Grasping Wounds + Rathpith Globe (escala crítico e dano de spells com Vida máxima) + Vestige of Darkness.",
      archetypeKey: "bm_rathpith_exsang",
      primaryKind: "spell",
      prefAttr: "int",
      prefAscs: @["Blood Mage"],
      mainSkillName: "Exsanguinate",
      mainActiveSkillIdx: 1,
      weaponType: "Wand",
      offhandType: "Focus",
      gearMode: "life_caster"
    )
    addUniqueId(p.forcedNodeIds, sanguimancyId)
    addUniqueId(p.forcedNodeIds, bloodBarbsId)
    addUniqueId(p.forcedNodeIds, graspingWoundsId)
    addUniqueStr(p.uniqueNames, rathpithFocus)
    addUniqueStr(p.uniqueNames, vestigeHelm)
    result.add(p)

  if rathpithFocus.len > 0 and magebloodBelt.len > 0 and (sanguimancyId > 0 or graspingWoundsId > 0):
    var p = SynergyPackage(
      id: "syn_bloodmage_mageblood_fortress",
      title: "Blood Mage Mirror-Tier (Rathpith + Mageblood)",
      reasonPt: "Combo mirror-tier: Blood Mage (Sanguimancy/Blood Barbs/Grasping Wounds) + Rathpith Globe + Vestige of Darkness + Mageblood (Mage's Legacies permanentes).",
      archetypeKey: "bm_mageblood_fortress",
      primaryKind: "spell",
      prefAttr: "int",
      prefAscs: @["Blood Mage"],
      mainSkillName: "Exsanguinate",
      mainActiveSkillIdx: 1,
      weaponType: "Wand",
      offhandType: "Focus",
      gearMode: "life_caster",
      immortalCandidate: true
    )
    addUniqueId(p.forcedNodeIds, sanguimancyId)
    addUniqueId(p.forcedNodeIds, bloodBarbsId)
    addUniqueId(p.forcedNodeIds, graspingWoundsId)
    addUniqueStr(p.uniqueNames, rathpithFocus)
    addUniqueStr(p.uniqueNames, vestigeHelm)
    addUniqueStr(p.uniqueNames, magebloodBelt)
    result.add(p)

  if deadeyeProjId > 0:
    var p = SynergyPackage(
      id: "syn_deadeye_crit_bow",
      title: "Deadeye Crit Bow (Tailwind/Proj)",
      reasonPt: "Deadeye com Tailwind/projéteis extras + arco/aljava escalando dano crítico e mobilidade.",
      archetypeKey: "deadeye_crit_bow",
      primaryKind: "bow",
      prefAttr: "dex",
      prefAscs: @["Deadeye"],
      mainSkillName: "Lightning Arrow",
      mainActiveSkillIdx: 1,
      weaponType: "Bow",
      offhandType: "Quiver"
    )
    addUniqueId(p.forcedNodeIds, deadeyeProjId)
    addUniqueStr(p.uniqueNames, noAttrHelm)
    result.add(p)

  if stormweaverArcId > 0:
    let swMode = if chaosInocId > 0: "ci_es" else: "pure_es"
    let swReason = if chaosInocId > 0:
      "Stormweaver com Arcane Surge / Elemental Storm / choque duplo + Chaos Inoculation (Life=1, ChaosRes=100%) + Pure ES."
    else:
      "Stormweaver com Arcane Surge / Elemental Storm / choque duplo + equipamento Pure ES."
    var p = SynergyPackage(
      id: "syn_stormweaver_archmage_es",
      title: (if chaosInocId > 0: "Stormweaver CI Pure ES Caster" else: "Stormweaver Pure ES Caster"),
      reasonPt: swReason,
      archetypeKey: "stormweaver_es",
      primaryKind: "spell",
      prefAttr: "int",
      prefAscs: @["Stormweaver"],
      mainSkillName: "Spark",
      mainActiveSkillIdx: 1,
      weaponType: "Wand",
      offhandType: "Focus",
      gearMode: swMode
    )
    addUniqueId(p.forcedNodeIds, stormweaverArcId)
    if chaosInocId > 0:
      addUniqueId(p.forcedNodeIds, chaosInocId)
    result.add(p)

  # Pacotes v9.0: Combos Multi-Skill / Meta-Triggers + Fortalezas Anti-One-Shot (Alto MHP)
  if chaosInocId > 0 and sacredRitualsId > 0:
    var p = SynergyPackage(
      id: "syn_coc_varashta_spark_comet",
      title: "Disciple of Varashta CI + Cast on Critical (Spark + Comet)",
      reasonPt: "Combo multi-skill (includeInFullDPS): Spark principal dispara Comet via Cast on Critical com Chaos Inoculation (Life=1, ChaosRes=100%) e Sacred Rituals (60% ES->Armour).",
      archetypeKey: "coc_varashta_spark_comet",
      primaryKind: "spell",
      prefAttr: "int",
      prefAscs: @["Disciple of Varashta"],
      mainSkillName: "Spark",
      mainActiveSkillIdx: 1,
      secondaryMetaName: "Cast on Critical",
      secondarySkillName: "Comet",
      secondaryCount: 1,
      weaponType: "Wand",
      offhandType: "Focus",
      gearMode: "ci_es",
      immortalCandidate: true
    )
    addUniqueId(p.forcedNodeIds, chaosInocId)
    addUniqueId(p.forcedNodeIds, sacredRitualsId)
    addUniqueId(p.forcedNodeIds, fourthTeachingId)
    if noAttrHelm.len > 0: addUniqueStr(p.uniqueNames, noAttrHelm)
    result.add(p)

  if stormweaverArcId > 0:
    var p = SynergyPackage(
      id: "syn_coc_stormweaver_spark_comet",
      title: "Stormweaver CI + Cast on Critical (Spark + Comet)",
      reasonPt: "Combo multi-skill (includeInFullDPS): Spark dispara Comet via Cast on Critical com Stormweaver + Chaos Inoculation (Life=1, ChaosRes=100%).",
      archetypeKey: "coc_stormweaver_spark_comet",
      primaryKind: "spell",
      prefAttr: "int",
      prefAscs: @["Stormweaver"],
      mainSkillName: "Spark",
      mainActiveSkillIdx: 1,
      secondaryMetaName: "Cast on Critical",
      secondarySkillName: "Comet",
      secondaryCount: 1,
      weaponType: "Wand",
      offhandType: "Focus",
      gearMode: (if chaosInocId > 0: "ci_es" else: "pure_es"),
      immortalCandidate: true
    )
    addUniqueId(p.forcedNodeIds, stormweaverArcId)
    if chaosInocId > 0: addUniqueId(p.forcedNodeIds, chaosInocId)
    result.add(p)

  if deadeyeProjId > 0:
    var p = SynergyPackage(
      id: "syn_combo_deadeye_la_rod",
      title: "Deadeye Combo (Lightning Arrow + Lightning Rod)",
      reasonPt: "Combo multi-skill (includeInFullDPS): Lightning Arrow ativa continuamente Lightning Rod com projéteis extras do Deadeye.",
      archetypeKey: "combo_deadeye_la_rod",
      primaryKind: "bow",
      prefAttr: "dex",
      prefAscs: @["Deadeye"],
      mainSkillName: "Lightning Arrow",
      mainActiveSkillIdx: 1,
      secondarySkillName: "Lightning Rod",
      secondaryCount: 1,
      weaponType: "Bow",
      offhandType: "Quiver"
    )
    addUniqueId(p.forcedNodeIds, deadeyeProjId)
    if noAttrHelm.len > 0: addUniqueStr(p.uniqueNames, noAttrHelm)
    result.add(p)

  block:
    var p = SynergyPackage(
      id: "syn_combo_invoker_icestrike_bell",
      title: "Invoker Combo (Ice Strike + Tempest Bell)",
      reasonPt: "Combo multi-skill (includeInFullDPS): Ice Strike constrói combo para detonar Tempest Bell em melee crítico.",
      archetypeKey: "combo_invoker_icestrike_bell",
      primaryKind: "monk",
      prefAttr: "dex",
      prefAscs: @["Invoker"],
      mainSkillName: "Ice Strike",
      mainActiveSkillIdx: 1,
      secondarySkillName: "Tempest Bell",
      secondaryCount: 1,
      weaponType: "Quarterstaff",
      offhandType: ""
    )
    result.add(p)

  if turtleCharmId > 0 and renlyTrainingId > 0 and giantsBloodId > 0 and blockDmgShield.len > 0:
    var p = SynergyPackage(
      id: "imm_warbringer_armour_fortress_sunder",
      title: "Warbringer Armour-Block Fortress (75% Block + Alto MHP) + Sunder",
      reasonPt: "Turtle Charm (75% Max Block) + Renly's Training + Chernobog's Pillar + Peitoral Raro Armour/Life/PDR (sem Gloomform de baixa vida) para evitar one-shots nos 25% não bloqueados.",
      archetypeKey: "imm_wb_armour_fortress_sunder",
      primaryKind: "melee_shield",
      prefAttr: "str",
      prefAscs: @["Warbringer"],
      mainSkillName: "Sunder",
      mainActiveSkillIdx: 1,
      weaponType: "Two Hand Mace",
      offhandType: "Shield",
      gearMode: "armour_block_fortress",
      immortalCandidate: true
    )
    addUniqueId(p.forcedNodeIds, turtleCharmId)
    addUniqueId(p.forcedNodeIds, renlyTrainingId)
    addUniqueId(p.forcedNodeIds, implodingImpactsId)
    addUniqueId(p.forcedNodeIds, giantsBloodId)
    addUniqueId(p.forcedNodeIds, laySiegeId)
    if noAttrHelm.len > 0: addUniqueStr(p.uniqueNames, noAttrHelm)
    addUniqueStr(p.uniqueNames, blockDmgShield)
    if sprintBlockBoots.len > 0: addUniqueStr(p.uniqueNames, sprintBlockBoots)
    result.add(p)

  if smithMasterworkId > 0 and forgedInFlameId > 0 and giantsBloodId > 0 and blockDmgShield.len > 0:
    var p = SynergyPackage(
      id: "imm_smith_armour_fortress_hammer",
      title: "Smith of Kitava Armour-MaxRes Fortress + Hammer of the Gods",
      reasonPt: "Smith's Masterwork + Internal Layer (Crit Immune) + Heatproofing (Ailment Immune) + Molten Symbol (25% Phys->Fire) + Forged in Flame + capacete/amuleto/botas raros de alto Life/Armour + Chernobog + Hammer of the Gods.",
      archetypeKey: "imm_smith_armour_fortress_hammer",
      primaryKind: "melee_shield",
      prefAttr: "str",
      prefAscs: @["Smith of Kitava"],
      mainSkillName: "Hammer of the Gods",
      mainActiveSkillIdx: 1,
      weaponType: "Two Hand Mace",
      offhandType: "Shield",
      gearMode: "smith_normal_body",
      immortalCandidate: true
    )
    addUniqueId(p.forcedNodeIds, smithMasterworkId)
    addUniqueId(p.forcedNodeIds, forgedInFlameId)
    addUniqueId(p.forcedNodeIds, coalStokerId)
    addUniqueId(p.forcedNodeIds, internalLayerId)
    addUniqueId(p.forcedNodeIds, moltenSymbolId)
    addUniqueId(p.forcedNodeIds, heatproofingId)
    addUniqueId(p.forcedNodeIds, dedicationKitavaId)
    addUniqueId(p.forcedNodeIds, flowingMetalId)
    addUniqueId(p.forcedNodeIds, unnaturalResId)
    addUniqueId(p.forcedNodeIds, giantsBloodId)
    addUniqueId(p.forcedNodeIds, laySiegeId)
    addUniqueStr(p.uniqueNames, blockDmgShield)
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
