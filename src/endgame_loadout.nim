## Real PoE 2 1.0 Endgame Loadout Builder (pure Nim, zero deps).
## Adds the missing full-power layers directly inside PoB2 XML so CalcOffence/CalcDefence
## evaluates the complete build instead of just 1 naked skill:
##   - Secondary combat skill groups (Heralds, Curses, Marks, Warcries, Spirit Auras)
##   - Real socketed Jewels (Ruby / Emerald / Sapphire) inside allocated Jewel Sockets
##   - Applied Anoint (Allocates <Notable>) on Amulet + applied {rune} lines
##   - Real Flasks & Charms (Ultimate Life/Mana + Thawing/Staunching/Amethyst)

import std/[strutils, math]

type
  LoadoutSkillRef* = object
    name*: string
    gemId*: string
    skillId*: string
    maxLevel*: int

  UtilitySkillGroup* = object
    label*: string
    name*: string
    gemId*: string
    skillId*: string
    level*: int
    isPersistentSpirit*: bool
    useWeaponSet2*: bool
    estSpirit*: float

  SocketedJewel* = object
    nodeId*: int
    slotName*: string
    name*: string
    base*: string
    rawText*: string
    costEx*: float

  LoadoutItem* = object
    slot*: string
    name*: string
    base*: string
    rawText*: string
    costEx*: float

proc findSkillRef(skills: seq[LoadoutSkillRef], targetName: string): tuple[ok: bool, s: LoadoutSkillRef] =
  let low = targetName.toLowerAscii().strip()
  for sk in skills:
    if sk.name.toLowerAscii().strip() == low:
      return (true, sk)
  (false, LoadoutSkillRef())

proc addUtilSkill(dst: var seq[UtilitySkillGroup], skills: seq[LoadoutSkillRef],
                  name, label: string, isPersistent: bool, estSpirit: float) =
  let (ok, sk) = findSkillRef(skills, name)
  if not ok: return
  for e in dst:
    if e.skillId == sk.skillId: return
  dst.add(UtilitySkillGroup(
    label: label,
    name: sk.name,
    gemId: sk.gemId,
    skillId: sk.skillId,
    level: min(20, max(1, sk.maxLevel)),
    isPersistentSpirit: isPersistent,
    useWeaponSet2: (not isPersistent),
    estSpirit: estSpirit
  ))

proc buildUtilitySkillGroups*(
  primaryKind, mainSkillName, prefAttr, tier: string,
  spiritBudget: float,
  hasRageSupport: bool,
  skills: seq[LoadoutSkillRef]
): seq[UtilitySkillGroup] =
  let msLow = mainSkillName.toLowerAscii()
  var availSpirit = max(0.0, spiritBudget)

  # 1. Curses / Marks / Warcries / Offerings (0 Spirit)
  case primaryKind
  of "minion":
    addUtilSkill(result, skills, "Pain Offering", "Offering", false, 0.0)
    addUtilSkill(result, skills, "Elemental Weakness", "Curse", false, 0.0)
  of "spell":
    if "essence drain" in msLow or "contagion" in msLow or "chaos" in msLow:
      addUtilSkill(result, skills, "Despair", "Curse", false, 0.0)
    else:
      addUtilSkill(result, skills, "Elemental Weakness", "Curse", false, 0.0)
      addUtilSkill(result, skills, "Frost Bomb", "Exposure", false, 0.0)
  of "totem":
    addUtilSkill(result, skills, "Vulnerability", "Curse", false, 0.0)
    addUtilSkill(result, skills, "Infernal Cry", "Warcry", false, 0.0)
  of "bow", "crossbow", "spear":
    addUtilSkill(result, skills, "Elemental Weakness", "Curse", false, 0.0)
    addUtilSkill(result, skills, "Sniper's Mark", "Mark", false, 0.0)
  of "monk":
    addUtilSkill(result, skills, "Elemental Weakness", "Curse", false, 0.0)
    addUtilSkill(result, skills, "Freezing Mark", "Mark", false, 0.0)
  else: # melee / melee_shield / shadow illusion
    if "shadow illusion" in msLow:
      addUtilSkill(result, skills, "Elemental Weakness", "Curse", false, 0.0)
      addUtilSkill(result, skills, "Freezing Mark", "Mark", false, 0.0)
      addUtilSkill(result, skills, "Infernal Cry", "Warcry", false, 0.0)
    else:
      addUtilSkill(result, skills, "Elemental Weakness", "Curse", false, 0.0)
      addUtilSkill(result, skills, "Infernal Cry", "Warcry", false, 0.0)

  if tier == "budget":
    availSpirit = min(availSpirit, 60.0)

  # 2. Persistent Spirit Auras / Heralds (limitadas ao spiritBudget para nunca negativar!)
  var auraQueue: seq[tuple[nm, lbl: string, sp: float]] = @[]
  case primaryKind
  of "minion":
    auraQueue.add(("Grim Feast", "Spirit Aura", 30.0))
    auraQueue.add(("Overwhelming Presence", "Spirit Aura", 30.0))
    if "unearth" in msLow or "detonate dead" in msLow:
      auraQueue.add(("Sacrifice", "Spirit Aura", 60.0))
  of "spell":
    if "essence drain" in msLow or "contagion" in msLow:
      auraQueue.add(("Withering Presence", "Spirit Aura", 30.0))
      auraQueue.add(("Grim Feast", "Spirit Aura", 30.0))
      auraQueue.add(("Ghost Dance", "Spirit Aura", 30.0))
      auraQueue.add(("Overwhelming Presence", "Spirit Aura", 30.0))
    else:
      auraQueue.add(("Grim Feast", "Spirit Aura", 30.0))
      auraQueue.add(("Overwhelming Presence", "Spirit Aura", 30.0))
      auraQueue.add(("Archmage", "Spirit Aura", 100.0))
  of "totem":
    auraQueue.add(("Overwhelming Presence", "Spirit Aura", 30.0))
    auraQueue.add(("Scavenged Plating", "Spirit Aura", 30.0))
  of "bow", "crossbow", "spear":
    auraQueue.add(("Herald of Thunder", "Herald", 30.0))
    auraQueue.add(("Herald of Ice", "Herald", 30.0))
    auraQueue.add(("Wind Dancer", "Spirit Aura", 30.0))
    auraQueue.add(("Overwhelming Presence", "Spirit Aura", 30.0))
  of "monk":
    auraQueue.add(("Herald of Ice", "Herald", 30.0))
    auraQueue.add(("Wind Dancer", "Spirit Aura", 30.0))
    auraQueue.add(("Overwhelming Presence", "Spirit Aura", 30.0))
  else: # melee / melee_shield / shadow illusion
    auraQueue.add(("Herald of Ice", "Herald", 30.0))
    auraQueue.add(("Herald of Ash", "Herald", 30.0))
    auraQueue.add(("Scavenged Plating", "Spirit Aura", 30.0))
    auraQueue.add(("Overwhelming Presence", "Spirit Aura", 30.0))
    if hasRageSupport:
      auraQueue.add(("Berserk", "Spirit Aura", 30.0))
    auraQueue.add(("Attrition", "Spirit Aura", 30.0))

  if prefAttr == "dex":
    auraQueue.add(("Wind Dancer", "Spirit Aura", 30.0))

  for aq in auraQueue:
    if availSpirit >= aq.sp:
      let prevLen = result.len
      addUtilSkill(result, skills, aq.nm, aq.lbl, true, aq.sp)
      if result.len > prevLen:
        availSpirit -= aq.sp

proc buildEndgameJewels*(
  socketNodeIds: seq[int],
  primaryKind, prefAttr, tier: string,
  maxJewels = 4
): seq[SocketedJewel] =
  if tier == "budget" or socketNodeIds.len == 0:
    return
  let baseName = case prefAttr
    of "str": "Ruby"
    of "dex": "Emerald"
    else: "Sapphire"
  let (mods, cost) = case primaryKind
    of "minion":
      (@[
        "14% increased Minion Damage",
        "8% increased Minion Attack and Cast Speed",
        "12% increased maximum Energy Shield",
        "+12% to Minion Elemental Resistances"
      ], 6.0)
    of "spell":
      (@[
        "14% increased Spell Damage",
        "14% increased Elemental Damage",
        "12% increased maximum Energy Shield",
        "8% increased Cast Speed"
      ], 6.5)
    of "bow", "crossbow", "spear":
      (@[
        "12% increased Attack Damage",
        "14% increased Projectile Damage",
        "15% increased Critical Hit Chance",
        "12% increased Evasion Rating"
      ], 6.0)
    of "monk":
      (@[
        "12% increased Attack Damage",
        "14% increased Cold Damage",
        "15% increased Critical Hit Chance",
        "12% increased Evasion Rating"
      ], 6.0)
    of "melee_shield":
      (@[
        "12% increased Physical Damage",
        "14% increased Attack Damage",
        "15% increased Critical Damage Bonus",
        "10% increased Block Chance"
      ], 7.0)
    else: # melee / totem
      (@[
        "12% increased Physical Damage",
        "14% increased Melee Damage",
        "15% increased Critical Damage Bonus",
        "12% increased Armour"
      ], 6.5)

  let count = min(maxJewels, socketNodeIds.len)
  for i in 0 ..< count:
    let nid = socketNodeIds[i]
    let jName = "Stockfish Jewel " & $(i + 1)
    var lines = @["Rarity: RARE", jName, baseName, "Item Level: 82", "Implicits: 0"]
    for m in mods: lines.add(m)
    result.add(SocketedJewel(
      nodeId: nid,
      slotName: "Jewel " & $nid,
      name: jName,
      base: baseName,
      rawText: lines.join("\n"),
      costEx: if tier == "mid": 2.5 else: cost
    ))

proc setAnointOnAmuletRaw*(rawText, notableName: string): string =
  if notableName.len == 0: return rawText
  let lines = rawText.splitLines()
  var hasAlloc = false
  for ln in lines:
    if ln.strip().toLowerAscii().startsWith("allocates "):
      hasAlloc = true
      break
  if hasAlloc:
    var outLines: seq[string] = @[]
    var replaced = false
    for ln in lines:
      if (not replaced) and ln.strip().toLowerAscii().startsWith("allocates "):
        outLines.add("Allocates " & notableName)
        replaced = true
      elif ln.strip().toLowerAscii().startsWith("allocates "):
        continue
      else:
        outLines.add(ln)
    return outLines.join("\n")

  var outLines: seq[string] = @[]
  var inserted = false
  for ln in lines:
    let st = ln.strip()
    let low = st.toLowerAscii()
    if (not inserted) and low.startsWith("implicits:"):
      var curImp = 0
      let colon = st.find(':')
      if colon >= 0 and colon + 1 < st.len:
        try: curImp = parseInt(st[colon + 1 .. ^1].strip())
        except ValueError: curImp = 0
      outLines.add("Implicits: " & $(curImp + 1))
      outLines.add("Allocates " & notableName)
      inserted = true
    else:
      outLines.add(ln)
  if not inserted:
    outLines.add("Implicits: 1")
    outLines.add("Allocates " & notableName)
  outLines.join("\n")

proc applyAnointToAmuletRaw*(rawText, notableName: string): string =
  setAnointOnAmuletRaw(rawText, notableName)

proc pickRunesForSlot*(slot, primaryKind, tier: string): tuple[mods: seq[string], names: seq[string], fallbackCostEx: float] =
  case slot
  of "Weapon 1":
    if primaryKind in ["spell", "minion"]:
      if tier == "endgame":
        (@["Gain 5% of Damage as Extra Lightning Damage", "Gain 5% of Damage as Extra Cold Damage"],
         @["Storm Rune", "Glacial Rune"], 2.0)
      else:
        (@["Gain 5% of Damage as Extra Cold Damage", "+15 to maximum Mana"],
         @["Glacial Rune", "Mind Rune"], 0.5)
    else:
      if tier == "endgame":
        (@["20% increased Physical Damage", "20% increased Physical Damage"],
         @["Greater Iron Rune", "Greater Iron Rune"], 2.0)
      else:
        (@["15% increased Physical Damage", "15% increased Physical Damage"],
         @["Iron Rune", "Iron Rune"], 0.4)
  of "Body Armour":
    if tier == "budget":
      (@["+7% to Chaos Resistance", "+25 to maximum Life"],
       @["Soul Core of Tacati", "Body Rune"], 0.8)
    else:
      (@["+7% to Chaos Resistance", "+25 to maximum Life"],
       @["Soul Core of Tacati", "Body Rune"], (if tier == "endgame": 2.5 else: 1.0))
  of "Boots", "Gloves", "Helmet":
    (@["+25 to maximum Life", "+12% to Cold Resistance"],
     @["Body Rune", "Glacial Rune"], 0.4)
  else:
    (@[], @[], 0.0)

proc appendRunesToRareRaw*(rawText: string, runes: seq[string]): string =
  if runes.len == 0: return rawText
  var outLines: seq[string] = @[]
  for ln in rawText.splitLines():
    if not ln.strip().startsWith("{rune}"):
      outLines.add(ln)
  var hasSockets = false
  for ln in outLines:
    if ln.strip().toLowerAscii().startsWith("sockets:"):
      hasSockets = true
      break
  if not hasSockets:
    var sockLine = "Sockets:"
    for _ in 0 ..< runes.len: sockLine.add(" S")
    # Insere apos Item Level / Quality
    var insPos = min(4, outLines.len)
    for i, ln in outLines:
      if ln.strip().toLowerAscii().startsWith("implicits:"):
        insPos = i
        break
    outLines.insert(sockLine, insPos)
  for r in runes:
    outLines.add("{rune}" & r)
  outLines.join("\n")

proc buildWeaponSet2SwapGear*(primaryKind, tier: string): seq[LoadoutItem] =
  let (lvl, dur, cs, costMain, costOff) = case tier
    of "budget": (2, 18, 12, 1.0, 0.5)
    of "mid": (3, 25, 18, 3.5, 1.5)
    else: (4, 34, 24, 8.0, 4.0)
  let focusLabel = case primaryKind
    of "totem", "melee", "melee_shield", "monk": "Warcry/Curse"
    of "minion": "Offering/Curse"
    else: "Curse/Exposure"
  let staffRaw = [
    "Rarity: RARE",
    "Stockfish Swap " & focusLabel,
    "Chiming Staff",
    "Item Level: 82",
    "Quality: 20",
    "Implicits: 0",
    "+" & $lvl & " to Level of all Spell Skills",
    $cs & "% increased Cast Speed",
    $dur & "% increased Skill Effect Duration",
    "20% increased Area of Effect"
  ].join("\n")
  if primaryKind in ["spell", "minion"]:
    result.add(LoadoutItem(
      slot: "Weapon 1 Swap",
      name: "Stockfish Swap Wand",
      base: "Dueling Wand",
      rawText: [
        "Rarity: RARE",
        "Stockfish Swap Wand",
        "Dueling Wand",
        "Item Level: 82",
        "Quality: 20",
        "Implicits: 0",
        "+" & $lvl & " to Level of all Spell Skills",
        $cs & "% increased Cast Speed",
        $dur & "% increased Skill Effect Duration"
      ].join("\n"),
      costEx: costMain
    ))
    result.add(LoadoutItem(
      slot: "Weapon 2 Swap",
      name: "Stockfish Swap Focus",
      base: "Tasalian Focus",
      rawText: [
        "Rarity: RARE",
        "Stockfish Swap Focus",
        "Tasalian Focus",
        "Item Level: 82",
        "Quality: 20",
        "Implicits: 0",
        "+60 to maximum Energy Shield",
        "20% increased Area of Effect",
        $dur & "% increased Skill Effect Duration"
      ].join("\n"),
      costEx: costOff
    ))
  else:
    result.add(LoadoutItem(
      slot: "Weapon 1 Swap",
      name: "Stockfish Swap Chiming Staff",
      base: "Chiming Staff",
      rawText: staffRaw,
      costEx: costMain
    ))

proc buildCiEsJewels*(
  socketNodeIds: seq[int],
  primaryKind, tier: string,
  maxJewels = 4
): seq[SocketedJewel] =
  if socketNodeIds.len == 0: return
  let dmgMod = if primaryKind in ["spell", "minion"]: "14% increased Spell Damage" else: "14% increased Attack Damage"
  let mods = @[
    "15% increased maximum Energy Shield",
    "12% faster start of Energy Shield Recharge",
    dmgMod,
    "10% increased Block Chance"
  ]
  let count = min(maxJewels, socketNodeIds.len)
  for i in 0 ..< count:
    let nid = socketNodeIds[i]
    let jName = "Stockfish CI Jewel " & $(i + 1)
    var lines = @["Rarity: RARE", jName, "Sapphire", "Item Level: 82", "Implicits: 0"]
    for m in mods: lines.add(m)
    result.add(SocketedJewel(
      nodeId: nid,
      slotName: "Jewel " & $nid,
      name: jName,
      base: "Sapphire",
      rawText: lines.join("\n"),
      costEx: if tier == "mid": 3.5 else: 8.5
    ))

proc buildMaxBlockJewels*(
  socketNodeIds: seq[int],
  primaryKind, tier: string,
  maxJewels = 4
): seq[SocketedJewel] =
  if socketNodeIds.len == 0: return
  let dmgMod = if primaryKind in ["spell", "minion"]: "14% increased Spell Damage" else: "14% increased Attack Damage"
  let mods = @[
    "12% increased Block Chance",
    "+2% to Maximum Fire Resistance",
    dmgMod,
    "15% increased Critical Damage Bonus"
  ]
  let count = min(maxJewels, socketNodeIds.len)
  for i in 0 ..< count:
    let nid = socketNodeIds[i]
    let jName = "Stockfish Fortress Jewel " & $(i + 1)
    var lines = @["Rarity: RARE", jName, "Ruby", "Item Level: 82", "Implicits: 0"]
    for m in mods: lines.add(m)
    result.add(SocketedJewel(
      nodeId: nid,
      slotName: "Jewel " & $nid,
      name: jName,
      base: "Ruby",
      rawText: lines.join("\n"),
      costEx: if tier == "mid": 4.0 else: 9.5
    ))

proc buildFlasksAndCharms*(tier: string, gearMode = ""): seq[LoadoutItem] =
  let lifeRaw = if tier == "budget":
    "Rarity: MAGIC\nGreater Life Flask\nUltimate Life Flask\nQuality: 20\nImplicits: 0\n30% increased Amount Recovered"
  else:
    "Rarity: MAGIC\nSeething Ultimate Life Flask of Recovery\nUltimate Life Flask\nQuality: 20\nImplicits: 0\n50% increased Amount Recovered\nInstant Recovery"
  result.add(LoadoutItem(slot: "Flask 1", name: "Ultimate Life Flask", base: "Ultimate Life Flask", rawText: lifeRaw, costEx: 0.5))

  let manaRaw = "Rarity: MAGIC\nAmple Ultimate Mana Flask\nUltimate Mana Flask\nQuality: 20\nImplicits: 0\n40% increased Charges"
  result.add(LoadoutItem(slot: "Flask 2", name: "Ultimate Mana Flask", base: "Ultimate Mana Flask", rawText: manaRaw, costEx: 0.5))

  result.add(LoadoutItem(
    slot: "Charm 1", name: "Thawing Charm", base: "Thawing Charm",
    rawText: "Rarity: MAGIC\nThawing Charm\nThawing Charm\nImplicits: 0\nUsed when you become Frozen",
    costEx: 0.5
  ))
  result.add(LoadoutItem(
    slot: "Charm 2", name: "Staunching Charm", base: "Staunching Charm",
    rawText: "Rarity: MAGIC\nStaunching Charm\nStaunching Charm\nImplicits: 0\nUsed when you start Bleeding",
    costEx: 0.5
  ))
  if tier != "budget":
    if gearMode == "ci_es":
      result.add(LoadoutItem(
        slot: "Charm 3", name: "Stone Charm", base: "Stone Charm",
        rawText: "Rarity: MAGIC\nStone Charm\nStone Charm\nImplicits: 0\nUsed when you become Stunned\n+25% to Stun Threshold",
        costEx: 1.0
      ))
    else:
      result.add(LoadoutItem(
        slot: "Charm 3", name: "Amethyst Charm", base: "Amethyst Charm",
        rawText: "Rarity: MAGIC\nAmethyst Charm\nAmethyst Charm\nImplicits: 0\nUsed when you take Chaos Damage\n+25% to Chaos Resistance",
        costEx: 1.0
      ))

proc cleanNinjaModText*(raw: string): string =
  ## Converte markup PoE 2 do poe.ninja (`[Key|Display Text]`, `[Tag]`) e resolve
  ## intervalos numéricos `(a-b)` para o ponto médio (preservando decimais quando houver `.`).
  var noMarkup = newStringOfCap(raw.len)
  var i = 0
  while i < raw.len:
    if raw[i] == '[':
      let closeIdx = raw.find(']', i + 1)
      if closeIdx > i:
        let inner = raw[i + 1 ..< closeIdx]
        let pipeIdx = inner.find('|')
        if pipeIdx >= 0:
          noMarkup.add(inner[pipeIdx + 1 .. ^1])
        else:
          noMarkup.add(inner)
        i = closeIdx + 1
        continue
    noMarkup.add(raw[i])
    inc i

  var resolved = newStringOfCap(noMarkup.len)
  i = 0
  while i < noMarkup.len:
    if noMarkup[i] == '(':
      let closeIdx = noMarkup.find(')', i + 1)
      if closeIdx > i:
        let inner = noMarkup[i + 1 ..< closeIdx].strip()
        let dashIdx = inner.find('-')
        if dashIdx > 0 and dashIdx < inner.len - 1:
          let aStr = inner[0 ..< dashIdx].strip()
          let bStr = inner[dashIdx + 1 .. ^1].strip()
          try:
            let aVal = parseFloat(aStr)
            let bVal = parseFloat(bStr)
            let mid = (aVal + bVal) * 0.5
            if '.' in aStr or '.' in bStr:
              let r1 = round(mid, 2)
              var s = $r1
              while s.endsWith("0") and '.' in s: s.setLen(s.len - 1)
              if s.endsWith("."): s.setLen(s.len - 1)
              resolved.add(s)
            else:
              resolved.add($int(round(mid)))
            i = closeIdx + 1
            continue
          except ValueError:
            discard
    resolved.add(noMarkup[i])
    inc i
  resolved.strip()

proc trade2CategoryForItemType*(itemType: string): string =
  ## Mapeia classes/tipos de item do PoB2/PoE 2 para o filtro oficial `type_filters.category.option` do Trade2.
  case itemType.strip().toLowerAscii()
  of "dagger", "daggers": "weapon.dagger"
  of "claw", "claws": "weapon.claw"
  of "one hand sword", "one hand swords": "weapon.onesword"
  of "one hand axe", "one hand axes": "weapon.oneaxe"
  of "one hand mace", "one hand maces": "weapon.onemace"
  of "spear", "spears": "weapon.spear"
  of "flail", "flails": "weapon.flail"
  of "two hand sword", "two hand swords": "weapon.twosword"
  of "two hand axe", "two hand axes": "weapon.twoaxe"
  of "two hand mace", "two hand maces": "weapon.twomace"
  of "quarterstaff", "quarterstaves": "weapon.warstaff"
  of "talisman", "talismans": "weapon.talisman"
  of "bow", "bows": "weapon.bow"
  of "crossbow", "crossbows": "weapon.crossbow"
  of "wand", "wands": "weapon.wand"
  of "sceptre", "sceptres": "weapon.sceptre"
  of "staff", "staves": "weapon.staff"
  of "trap tool", "trap", "traps": "weapon.trap"
  of "helmet", "helmets": "armour.helmet"
  of "body armour", "body armours": "armour.chest"
  of "gloves": "armour.gloves"
  of "boots", "socketless boots": "armour.boots"
  of "quiver", "quivers": "armour.quiver"
  of "shield", "shields": "armour.shield"
  of "buckler", "bucklers": "armour.buckler"
  of "focus", "foci": "armour.focus"
  of "amulet", "amulets": "accessory.amulet"
  of "ring", "rings": "accessory.ring"
  of "belt", "belts": "accessory.belt"
  of "jewel", "jewels": "jewel"
  of "flask", "flasks": "flask"
  of "charm", "charms": "charm"
  of "tablet", "tablets": "tablet"
  else: ""
