## Descoberta automatica de itens unicos, joias unicas, multiplicadores de dano e evolucao conjunta do zero.
## Zero XMLs humanos, zero precos de mercado, zero pesos neurais externos.
## Usa exclusivamente o catalogo vivo do PoB2 instalado + validacao real no PoB2 (Pinnacle, -60 res).

import std/sequtils

type
  UniEval = object
    kind: string        # "seed" | "base" | "solo_unique" | "solo_jewel" | "wand_focus_pair" | "combo" | "combo_jewel" | "aux_skill" | "refine_sup" | "joint_pop"
    slot: string
    name: string
    base: string
    dps: float
    ehp: float
    life: float
    es: float
    gainPct: float
    kept: bool
    errors: seq[string]

proc zuKeyScore(text, skill, focus: string): int =
  let s = text.toLowerAscii()
  if "minion" in s or "totem" in s or "trap" in s or "reduced maximum" in s: return -100
  if "deal no " in s or "cannot deal" in s or "less damage" in s: return -80
  if "leech" in s or "lost" in s: return -10
  if "maximum life" in s: result += (if focus == "tank": 55 else: 18)
  if "energy shield" in s and focus == "tank": result += 25
  if "resistance" in s: result += (if focus == "tank": 18 else: 9)
  if "to all attributes" in s: result += 24
  if "critical" in s: result += 14
  if " more " in s and "damage" in s and "mana" notin s: result += 25
  if "as extra " in s and "damage" in s: result += 22
  if "penetrates" in s: result += 20
  let spell = skill == "Arc"
  let bow = skill == "Ice Shot"
  if spell:
    if "attack" in s or "melee" in s: return -100
    if "spell damage" in s: result += 44
    if "cast speed" in s: result += 42
    if "lightning damage" in s: result += 25
    if "intelligence" in s: result += 14
    if "to level of all" in s and ("lightning spell" in s or "all spell" in s): result += 90
  else:
    if "spell" in s or "with crossbows" in s: return -100
    if "physical damage" in s: result += 45
    if "attack speed" in s: result += 40
    if "attack damage" in s: result += 23
    if "accuracy" in s: result += 10
    if bow and ("cold damage" in s or "projectile" in s or "with bows" in s): result += 23
    if not bow and ("sword" in s or "melee" in s): result += 24
    if "dexterity" in s or ("strength" in s and not bow): result += 14
    if "to level of all" in s and ((bow and "projectile" in s) or (not bow and "melee" in s)): result += 70
  if (spell or bow) and "elemental damage" in s: result += 18
  if "movement speed" in s: result += 7
  if " if " in s or " while " in s or " per " in s: result = result div 3

proc zuUniqueScore(u: UniqueInfo, skill, profile: string): int =
  let lo = u.raw.toLowerAscii()
  let nmLo = u.name.toLowerAscii()
  if u.name.len == 0 or u.base.len == 0 or u.raw.len < 20: return -999
  if u.reqLevel > 100 or "replica " in nmLo: return -999
  if profile in ["tank", "facil"] and "maximum life is 1" in lo: return -999
  if profile == "facil" and ("coward's legacy" in nmLo or "abyssus" in nmLo): return -999
  if "your hits cannot" in lo or "deal no damage" in lo or "deal no elemental" in lo or
     "deal no physical" in lo or "cannot inflict" in lo or "deal no non-chaos" in lo: return -999

  let isSpell = skill == "Arc"
  let isBow = skill == "Ice Shot"
  let isMelee = skill == "Eviscerate"

  if isSpell:
    if "with attacks" in lo or ("attack damage" in lo and "spell damage" notin lo): result -= 60
    if "deal no lightning" in lo: return -999
    if "to level of all lightning" in lo: result += 120
    if "to level of all spell" in lo: result += 110
    if "to level of all skill" in lo: result += 100
    if "spell damage" in lo: result += 40
    if "cast speed" in lo: result += 45
    if "lightning damage" in lo: result += 35
    if "non-chaos" in lo or "extra lightning" in lo or "extra cold" in lo or "extra fire" in lo: result += 55
    if "shock" in lo: result += 25
    if "chain" in lo: result += 30
    if "intelligence" in lo: result += 12
    if "mana" in lo and "arcane surge" in lo: result += 20
    if "gain " in lo and "as extra" in lo: result += 75
    if "with bows" in lo or "with crossbows" in lo or "with melee" in lo: result -= 80
  elif isBow:
    if "spell damage" in lo and "attack" notin lo and "elemental" notin lo: result -= 60
    if "deal no cold" in lo: return -999
    if "to level of all projectile" in lo or "to level of all bow" in lo: result += 110
    if "to level of all skill" in lo or "to level of all attack" in lo: result += 95
    if "physical damage" in lo: result += 40
    if "cold damage" in lo: result += 35
    if "elemental damage with attacks" in lo: result += 45
    if "attack speed" in lo: result += 45
    if "additional arrow" in lo or "additional projectile" in lo: result += 60
    if "fork" in lo or "pierce" in lo or "chain" in lo: result += 20
    if "gain " in lo and "as extra" in lo: result += 75
    if "dexterity" in lo: result += 12
    if "with melee" in lo or "with crossbows" in lo: result -= 80
  elif isMelee:
    if "spell damage" in lo and "attack" notin lo: result -= 60
    if "to level of all melee" in lo or "to level of all attack" in lo or "to level of all skill" in lo: result += 110
    if "physical damage" in lo: result += 50
    if "melee" in lo: result += 30
    if "attack speed" in lo: result += 45
    if "impale" in lo or "bleed" in lo or "bleeding" in lo or "rage" in lo: result += 35
    if "gain " in lo and "as extra" in lo: result += 75
    if "strength" in lo: result += 14
    if "with bows" in lo or "with crossbows" in lo or "with wands" in lo: result -= 80

  if " more " in lo and "damage" in lo: result += 85
  if "double damage" in lo or "triple damage" in lo: result += 75
  if "enemies take" in lo and "increased damage" in lo: result += 70
  if "lucky" in lo and ("damage" in lo or "hit" in lo or "critical" in lo): result += 65
  if "critical damage bonus" in lo or "critical strike multiplier" in lo: result += 50
  if "critical hit chance" in lo or "critical strike chance" in lo: result += 40
  if "penetrat" in lo: result += 55
  if "exposure" in lo or "curse" in lo: result += 25
  if "ignore" in lo and "resistance" in lo: result += 60
  if "increased elemental damage" in lo and (isSpell or isBow): result += 25
  if "to all attributes" in lo: result += 28
  if "to maximum life" in lo: result += (if profile == "tank": 55 else: 14)
  if "to energy shield" in lo and profile == "tank": result += 30
  if "to spirit" in lo or "increased spirit" in lo: result += 25
  if "all elemental resistances" in lo: result += (if profile == "tank": 26 else: 12)
  if "reduced damage" in lo or "less damage" in lo: result -= 60
  if "cannot use" in lo: result -= 40
  if "socketed" in lo and u.slot == "Jewel": result += 25
  if "to level of" in lo and u.slot == "Jewel": result += 90
  if "prism of belief" in nmLo:
    if skill.toLowerAscii() in lo: result += 120
    else: result -= 150
  if "heart of the well" in nmLo: result += 80
  if "megalomaniac" in nmLo: result += 50

proc zuUniqueCompatibleSlot(u: UniqueInfo, skill: string, arcWandFocus: bool): bool =
  case u.slot
  of "Weapon 1":
    case skill
    of "Arc": (if arcWandFocus: u.itemType == "Wand" else: u.itemType == "Staff")
    of "Ice Shot": u.itemType == "Bow"
    of "Eviscerate": u.itemType == "Two Hand Sword"
    else: false
  of "Weapon 2":
    case skill
    of "Arc": arcWandFocus and u.itemType == "Focus"
    of "Ice Shot": u.itemType == "Quiver"
    else: false
  of "Helmet", "Body Armour", "Gloves", "Boots", "Amulet", "Ring 1", "Belt", "Jewel":
    true
  else:
    false

proc zuCraftRare(db: JsonNode, base, slot, skill, profile: string, seed: int): ItemSpec =
  let entry = db[base]
  var pool: seq[(int, string)]
  var rng = initRand(int64(seed + base.len))
  for group, m in entry["mods"]:
    let score = zuKeyScore(m["lines"].getElems.mapIt(it.getStr).join(" "), skill, profile)
    if score > 0: pool.add (score + rng.rand(8), group)
  pool.sort(SortOrder.Descending)
  let cap = if entry["kind"].getStr == "Jewel": 2 else: 3
  var counts: CountTable[string]
  var lines: seq[string]
  let implicit = entry["implicit"].getStr.strip()
  if implicit.len > 0: lines = implicit.splitLines()
  let n = lines.len
  for pair in pool:
    let m = entry["mods"][pair[1]]
    let kind = m["kind"].getStr
    if counts[kind] >= cap: continue
    counts.inc kind
    for line in m["lines"]: lines.add line.getStr
  result = makeRareItem(slot, "ZeroU " & slot, base, lines, 0)
  result.rawText = result.rawText.replace("Implicits: 0", "Implicits: " & $n)
  if entry["kind"].getStr in ["Jewel", "Ring", "Amulet", "Quiver", "Belt", "Focus", "Wand"]:
    result.rawText = result.rawText.replace("Quality: 20\n", "")

proc zuBaseFor(cat: Catalog, items: JsonNode, kind, attr: string): string =
  var best = -1.0
  for b in cat.bases:
    if b.itemType != kind or b.name notin items or b.reqLevel > 82: continue
    if (attr == "int" and (b.reqDex + b.reqStr) > 0) or
       (attr == "dex" and (b.reqInt + b.reqStr) > 0) or
       (attr == "str" and (b.reqDex + b.reqInt) > 0): continue
    if "Replica" in b.name or "Breach" in b.name: continue
    let score = b.reqLevel.float + b.armour + b.evasion + b.es
    if score > best or (score == best and b.name < result):
      best = score
      result = b.name
  if result == "": quit("Base ausente " & kind, 1)

proc zuProfile(skill: string, variant: int): ArchetypeDef =
  case skill
  of "Arc":
    result = ArchetypeDef(primaryKind: "spell", prefAttr: "int", weaponType: "Staff", prefAscs: @["Stormweaver", "Blood Mage", "Chronomancer"])
  of "Ice Shot":
    result = ArchetypeDef(primaryKind: "bow", prefAttr: "dex", weaponType: "Bow", prefAscs: @["Deadeye", "Pathfinder", "Invoker"])
  of "Eviscerate":
    result = ArchetypeDef(primaryKind: "melee", prefAttr: "str", weaponType: "Two Hand Sword", prefAscs: @["Warbringer", "Master at Arms", "Titan"])
  else: quit("Habilidade sem perfil", 1)
  result.prefSkills = @[skill]
  result.prefAscs = @[result.prefAscs[variant mod 3]]

proc zuFindReachableSockets(cat: Catalog, startNodeId, maxCount: int): seq[int] =
  var q = initDeque[int]()
  var seen: HashSet[int]
  q.addLast startNodeId
  while q.len > 0 and result.len < maxCount:
    let id = q.popFirst()
    if seen.containsOrIncl(id): continue
    if id in cat.nodesById and cat.nodesById[id].isJewelSocket:
      result.add id
      continue
    if id in cat.nodesById:
      for nb in cat.nodesById[id].linked:
        if nb in cat.nodesById and cat.nodesById[nb].ascendancyName == "" and
            cat.nodesById[nb].nodeType notin ["ClassStart", "OnlyImage", "Mastery"]:
          q.addLast nb

proc zuBuildXml(c: var BuildCandidate, cat: Catalog, skill: string) =
  let attrs = c.nodes.filterIt(cat.nodesById[it].isAttribute).mapIt($it)
  var strN, dexN, intN: seq[string]
  for i, id in attrs:
    if skill == "Arc":
      if i mod 5 == 0: strN.add id
      else: intN.add id
    elif skill == "Ice Shot":
      if i mod 5 == 0: intN.add id
      elif i mod 6 == 0: strN.add id
      else: dexN.add id
    else:
      if i mod 5 == 0: dexN.add id
      else: strN.add id
  let over = "<Overrides><AttributeOverride strNodes=\"" & strN.join(",") & "\" dexNodes=\"" & dexN.join(",") & "\" intNodes=\"" & intN.join(",") & "\"/></Overrides>"
  let config = """<ConfigSet id="1"><Input name="enemyIsBoss" string="Pinnacle"/><Input name="resistancePenalty" number="-60"/></ConfigSet>"""
  c.xml = buildPobXml(c, cat.treeVersion).replace("</Spec>", over & "</Spec>").replace("""<ConfigSet id="1" title="Default"/>""", config)

proc zuMakeBuild(cat: Catalog, items: JsonNode, skill: string, variant, seed: int,
                 profile: string, supports: seq[string], maxSockets: int, arcWandFocus = false): BuildCandidate =
  let arch = zuProfile(skill, variant)
  let (ok, cls, asc) = findClassAndAsc(cat, arch)
  let main = pickMainSkill(cat, arch).skill
  if not ok or asc.name != arch.prefAscs[0] or main.name != skill: quit("Perfil indisponivel", 1)
  result = BuildCandidate(className: cls.name, classId: cls.id, ascName: asc.name, ascId: asc.id, level: 100, mainSkill: main)
  var goals: seq[(int, int)]
  for id, node in cat.nodesById:
    if node.isNotable and not node.isKeystone and node.ascendancyName == "":
      let v = zuKeyScore(node.sd.join(" "), skill, profile)
      if v > 0: goals.add (v, id)
  goals.sort(SortOrder.Descending)

  var targets = zuFindReachableSockets(cat, cls.startNodeId, maxSockets)
  for i in 0 .. 2: targets.add goals[(seed + i * 3) mod min(18, goals.len)][1]
  result.nodes = buildConnectedTree(cat, cls, asc, 122, arch, "damage", seed.int64, targets)
  if not verifyTreeConnected(cat, cls, asc, result.nodes) or result.nodes.len > 130:
    targets = zuFindReachableSockets(cat, cls.startNodeId, 1)
    for i in 0 .. 2: targets.add goals[(seed + i * 3) mod min(18, goals.len)][1]
    result.nodes = buildConnectedTree(cat, cls, asc, 122, arch, "damage", seed.int64, targets)
  if not verifyTreeConnected(cat, cls, asc, result.nodes) or result.nodes.len > 130:
    quit("Arvore invalida", 1)

  var slots = @["Weapon 1", "Helmet", "Body Armour", "Gloves", "Boots", "Ring 1", "Ring 2", "Amulet", "Belt"]
  if skill == "Ice Shot" or (skill == "Arc" and arcWandFocus): slots.add "Weapon 2"
  for i, slot in slots:
    let base = case slot
      of "Weapon 1":
        case skill
        of "Arc": (if arcWandFocus: zuBaseFor(cat, items, "Wand", "int") else: "Voltaic Staff")
        of "Ice Shot": "Warmonger Bow"
        else: "Greatsword"
      of "Weapon 2":
        if skill == "Arc": zuBaseFor(cat, items, "Focus", "int")
        else: "Serrated Quiver"
      of "Ring 1", "Ring 2": "Amethyst Ring"
      of "Amulet": "Amber Amulet"
      of "Belt": "Heavy Belt"
      else: zuBaseFor(cat, items, slot, arch.prefAttr)
    result.items.add zuCraftRare(items, base, slot, skill, profile, seed + i)

  for id in result.nodes:
    if cat.nodesById[id].isJewelSocket:
      let base = case skill
        of "Arc": "Sapphire"
        of "Ice Shot": "Emerald"
        else: "Ruby"
      let gem = zuCraftRare(items, base, "Jewel " & $id, skill, profile, seed + id)
      result.jewels.add SocketedJewel(nodeId: id, slotName: gem.slot, name: gem.name, base: base, rawText: gem.rawText)

  var families: HashSet[string]
  for name in supports:
    for g in cat.supportGems:
      if g.name == name and g.reqLevel <= 100 and not families.containsOrIncl(supportFamilyBase(g)):
        result.supports.add g
        break
  zuBuildXml(result, cat, skill)

proc zuProbe(c: BuildCandidate): JsonNode =
  let rpc = gPobLuaHost.dispatchCustomLuaRpc("sf_dispatch", "sf_eval_build", $(%*{"xml": c.xml, "name": "ZeroUnicos"}))
  if not rpc.ok: quit(rpc.error, 1)
  let j = parseJson(rpc.rawJson)
  var errors: seq[string]
  if not j{"ok"}.getBool or j{"mainSkillName"}.getStr != c.mainSkill.name or j{"combinedDps"}.getFloat <= 0 or j{"totalEhp"}.getFloat <= 0:
    errors.add "PoB/skill"
  for attr in ["Str", "Dex", "Int"]:
    if j{"req" & attr}.getFloat > j{attr.toLowerAscii}.getFloat:
      errors.add attr
  if j{"spiritUnreserved"}.getFloat < 0 or j{"wardCostUnmet"}.getBool:
    errors.add "Spirit/Ward"
  if j{"effectivePassivePoints"}.getInt notin 1 .. 122 or j{"ascPointsUsed"}.getInt notin 1 .. 8:
    errors.add "pontos"
  if j{"activeSupports"}.len < c.supports.len:
    errors.add "suportes"
  result = newJObject()
  for k in ["combinedDps", "fullDps", "totalEhp", "life", "es", "str", "dex", "int", "reqStr", "reqDex", "reqInt",
            "spiritUnreserved", "mainSkillName", "activeSupports", "ascPointsUsed", "effectivePassivePoints", "error"]:
    if k in j: result[k] = j[k]
  result["errors"] = %errors

proc zuIsLimited1(u: UniqueInfo): bool =
  "limited to: 1" in u.raw.toLowerAscii()

proc zuReplaceItem(c: var BuildCandidate, slot: string, u: UniqueInfo) =
  let it = ItemSpec(slot: slot, name: u.name, base: u.base, isUnique: true, rawText: u.raw, costEx: 0.0, costSource: "unique")
  for i in 0 ..< c.items.len:
    if c.items[i].slot == slot:
      c.items[i] = it
      return
  c.items.add it

proc zuRemoveSlot(c: var BuildCandidate, slot: string) =
  var keep: seq[ItemSpec] = @[]
  for it in c.items:
    if it.slot != slot: keep.add it
  c.items = keep

proc zuReplaceJewel(c: var BuildCandidate, jIdx: int, u: UniqueInfo) =
  if jIdx < 0 or jIdx >= c.jewels.len: return
  c.jewels[jIdx] = SocketedJewel(
    nodeId: c.jewels[jIdx].nodeId,
    slotName: c.jewels[jIdx].slotName,
    name: u.name,
    base: u.base,
    rawText: u.raw
  )

proc zuScoreVal(dps, ehp, baseEhp: float, profile: string): float =
  if profile == "tank":
    dps * sqrt(max(0.01, ehp / max(1.0, baseEhp)))
  else:
    dps

proc zuPass(errs: seq[string], ehp, minEhp: float): bool =
  errs.len == 0 and ehp >= minEhp

proc zuMain() =
  if paramCount() < 2 or paramCount() > 5:
    quit("Uso: montar_zero_unicos saida habilidade [dps|tank|facil] [variant] [supportsCsv]", 1)
  let dest = paramStr(1)
  let skill = paramStr(2)
  var profile = if paramCount() >= 3: paramStr(3).toLowerAscii() else: "dps"
  if profile == "dano": profile = "dps"
  let variant = if paramCount() >= 4: parseInt(paramStr(4)) else: 0
  let supCsv = if paramCount() >= 5: paramStr(5) else: ""
  if profile notin ["dps", "tank", "facil"]: quit("Perfil desconhecido (use dps|tank|facil)", 1)
  if dirExists(dest): quit("Use uma pasta nova: " & dest, 1)

  let ehpFloorAbs = case profile
    of "tank": 6500.0
    of "facil": 5500.0
    else: 4500.0
  let ehpFloorFrac = case profile
    of "tank": 1.00
    of "facil": 0.90
    else: 0.75
  let maxAux = case profile
    of "tank": 3
    of "facil": 2
    else: 4

  let info = findPob2Installation()
  let root = getCurrentDir()
  if not info.installed or not bootPobLuaHost(gPobLuaHost, info.pobDir, root): quit("PoB2 indisponivel", 1)
  defer: shutdownPobLuaHost(gPobLuaHost)
  for script in ["stockfish_pob_bridge.lua", "zero_catalog.lua"]:
    if not loadCustomLuaScript(gPobLuaHost, root / "lua" / script): quit(gPobLuaHost.lastError, 1)

  var cat = loadCatalog(gPobLuaHost)
  let tree = parseFile(info.pobDir / "TreeData" / cat.treeVersion / "tree.json")["nodes"]
  var excluded: HashSet[int]
  for k, n in tree:
    for field in ["unlockConstraint", "isQuestReward", "isOnlyWeaponSet", "isFreeAllocate", "isKeystone",
                  "isMultipleChoiceOption", "isMultipleChoiceVariant", "variantRequirement", "connectionArt", "isOnlyImage"]:
      if n.hasKey(field): excluded.incl parseInt(k)
  for id in excluded: cat.nodesById.del id
  for id, n in cat.nodesById.mpairs: n.linked = n.linked.filterIt(it in cat.nodesById)

  createDir(dest)
  var req = newJObject()
  for b in cat.bases:
    if b.itemType in ["Staff", "Wand", "Focus", "Bow", "Quiver", "Two Hand Sword", "Jewel",
                      "Helmet", "Gloves", "Boots", "Body Armour", "Ring", "Amulet", "Belt"] and b.reqLevel <= 82:
      req[b.name] = %true
  let rpc = gPobLuaHost.dispatchCustomLuaRpc("sf_zero", "items", $req)
  if not rpc.ok: quit(rpc.error, 1)
  let items = parseJson(rpc.rawJson)["items"]

  let arch = zuProfile(skill, variant)
  let main = pickMainSkill(cat, arch).skill
  if main.name != skill: quit("Skill indisponivel", 1)

  let preferred = case skill
    of "Arc": @["considered casting", "rapid casting", "lightning mastery", "elemental focus", "chain",
                "spell echo", "controlled destruction", "lightning penetration", "acceleration", "electromagnetism", "zenith", "shock"]
    of "Ice Shot": @["elemental focus", "cold attunement", "rapid attacks", "elemental armament", "heavy projectiles",
                     "cold mastery", "cold penetration", "heft", "ice bite", "embitter", "fork", "pierce"]
    else: @["brutality", "heavy swing", "close combat", "heft", "atalui's bloodletting",
            "physical mastery", "impale", "bloodletting", "rage", "bleed", "defy", "momentum", "execute"]

  var supPool: seq[string]
  var families: HashSet[string]
  for key in preferred:
    var best = SupportInfo()
    for g in cat.supportGems:
      if key in g.name.toLowerAscii() and supportFamilyBase(g) notin families and g.reqLevel <= 100 and
         isSupportTacticallyCompatible(g, main, arch.primaryKind) and
         (best.name == "" or supportRomanTier(g) > supportRomanTier(best)):
        best = g
    if best.name != "":
      families.incl supportFamilyBase(best)
      supPool.add best.name
  for g in candidateSupports(cat, main, arch.primaryKind, 48, 100):
    if supPool.len >= 16: break
    if not families.containsOrIncl(supportFamilyBase(g)): supPool.add g.name

  var baseSupports: seq[string]
  if supCsv.len > 0:
    for part in supCsv.split(','):
      let nm = part.strip()
      if nm.len > 0: baseSupports.add nm
  else:
    baseSupports = supPool[0 ..< min(5, supPool.len)]

  echo &"=== MONTAR ZERO UNICOS v2 | {skill} ({arch.prefAscs[0]}) | perfil={profile} | uniques={cat.uniques.len} uJewels={cat.uniqueJewels.len} ==="

  var evals: seq[UniEval] = @[]
  var evalCount = 0

  # Fase 1: Multiplas sementes de arvore (partindo da campea zero03) + Wand+Focus no Arc
  let seedPlan: seq[tuple[seed, sockets: int]] = case skill
    of "Arc": @[(149, 1), (149, 2), (42, 1), (77, 1), (108, 2), (139, 1)]
    of "Ice Shot": @[(139, 1), (139, 2), (149, 1), (42, 1), (77, 1), (108, 1)]
    else: @[(147, 1), (147, 2), (149, 2), (42, 1), (77, 1), (108, 2)]

  var baseCand: BuildCandidate
  var baseDps, baseEhp, baseLife, baseEs = 0.0
  var baseErrs: seq[string] = @[]
  var bestSeed = seedPlan[0].seed
  var bestSockets = seedPlan[0].sockets
  var bestBaseScore = -1.0
  var arcWandFocus = false
  var bestAnyCand: BuildCandidate
  var bestAnyDps, bestAnyEhp, bestAnyLife, bestAnyEs = 0.0
  var bestAnyErrs: seq[string] = @[]
  var bestAnySeed = seedPlan[0].seed
  var bestAnySockets = seedPlan[0].sockets

  for sp in seedPlan:
    let c = zuMakeBuild(cat, items, skill, variant, sp.seed, profile, baseSupports, sp.sockets, arcWandFocus = false)
    let m = zuProbe(c)
    inc evalCount
    let d = m{"combinedDps"}.getFloat(0.0)
    let e = m{"totalEhp"}.getFloat(0.0)
    let l = m{"life"}.getFloat(0.0)
    let es = m{"es"}.getFloat(0.0)
    let errs = m["errors"].getElems.mapIt(it.getStr)
    evals.add UniEval(kind: "seed", slot: &"s{sp.seed}/j{sp.sockets}", name: "Staff/Base", base: "-",
                      dps: d, ehp: e, life: l, es: es, gainPct: 0.0, kept: false, errors: errs)
    if errs.len == 0:
      if d > bestAnyDps:
        bestAnyCand = c; bestAnyDps = d; bestAnyEhp = e; bestAnyLife = l; bestAnyEs = es
        bestAnyErrs = errs; bestAnySeed = sp.seed; bestAnySockets = sp.sockets
      if e >= ehpFloorAbs:
        let sc = zuScoreVal(d, e, max(1.0, e), profile)
        if sc > bestBaseScore:
          baseCand = c; baseDps = d; baseEhp = e; baseLife = l; baseEs = es
          baseErrs = errs; bestSeed = sp.seed; bestSockets = sp.sockets; bestBaseScore = sc
    echo &"  [SEED {sp.seed} j={sp.sockets}] DPS={d:.1f} EHP={e:.1f} Life={l:.0f} ES={es:.0f} errs={errs}"

  if bestBaseScore < 0.0:
    baseCand = bestAnyCand; baseDps = bestAnyDps; baseEhp = bestAnyEhp; baseLife = bestAnyLife; baseEs = bestAnyEs
    baseErrs = bestAnyErrs; bestSeed = bestAnySeed; bestSockets = bestAnySockets

  if skill == "Arc":
    let cWF = zuMakeBuild(cat, items, skill, variant, bestSeed, profile, baseSupports, bestSockets, arcWandFocus = true)
    let mWF = zuProbe(cWF)
    inc evalCount
    let d = mWF{"combinedDps"}.getFloat(0.0)
    let e = mWF{"totalEhp"}.getFloat(0.0)
    let l = mWF{"life"}.getFloat(0.0)
    let es = mWF{"es"}.getFloat(0.0)
    let errs = mWF["errors"].getElems.mapIt(it.getStr)
    let keepWF = (errs.len == 0 and e >= min(ehpFloorAbs, baseEhp) and d > baseDps)
    evals.add UniEval(kind: "wand_focus_pair", slot: "Weapon 1+2", name: "Wand raro + Focus raro", base: "-",
                      dps: d, ehp: e, life: l, es: es, gainPct: (if baseDps > 0: (d / baseDps - 1.0) * 100.0 else: 0.0),
                      kept: keepWF, errors: errs)
    echo &"  [ARC WAND+FOCUS RARO] DPS={d:.1f} EHP={e:.1f} Life={l:.0f} ES={es:.0f} kept={keepWF} errs={errs}"
    if keepWF:
      baseCand = cWF; baseDps = d; baseEhp = e; baseLife = l; baseEs = es; baseErrs = errs
      arcWandFocus = true

  let minEhp = min(baseEhp, max(ehpFloorAbs, baseEhp * ehpFloorFrac))
  let baseScore = if baseErrs.len == 0: zuScoreVal(baseDps, baseEhp, baseEhp, profile) else: -1.0
  let weaponModeStr = if skill == "Arc": (if arcWandFocus: "wand_focus" else: "staff") else: "default"
  echo &"[FASE 1 CAMPEA] seed={bestSeed} j={bestSockets} mode={weaponModeStr} | DPS={baseDps:.1f} EHP={baseEhp:.1f} Life={baseLife:.0f} ES={baseEs:.0f} | minEhp={minEhp:.1f} maxAux={maxAux}"

  # Fase 2: Selecao e teste individual de itens unicos e joias unicas
  var slotPools = initTable[string, seq[tuple[score: int, u: UniqueInfo]]]()
  var seenUni = initHashSet[string]()
  for u in cat.uniques:
    if not zuUniqueCompatibleSlot(u, skill, arcWandFocus): continue
    if u.name in seenUni: continue
    let sc = zuUniqueScore(u, skill, profile)
    if sc <= 10: continue
    seenUni.incl u.name
    slotPools.mgetOrPut(u.slot, @[]).add (sc, u)

  var topUniques: seq[UniqueInfo] = @[]
  var topJewels: seq[UniqueInfo] = @[]
  let slotOrder = @["Weapon 1", "Weapon 2", "Helmet", "Body Armour", "Gloves", "Boots", "Amulet", "Ring 1", "Belt", "Jewel"]
  for sl in slotOrder:
    if sl notin slotPools: continue
    slotPools[sl].sort(proc(a, b: tuple[score: int, u: UniqueInfo]): int = cmp(b.score, a.score))
    let cap = if sl == "Jewel": 12 elif sl == "Weapon 1": 10 else: 8
    let lim = min(cap, slotPools[sl].len)
    for i in 0 ..< lim:
      if sl == "Jewel": topJewels.add slotPools[sl][i].u
      else: topUniques.add slotPools[sl][i].u

  var posUniques: seq[tuple[gainPct: float, u: UniqueInfo]] = @[]
  var posJewels: seq[tuple[gainPct: float, u: UniqueInfo]] = @[]

  for u in topUniques:
    var c = baseCand
    zuReplaceItem(c, u.slot, u)
    zuBuildXml(c, cat, skill)
    let m = zuProbe(c)
    inc evalCount
    let d = m{"combinedDps"}.getFloat(0.0)
    let e = m{"totalEhp"}.getFloat(0.0)
    let l = m{"life"}.getFloat(0.0)
    let es = m{"es"}.getFloat(0.0)
    let errs = m["errors"].getElems.mapIt(it.getStr)
    let okEhp = zuPass(errs, e, minEhp)
    let sc = if okEhp: zuScoreVal(d, e, baseEhp, profile) else: -1.0
    let gainPct = if baseScore > 0 and sc > 0: (sc / baseScore - 1.0) * 100.0 else: 0.0
    evals.add UniEval(kind: "solo_unique", slot: u.slot, name: u.name, base: u.base,
                      dps: d, ehp: e, life: l, es: es, gainPct: gainPct, kept: false, errors: errs)
    if okEhp and gainPct > 0.1:
      posUniques.add (gainPct, u)
      echo &"  + [UNICO {u.slot}] {u.name}: DPS={d:.1f} ({gainPct:+.2f}%) EHP={e:.1f}"

  # Teste extra de pares Wand+Focus unicos no Arc mesmo se a base rara foi Staff
  var bestWfPairValid = false
  var bestWfWand: UniqueInfo
  var bestWfFocus: UniqueInfo
  var hasWfWand, hasWfFocus = false
  var bestWfScore = baseScore
  if skill == "Arc" and not arcWandFocus:
    var uWands, uFoci: seq[tuple[score: int, u: UniqueInfo]] = @[]
    for u in cat.uniques:
      let sc = zuUniqueScore(u, skill, profile)
      if sc <= 10: continue
      if u.slot == "Weapon 1" and u.itemType == "Wand": uWands.add (sc, u)
      elif u.slot == "Weapon 2" and u.itemType == "Focus": uFoci.add (sc, u)
    uWands.sort(proc(a, b: tuple[score: int, u: UniqueInfo]): int = cmp(b.score, a.score))
    uFoci.sort(proc(a, b: tuple[score: int, u: UniqueInfo]): int = cmp(b.score, a.score))
    let wfBase = zuMakeBuild(cat, items, skill, variant, bestSeed, profile, baseSupports, bestSockets, arcWandFocus = true)
    let wLim = min(4, uWands.len)
    let fLim = min(4, uFoci.len)
    for i in 0 ..< wLim:
      var c = wfBase
      zuReplaceItem(c, "Weapon 1", uWands[i].u)
      zuBuildXml(c, cat, skill)
      let m = zuProbe(c); inc evalCount
      let d = m{"combinedDps"}.getFloat(0.0); let e = m{"totalEhp"}.getFloat(0.0)
      let l = m{"life"}.getFloat(0.0); let es = m{"es"}.getFloat(0.0)
      let errs = m["errors"].getElems.mapIt(it.getStr)
      let okEhp = zuPass(errs, e, minEhp)
      let sc = if okEhp: zuScoreVal(d, e, baseEhp, profile) else: -1.0
      let gp = if baseScore > 0 and sc > 0: (sc / baseScore - 1.0) * 100.0 else: 0.0
      evals.add UniEval(kind: "wand_focus_pair", slot: "Weapon 1+2", name: uWands[i].u.name & " + Focus raro", base: uWands[i].u.base,
                        dps: d, ehp: e, life: l, es: es, gainPct: gp, kept: false, errors: errs)
      if okEhp and sc > bestWfScore:
        bestWfScore = sc; bestWfPairValid = true; bestWfWand = uWands[i].u; hasWfWand = true; hasWfFocus = false
        echo &"  + [WAND+FOCUS] {uWands[i].u.name} + Focus raro: DPS={d:.1f} ({gp:+.2f}%) EHP={e:.1f}"
    for j in 0 ..< fLim:
      var c = wfBase
      zuReplaceItem(c, "Weapon 2", uFoci[j].u)
      zuBuildXml(c, cat, skill)
      let m = zuProbe(c); inc evalCount
      let d = m{"combinedDps"}.getFloat(0.0); let e = m{"totalEhp"}.getFloat(0.0)
      let l = m{"life"}.getFloat(0.0); let es = m{"es"}.getFloat(0.0)
      let errs = m["errors"].getElems.mapIt(it.getStr)
      let okEhp = zuPass(errs, e, minEhp)
      let sc = if okEhp: zuScoreVal(d, e, baseEhp, profile) else: -1.0
      let gp = if baseScore > 0 and sc > 0: (sc / baseScore - 1.0) * 100.0 else: 0.0
      evals.add UniEval(kind: "wand_focus_pair", slot: "Weapon 1+2", name: "Wand raro + " & uFoci[j].u.name, base: uFoci[j].u.base,
                        dps: d, ehp: e, life: l, es: es, gainPct: gp, kept: false, errors: errs)
      if okEhp and sc > bestWfScore:
        bestWfScore = sc; bestWfPairValid = true; bestWfFocus = uFoci[j].u; hasWfWand = false; hasWfFocus = true
        echo &"  + [WAND+FOCUS] Wand raro + {uFoci[j].u.name}: DPS={d:.1f} ({gp:+.2f}%) EHP={e:.1f}"
    for i in 0 ..< min(2, wLim):
      for j in 0 ..< min(2, fLim):
        var c = wfBase
        zuReplaceItem(c, "Weapon 1", uWands[i].u)
        zuReplaceItem(c, "Weapon 2", uFoci[j].u)
        zuBuildXml(c, cat, skill)
        let m = zuProbe(c); inc evalCount
        let d = m{"combinedDps"}.getFloat(0.0); let e = m{"totalEhp"}.getFloat(0.0)
        let l = m{"life"}.getFloat(0.0); let es = m{"es"}.getFloat(0.0)
        let errs = m["errors"].getElems.mapIt(it.getStr)
        let okEhp = zuPass(errs, e, minEhp)
        let sc = if okEhp: zuScoreVal(d, e, baseEhp, profile) else: -1.0
        let gp = if baseScore > 0 and sc > 0: (sc / baseScore - 1.0) * 100.0 else: 0.0
        evals.add UniEval(kind: "wand_focus_pair", slot: "Weapon 1+2", name: uWands[i].u.name & " + " & uFoci[j].u.name, base: "Wand+Focus",
                          dps: d, ehp: e, life: l, es: es, gainPct: gp, kept: false, errors: errs)
        if okEhp and sc > bestWfScore:
          bestWfScore = sc; bestWfPairValid = true; bestWfWand = uWands[i].u; bestWfFocus = uFoci[j].u
          hasWfWand = true; hasWfFocus = true
          echo &"  + [WAND+FOCUS] {uWands[i].u.name} + {uFoci[j].u.name}: DPS={d:.1f} ({gp:+.2f}%) EHP={e:.1f}"

  if baseCand.jewels.len > 0:
    for u in topJewels:
      var c = baseCand
      zuReplaceJewel(c, 0, u)
      zuBuildXml(c, cat, skill)
      let m = zuProbe(c)
      inc evalCount
      let d = m{"combinedDps"}.getFloat(0.0)
      let e = m{"totalEhp"}.getFloat(0.0)
      let l = m{"life"}.getFloat(0.0)
      let es = m{"es"}.getFloat(0.0)
      let errs = m["errors"].getElems.mapIt(it.getStr)
      let okEhp = zuPass(errs, e, minEhp)
      let sc = if okEhp: zuScoreVal(d, e, baseEhp, profile) else: -1.0
      let gainPct = if baseScore > 0 and sc > 0: (sc / baseScore - 1.0) * 100.0 else: 0.0
      evals.add UniEval(kind: "solo_jewel", slot: "Jewel", name: u.name, base: u.base,
                        dps: d, ehp: e, life: l, es: es, gainPct: gainPct, kept: false, errors: errs)
      if okEhp and gainPct > 0.1:
        posJewels.add (gainPct, u)
        echo &"  + [JOIA UNICA] {u.name}: DPS={d:.1f} ({gainPct:+.2f}%) EHP={e:.1f}"

  # Fase 3A: Combinacao gulosa com piso defensivo minEhp
  var champ = baseCand
  var champDps = baseDps
  var champEhp = baseEhp
  var champLife = baseLife
  var champEs = baseEs
  var champScore = baseScore
  var champWandFocus = arcWandFocus
  var chosenUniPairs: seq[tuple[slot: string, u: UniqueInfo]] = @[]
  var chosenJewelUnis: seq[UniqueInfo] = @[]
  var chosenUniques: seq[string] = @[]
  var usedSlots = initHashSet[string]()
  var usedLimitedNames = initHashSet[string]()

  if bestWfPairValid:
    var wfCand = zuMakeBuild(cat, items, skill, variant, bestSeed, profile, baseSupports, bestSockets, arcWandFocus = true)
    if hasWfWand: zuReplaceItem(wfCand, "Weapon 1", bestWfWand)
    if hasWfFocus: zuReplaceItem(wfCand, "Weapon 2", bestWfFocus)
    zuBuildXml(wfCand, cat, skill)
    let m = zuProbe(wfCand); inc evalCount
    let d = m{"combinedDps"}.getFloat(0.0); let e = m{"totalEhp"}.getFloat(0.0)
    let l = m{"life"}.getFloat(0.0); let es = m{"es"}.getFloat(0.0)
    let errs = m["errors"].getElems.mapIt(it.getStr)
    if zuPass(errs, e, minEhp) and zuScoreVal(d, e, baseEhp, profile) > champScore + 1.0:
      champ = wfCand; champDps = d; champEhp = e; champLife = l; champEs = es
      champScore = zuScoreVal(d, e, baseEhp, profile); champWandFocus = true
      usedSlots.incl "Weapon 1"; usedSlots.incl "Weapon 2"
      if hasWfWand:
        chosenUniPairs.add ("Weapon 1", bestWfWand)
        chosenUniques.add "Weapon 1: " & bestWfWand.name
      if hasWfFocus:
        chosenUniPairs.add ("Weapon 2", bestWfFocus)
        chosenUniques.add "Weapon 2: " & bestWfFocus.name
      echo &"  [COMBO WAND+FOCUS KEEP] DPS={champDps:.1f} EHP={champEhp:.1f}"

  posUniques.sort(proc(a, b: tuple[gainPct: float, u: UniqueInfo]): int = cmp(b.gainPct, a.gainPct))
  posJewels.sort(proc(a, b: tuple[gainPct: float, u: UniqueInfo]): int = cmp(b.gainPct, a.gainPct))

  for pair in posUniques:
    let u = pair.u
    var targetSlot = u.slot
    if targetSlot in usedSlots:
      if targetSlot == "Ring 1" and "Ring 2" notin usedSlots and not zuIsLimited1(u):
        targetSlot = "Ring 2"
      else:
        continue
    if zuIsLimited1(u) and u.name in usedLimitedNames: continue
    var c = champ
    zuReplaceItem(c, targetSlot, u)
    zuBuildXml(c, cat, skill)
    let m = zuProbe(c); inc evalCount
    let d = m{"combinedDps"}.getFloat(0.0); let e = m{"totalEhp"}.getFloat(0.0)
    let l = m{"life"}.getFloat(0.0); let es = m{"es"}.getFloat(0.0)
    let errs = m["errors"].getElems.mapIt(it.getStr)
    let okEhp = zuPass(errs, e, minEhp)
    let sc = if okEhp: zuScoreVal(d, e, baseEhp, profile) else: -1.0
    let gainPct = if champScore > 0 and sc > 0: (sc / champScore - 1.0) * 100.0 else: 0.0
    let keep = (okEhp and sc > champScore + 1.0)
    evals.add UniEval(kind: "combo", slot: targetSlot, name: u.name, base: u.base,
                      dps: d, ehp: e, life: l, es: es, gainPct: gainPct, kept: keep, errors: errs)
    if keep:
      champ = c; champDps = d; champEhp = e; champLife = l; champEs = es; champScore = sc
      usedSlots.incl targetSlot
      if zuIsLimited1(u): usedLimitedNames.incl u.name
      chosenUniPairs.add (targetSlot, u)
      chosenUniques.add(&"{targetSlot}: {u.name}")
      echo &"  [COMBO KEEP] {targetSlot} <- {u.name} | DPS={champDps:.1f} ({gainPct:+.2f}%) EHP={champEhp:.1f}"

  for jIdx in 0 ..< champ.jewels.len:
    for pair in posJewels:
      let u = pair.u
      if zuIsLimited1(u) and u.name in usedLimitedNames: continue
      var c = champ
      zuReplaceJewel(c, jIdx, u)
      zuBuildXml(c, cat, skill)
      let m = zuProbe(c); inc evalCount
      let d = m{"combinedDps"}.getFloat(0.0); let e = m{"totalEhp"}.getFloat(0.0)
      let l = m{"life"}.getFloat(0.0); let es = m{"es"}.getFloat(0.0)
      let errs = m["errors"].getElems.mapIt(it.getStr)
      let okEhp = zuPass(errs, e, minEhp)
      let sc = if okEhp: zuScoreVal(d, e, baseEhp, profile) else: -1.0
      let gainPct = if champScore > 0 and sc > 0: (sc / champScore - 1.0) * 100.0 else: 0.0
      let keep = (okEhp and sc > champScore + 1.0)
      evals.add UniEval(kind: "combo_jewel", slot: &"Jewel#{jIdx}", name: u.name, base: u.base,
                        dps: d, ehp: e, life: l, es: es, gainPct: gainPct, kept: keep, errors: errs)
      if keep:
        champ = c; champDps = d; champEhp = e; champLife = l; champEs = es; champScore = sc
        if zuIsLimited1(u): usedLimitedNames.incl u.name
        chosenJewelUnis.add u
        chosenUniques.add(&"Jewel#{jIdx}: {u.name}")
        echo &"  [JEWEL KEEP] socket#{jIdx} <- {u.name} | DPS={champDps:.1f} ({gainPct:+.2f}%) EHP={champEhp:.1f}"
        break

  # Fase 3B: Multiplicadores auxiliares limitados pelo perfil (maxAux)
  let auxCandidates = case skill
    of "Arc": @["Mana Tempest", "Sigil of Power", "Frost Bomb", "Elemental Weakness", "Conductivity", "Orb of Storms", "Siphon Elements", "Tempest Bell"]
    of "Ice Shot": @["Freezing Mark", "Sniper's Mark", "Barrage", "Hypothermia", "Elemental Weakness", "Herald of Ice"]
    else: @["Infernal Cry", "Vulnerability", "Seismic Cry", "Herald of Ash", "Bloodhound's Mark", "War Banner"]

  var chosenAux: seq[string] = @[]
  var chosenAuxGroups: seq[UtilitySkillGroup] = @[]
  for auxName in auxCandidates:
    if chosenAux.len >= maxAux: break
    var found = false
    var skFound: SkillInfo
    for sk in cat.activeSkills:
      if sk.name.cmpIgnoreCase(auxName) == 0:
        skFound = sk; found = true; break
    if not found: continue
    let ug = UtilitySkillGroup(
      label: "AuxMult", name: skFound.name, gemId: skFound.gemId, skillId: skFound.skillId,
      level: min(20, skFound.maxLevel), isPersistentSpirit: false, useWeaponSet2: false, estSpirit: 0.0
    )
    var c = champ
    c.utilityGroups.add ug
    zuBuildXml(c, cat, skill)
    let m = zuProbe(c); inc evalCount
    let d = m{"combinedDps"}.getFloat(0.0); let e = m{"totalEhp"}.getFloat(0.0)
    let l = m{"life"}.getFloat(0.0); let es = m{"es"}.getFloat(0.0)
    let errs = m["errors"].getElems.mapIt(it.getStr)
    let okEhp = zuPass(errs, e, minEhp)
    let sc = if okEhp: zuScoreVal(d, e, baseEhp, profile) else: -1.0
    let gainPct = if champScore > 0 and sc > 0: (sc / champScore - 1.0) * 100.0 else: 0.0
    let keep = (okEhp and sc > champScore + 1.0)
    evals.add UniEval(kind: "aux_skill", slot: "Aux", name: skFound.name, base: "-",
                      dps: d, ehp: e, life: l, es: es, gainPct: gainPct, kept: keep, errors: errs)
    if keep:
      champ = c; champDps = d; champEhp = e; champLife = l; champEs = es; champScore = sc
      chosenAux.add skFound.name
      chosenAuxGroups.add ug
      echo &"  [AUX KEEP] +{skFound.name} | DPS={champDps:.1f} ({gainPct:+.2f}%) EHP={champEhp:.1f}"

  # Fase 3C: Refino de suportes respeitando piso defensivo
  var chosenSups = champ.supports.mapIt(it.name)
  var curFam = initHashSet[string]()
  for s in champ.supports: curFam.incl supportFamilyBase(s)
  for sIdx in 0 ..< champ.supports.len:
    let origSup = champ.supports[sIdx]
    let origFam = supportFamilyBase(origSup)
    var bestRep: SupportInfo
    var bestFound = false
    for candName in supPool:
      if candName in chosenSups: continue
      var rep: SupportInfo
      var okG = false
      for g in cat.supportGems:
        if g.name == candName and g.reqLevel <= 100:
          rep = g; okG = true; break
      if not okG: continue
      let rFam = supportFamilyBase(rep)
      if rFam != origFam and rFam in curFam: continue
      var c = champ
      c.supports[sIdx] = rep
      zuBuildXml(c, cat, skill)
      let m = zuProbe(c); inc evalCount
      let d = m{"combinedDps"}.getFloat(0.0); let e = m{"totalEhp"}.getFloat(0.0)
      let l = m{"life"}.getFloat(0.0); let es = m{"es"}.getFloat(0.0)
      let errs = m["errors"].getElems.mapIt(it.getStr)
      let okEhp = zuPass(errs, e, minEhp)
      let sc = if okEhp: zuScoreVal(d, e, baseEhp, profile) else: -1.0
      let gainPct = if champScore > 0 and sc > 0: (sc / champScore - 1.0) * 100.0 else: 0.0
      let keep = (okEhp and sc > champScore + 1.0)
      evals.add UniEval(kind: "refine_sup", slot: &"Sup#{sIdx}", name: rep.name, base: origSup.name,
                        dps: d, ehp: e, life: l, es: es, gainPct: gainPct, kept: keep, errors: errs)
      if keep:
        champ = c; champDps = d; champEhp = e; champLife = l; champEs = es; champScore = sc
        bestRep = rep; bestFound = true
    if bestFound:
      curFam.excl origFam
      curFam.incl supportFamilyBase(bestRep)
      chosenSups[sIdx] = bestRep.name
      echo &"  [SUP REFINE] {origSup.name} -> {bestRep.name} | DPS={champDps:.1f} EHP={champEhp:.1f}"

  # Fase 4: Evolucao conjunta (arvore + pacote de unicos + suporte) em populacao de 24
  var rng = initRand(2026122977)
  let jointSeeds = @[42, 77, 108, 139, 147, 149, 211, 277]
  var jointPromoted = 0
  let popSize = 24
  for p in 0 ..< popSize:
    let sNew = jointSeeds[rng.rand(jointSeeds.len - 1)]
    let jNew = if chosenJewelUnis.len > 0: 1 + rng.rand(1) else: 1 + rng.rand(2)
    var supsTry = chosenSups
    if rng.rand(1) == 0 and supPool.len > supsTry.len and supsTry.len > 0:
      let sIdx = rng.rand(supsTry.len - 1)
      let candName = supPool[rng.rand(supPool.len - 1)]
      if candName notin supsTry:
        supsTry[sIdx] = candName
    var c = zuMakeBuild(cat, items, skill, variant, sNew, profile, supsTry, jNew, arcWandFocus = champWandFocus)
    var packDesc = &"seed={sNew}/j={jNew} "
    # Aplica pacote de unicos vencedores (opcionalmente mutando 1 slot com outro positivo)
    var usedSL = initHashSet[string]()
    var usedLim = initHashSet[string]()
    var keptPack: seq[tuple[slot: string, u: UniqueInfo]] = @[]
    let dropOne = (chosenUniPairs.len >= 2 and rng.rand(3) == 0)
    let dropIdx = if dropOne: rng.rand(chosenUniPairs.len - 1) else: -1
    for ui, pair in chosenUniPairs:
      if ui == dropIdx: continue
      zuReplaceItem(c, pair.slot, pair.u)
      usedSL.incl pair.slot
      if zuIsLimited1(pair.u): usedLim.incl pair.u.name
      keptPack.add pair
    if posUniques.len > 0 and rng.rand(1) == 0:
      let pick = posUniques[rng.rand(posUniques.len - 1)].u
      if pick.slot notin usedSL and (not zuIsLimited1(pick) or pick.name notin usedLim):
        zuReplaceItem(c, pick.slot, pick)
        keptPack.add (pick.slot, pick)
        packDesc.add("+" & pick.name & " ")
    for ji in 0 ..< min(c.jewels.len, chosenJewelUnis.len):
      zuReplaceJewel(c, ji, chosenJewelUnis[ji])
    c.utilityGroups = chosenAuxGroups
    zuBuildXml(c, cat, skill)
    let m = zuProbe(c); inc evalCount
    let d = m{"combinedDps"}.getFloat(0.0); let e = m{"totalEhp"}.getFloat(0.0)
    let l = m{"life"}.getFloat(0.0); let es = m{"es"}.getFloat(0.0)
    let errs = m["errors"].getElems.mapIt(it.getStr)
    let okEhp = zuPass(errs, e, minEhp)
    let sc = if okEhp: zuScoreVal(d, e, baseEhp, profile) else: -1.0
    let gainPct = if champScore > 0 and sc > 0: (sc / champScore - 1.0) * 100.0 else: 0.0
    let keep = (okEhp and sc > champScore + 1.0)
    evals.add UniEval(kind: "joint_pop", slot: &"pop#{p}", name: packDesc.strip(), base: "-",
                      dps: d, ehp: e, life: l, es: es, gainPct: gainPct, kept: keep, errors: errs)
    if keep:
      champ = c; champDps = d; champEhp = e; champLife = l; champEs = es; champScore = sc
      bestSeed = sNew; bestSockets = jNew
      chosenUniPairs = keptPack
      chosenSups = c.supports.mapIt(it.name)
      chosenUniques = @[]
      for pair in chosenUniPairs: chosenUniques.add(&"{pair.slot}: {pair.u.name}")
      for ji in 0 ..< min(c.jewels.len, chosenJewelUnis.len):
        chosenUniques.add(&"Jewel#{ji}: {chosenJewelUnis[ji].name}")
      inc jointPromoted
      echo &"  [JOINT KEEP pop#{p}] {packDesc.strip()} | DPS={champDps:.1f} ({gainPct:+.2f}%) EHP={champEhp:.1f}"

  let finalM = zuProbe(champ)
  let totalGainPct = if baseDps > 0: (champDps / baseDps - 1.0) * 100.0 else: 0.0
  writeFile(dest / "campea.xml", champ.xml)

  var effJson = newJArray()
  for ev in evals:
    effJson.add(%*{
      "kind": ev.kind, "slot": ev.slot, "name": ev.name, "base": ev.base,
      "dps": ev.dps, "ehp": ev.ehp, "life": ev.life, "es": ev.es,
      "gainPct": ev.gainPct, "kept": ev.kept, "errors": ev.errors
    })
  writeFile(dest / "unicos_efeitos.json", pretty(effJson))

  let finalWeaponMode = if skill == "Arc": (if champWandFocus: "wand_focus" else: "staff") else: "default"
  let resumo = %*{
    "skill": skill, "class": champ.className, "asc": champ.ascName, "profile": profile,
    "minEhp": minEhp, "bestSeed": bestSeed, "bestSockets": bestSockets, "weaponMode": finalWeaponMode,
    "evals": evalCount, "jointEvals": popSize, "jointPromoted": jointPromoted,
    "jewelSockets": champ.jewels.len,
    "baseDps": baseDps, "baseEhp": baseEhp, "baseLife": baseLife, "baseEs": baseEs,
    "finalDps": champDps, "finalEhp": champEhp, "finalLife": champLife, "finalEs": champEs,
    "gainVsBasePct": totalGainPct,
    "chosenUniques": chosenUniques, "chosenAuxSkills": chosenAux, "chosenSupports": chosenSups,
    "finalPob": finalM
  }
  writeFile(dest / "resumo.json", pretty(resumo))
  writeFile(dest / "memoria.json", pretty(%*{"resumo": resumo, "evalsCount": evals.len}))

  echo &"=== FINAL {skill} ({champ.className}/{champ.ascName} | perfil={profile} | mode={finalWeaponMode}) ==="
  echo &"  Base -> Final : DPS {baseDps:.1f} -> {champDps:.1f} ({totalGainPct:+.2f}%) | EHP {baseEhp:.1f} -> {champEhp:.1f} (piso {minEhp:.1f}) | Life {baseLife:.0f} -> {champLife:.0f} | ES {baseEs:.0f} -> {champEs:.0f}"
  echo &"  Unicos        : {chosenUniques}"
  echo &"  Auxiliares    : {chosenAux}"
  echo &"  Suportes      : {chosenSups}"
  echo &"  Joint pop     : {jointPromoted}/{popSize} promovidas | Total PoB2={evalCount} | Erros={finalM[\"errors\"]}"

zuMain()
