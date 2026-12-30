## Conversor Mobalytics `.build` (JSON) -> XML `<PathOfBuilding2>` + diagnóstico estático de gargalos.
## Mapeia classId/ascendClassId e stringId -> nodeId diretamente do `TreeData/1_0/tree.json` do PoB2.
## Zero dependências externas (Nim puro, --mm:orc).
##
## Compilar:
##   nim c -d:release --mm:orc -o:trabalho/pob2/mobalytics_to_pob.exe tools/pob2/mobalytics_to_pob.nim
##
## Executar:
##   .\trabalho\pob2\mobalytics_to_pob.exe "D:\[1.0] Zoo Companion Huntress - League Starter\Early Endgame - [1.0] Zoo Companion Hunt.build" trabalho/huntress/early_endgame_huntress.xml

import std/[algorithm, json, os, sets, strformat, strutils, tables]

type
  GemDbEntry = object
    name, gemId, skillId: string

  TreeLookup = object
    nodeByStringId: Table[string, int]
    classByInternalAsc: Table[string, tuple[cls, asc: string, clsId, ascId: int]]

proc escXml(s: string): string =
  s.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;").replace("\"", "&quot;")

proc mapSlot(invId: string): string =
  case invId
  of "Weapon1": "Weapon 1"
  of "Offhand1": "Weapon 2"
  of "Helm1": "Helmet"
  of "BodyArmour1": "Body Armour"
  of "Gloves1": "Gloves"
  of "Boots1": "Boots"
  of "Amulet1": "Amulet"
  of "Belt1": "Belt"
  of "Ring1": "Ring 1"
  of "Ring2": "Ring 2"
  else: ""

proc loadTreeLookup(treePath: string): TreeLookup =
  result.nodeByStringId = initTable[string, int]()
  result.classByInternalAsc = initTable[string, tuple[cls, asc: string, clsId, ascId: int]]()
  doAssert fileExists(treePath), "tree.json nao encontrado: " & treePath
  let tj = parseJson(readFile(treePath))

  for c in tj["classes"].getElems():
    let clsName = c{"name"}.getStr("")
    let clsId = c{"integerId"}.getInt(0)
    if "ascendancies" in c and c["ascendancies"].kind == JArray:
      var aIdx = 0
      for a in c["ascendancies"].getElems():
        inc aIdx
        let intId = a{"internalId"}.getStr("")
        let ascName = a{"name"}.getStr("")
        if intId.len > 0:
          result.classByInternalAsc[intId] = (clsName, ascName, clsId, aIdx)

  for k, v in tj["nodes"].pairs:
    let sid = v{"stringId"}.getStr("")
    if sid.len == 0: continue
    let nid = v{"skill"}.getInt(try: parseInt(k) except ValueError: -1)
    if nid > 0:
      result.nodeByStringId[sid] = nid

proc stripNumPrefix(line: string): string =
  let s = line.strip()
  var i = 0
  while i < s.len and s[i] in {'0'..'9'}: inc i
  if i > 0 and i + 1 < s.len and s[i] == '.' and s[i + 1] == ' ':
    return s[i + 2 .. ^1].strip()
  s

proc extractFirstInt(s: string): int =
  var i = 0
  while i < s.len and s[i] notin {'0'..'9', '-'}: inc i
  if i >= s.len: return 0
  var j = i
  if s[j] == '-': inc j
  while j < s.len and s[j] in {'0'..'9'}: inc j
  try: parseInt(s[i ..< j]) except ValueError: 0

proc loadGemDb(path: string): Table[string, GemDbEntry] =
  result = initTable[string, GemDbEntry]()
  if not fileExists(path): return
  let j = parseJson(readFile(path))
  for arrKey in ["activeSkills", "supportGems"]:
    if arrKey notin j: continue
    for g in j[arrKey].getElems():
      let gid = g{"gemId"}.getStr("")
      let sid = g{"skillId"}.getStr("")
      let nm = g{"name"}.getStr("")
      if gid.len == 0 or nm.len == 0: continue
      result[gid] = GemDbEntry(name: nm, gemId: gid, skillId: sid)
      let tail = gid.split('/')[^1]
      if tail notin result:
        result[tail] = GemDbEntry(name: nm, gemId: gid, skillId: sid)

proc fallbackGemName(rawId: string): string =
  var tail = rawId.split('/')[^1]
  for pfx in ["SkillGem", "SupportGem"]:
    if tail.startsWith(pfx): tail = tail[pfx.len .. ^1]
  for ch in tail:
    if result.len > 0 and ch in {'A'..'Z'} and result[^1] != ' ':
      result.add ' '
    result.add ch

proc main() =
  if paramCount() < 2:
    quit("Uso: mobalytics_to_pob <entrada.build> <saida.xml> [db.json] [tree.json]", 1)
  let inPath = paramStr(1)
  let outPath = paramStr(2)
  let dbPath = if paramCount() >= 3: paramStr(3) else: r"D:\projetos\poe2-stockfish-ai\data\poe2_full_game_db.json"
  let treePath = if paramCount() >= 4: paramStr(4)
                 else: getEnv("APPDATA") / "Path of Building Community (PoE2)" / "TreeData" / "1_0" / "tree.json"
  doAssert fileExists(inPath), "arquivo .build nao encontrado: " & inPath

  let gemDb = loadGemDb(dbPath)
  let treeLk = loadTreeLookup(treePath)
  let j = parseJson(readFile(inPath))
  let buildName = j{"name"}.getStr("Imported Build")
  let ascKey = j{"ascendancy"}.getStr("Huntress2")
  let (clsName, ascName, clsId, ascId) = treeLk.classByInternalAsc.getOrDefault(
    ascKey, ("Huntress", "Spirit Walker", 8, 2))

  # Mapeamento real das passivas via stringId -> skill (ID numerico PoB2)
  var seenStr = initHashSet[string]()
  var nodeSet = initHashSet[int]()
  var unmatched: seq[string] = @[]
  var totalEntries = 0
  if "passives" in j and j["passives"].kind == JArray:
    for p in j["passives"].getElems():
      inc totalEntries
      let sid = p{"id"}.getStr("")
      if sid.len == 0 or sid in seenStr: continue
      seenStr.incl sid
      if sid in treeLk.nodeByStringId:
        nodeSet.incl treeLk.nodeByStringId[sid]
      else:
        unmatched.add sid

  var nodeIds: seq[int] = @[]
  for nid in nodeSet: nodeIds.add nid
  nodeIds.sort()
  var nodeStrs = newSeq[string](nodeIds.len)
  for i, nid in nodeIds: nodeStrs[i] = $nid

  var itemBlocks: seq[string] = @[]
  var slotLines: seq[string] = @[]
  var nextId = 1
  var totLife, totSpirit, totFire, totCold, totLight, totChaos, totMinionLv = 0
  var weakSlots: seq[string] = @[]

  echo "================================================================================"
  echo &"  MOBALYTICS -> PoB2 | {buildName}"
  echo &"  Classe: {clsName} / {ascName} ({ascKey} -> classId={clsId}, ascendClassId={ascId})"
  echo &"  Passivas mapeadas: {nodeIds.len}/{seenStr.len} unicas ({totalEntries} entradas no JSON) | nao mapeadas: {unmatched.len}"
  echo "================================================================================"

  for inv in j{"inventory_slots"}.getElems():
    let invId = inv{"inventory_id"}.getStr("")
    let slot = mapSlot(invId)
    if slot.len == 0: continue
    let rawTxt = inv{"additional_text"}.getStr("").strip()
    if rawTxt.len == 0: continue
    let lines = rawTxt.splitLines()
    let baseName = lines[0].strip()
    var mods: seq[string] = @[]
    var slotLife, slotSpirit, slotMinion = 0
    for idx in 1 ..< lines.len:
      let m = stripNumPrefix(lines[idx])
      if m.len == 0: continue
      mods.add m
      let lo = m.toLowerAscii()
      let v = extractFirstInt(m)
      if "to maximum life" in lo:
        slotLife += v; totLife += v
      elif "to spirit" in lo and "%" notin lo:
        slotSpirit += v; totSpirit += v
      elif "to all elemental resistances" in lo:
        totFire += v; totCold += v; totLight += v
      elif "to fire resistance" in lo:
        totFire += v
      elif "to cold resistance" in lo:
        totCold += v
      elif "to lightning resistance" in lo:
        totLight += v
      elif "to chaos resistance" in lo:
        totChaos += v
      elif "level of all minion skills" in lo:
        slotMinion += v; totMinionLv += v

    if slot in ["Body Armour", "Ring 1", "Ring 2", "Belt", "Helmet", "Gloves", "Boots", "Amulet"]:
      if slotLife == 0 and slot != "Body Armour":
        weakSlots.add(&"{slot} ({baseName}): sem Life flat")
      elif mods.len <= 4:
        weakSlots.add(&"{slot} ({baseName}): apenas {mods.len} mods (espaco para +2 afixos)")

    var itText = "Rarity: RARE\nImported " & slot & "\n" & baseName & "\nImplicits: 0\n"
    for m in mods: itText.add(m & "\n")
    itemBlocks.add("\t\t<Item id=\"" & $nextId & "\">\n" & escXml(itText.strip()) & "\n\t\t</Item>")
    slotLines.add("\t\t\t<Slot name=\"" & escXml(slot) & "\" itemId=\"" & $nextId & "\"/>")
    inc nextId

  var skillBlocks: seq[string] = @[]
  var mainIdx = 1
  var hasCompanion = false
  var skCounter = 0
  const CompanionMonster = "Metadata/Monsters/GoreCharger/GoreCharger"

  for sk in j{"skills"}.getElems():
    let rawId = sk{"id"}.getStr("")
    if rawId.len == 0: continue
    inc skCounter
    let tail = rawId.split('/')[^1]
    var matched =
      if rawId in gemDb: gemDb[rawId]
      elif tail in gemDb: gemDb[tail]
      else: GemDbEntry(name: fallbackGemName(rawId), gemId: rawId, skillId: tail)

    var extraAttrs = ""
    if "TameBeast" in rawId or "SummonBeast" in rawId:
      # Mapeia para o minion real Companion (SummonBeastPlayer) com besta configurada no PoB2
      hasCompanion = true
      if mainIdx == 1: mainIdx = skCounter
      matched = GemDbEntry(
        name: "Companion: Diretusk Boar",
        gemId: "Metadata/Items/Gems/SkillGemSummonBeast",
        skillId: "SummonBeastPlayer"
      )
      extraAttrs = " skillMinion=\"" & CompanionMonster &
                   "\" skillMinionCalcs=\"" & CompanionMonster &
                   "\" skillMinionSkill=\"1\" skillMinionSkillCalcs=\"1\" variantId=\"SummonBeast\""

    let isZooMinion = ("TameBeast" in rawId) or ("SummonBeast" in rawId) or ("WildProtector" in rawId) or ("SkeletalCleric" in rawId)
    let fullAttr = if isZooMinion: " includeInFullDPS=\"true\"" else: ""
    var blk = "\t\t\t<Skill enabled=\"true\" set1=\"true\" set2=\"true\"" & fullAttr & " mainActiveSkill=\"1\" label=\"" & escXml(matched.name) & "\">\n"
    blk.add("\t\t\t\t<Gem gemId=\"" & escXml(matched.gemId) & "\" skillId=\"" & escXml(matched.skillId) &
            "\" nameSpec=\"" & escXml(matched.name) & "\" level=\"20\" quality=\"20\" enabled=\"true\" count=\"1\"" & extraAttrs & "/>\n")
    for sup in sk{"support_skills"}.getElems():
      let sidRaw = sup{"id"}.getStr("")
      if sidRaw.len == 0: continue
      let stail = sidRaw.split('/')[^1]
      let sm =
        if sidRaw in gemDb: gemDb[sidRaw]
        elif stail in gemDb: gemDb[stail]
        else: GemDbEntry(name: fallbackGemName(sidRaw), gemId: sidRaw, skillId: stail)
      blk.add("\t\t\t\t<Gem gemId=\"" & escXml(sm.gemId) & "\" skillId=\"" & escXml(sm.skillId) &
              "\" nameSpec=\"" & escXml(sm.name) & "\" level=\"20\" quality=\"20\" enabled=\"true\" count=\"1\"/>\n")
    blk.add("\t\t\t</Skill>")
    skillBlocks.add blk

  var xml = "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n"
  xml.add("<PathOfBuilding2>\n")
  if hasCompanion:
    xml.add("\t<Build level=\"90\" targetVersion=\"0_1\" className=\"" & escXml(clsName) &
            "\" ascendClassName=\"" & escXml(ascName) & "\" mainSocketGroup=\"" & $mainIdx & "\" viewMode=\"TREE\">\n")
    xml.add("\t\t<BeastCompanion id=\"" & CompanionMonster & "\"/>\n")
    xml.add("\t</Build>\n")
  else:
    xml.add("\t<Build level=\"90\" targetVersion=\"0_1\" className=\"" & escXml(clsName) &
            "\" ascendClassName=\"" & escXml(ascName) & "\" mainSocketGroup=\"" & $mainIdx & "\" viewMode=\"TREE\"/>\n")
  xml.add("\t<Tree activeSpec=\"1\">\n")
  xml.add("\t\t<Spec title=\"Mobalytics Import\" treeVersion=\"1_0\" classId=\"" & $clsId &
          "\" ascendClassId=\"" & $ascId & "\" ascendancyInternalId=\"" & escXml(ascKey) &
          "\" nodes=\"" & nodeStrs.join(",") & "\" masteryEffects=\"\">\n")
  xml.add("\t\t\t<Sockets/>\n\t\t</Spec>\n\t</Tree>\n")
  xml.add("\t<Skills activeSkillSet=\"1\" defaultGemLevel=\"normalMaximum\" showLegacyGems=\"false\" sortGemsByDPS=\"true\">\n")
  xml.add("\t\t<SkillSet id=\"1\" title=\"Main\">\n")
  xml.add(skillBlocks.join("\n") & "\n")
  xml.add("\t\t</SkillSet>\n\t</Skills>\n")
  xml.add("\t<Items activeItemSet=\"1\">\n")
  xml.add(itemBlocks.join("\n") & "\n")
  xml.add("\t\t<ItemSet id=\"1\">\n")
  xml.add(slotLines.join("\n") & "\n")
  xml.add("\t\t</ItemSet>\n\t</Items>\n")
  xml.add("\t<ConfigSet id=\"1\" title=\"Default\"/>\n")
  xml.add("</PathOfBuilding2>\n")

  let outDir = parentDir(outPath)
  if outDir.len > 0 and not dirExists(outDir): createDir(outDir)
  writeFile(outPath, xml)

  echo &"  Resumo de gear: Life_flat=+{totLife} | Spirit=+{totSpirit} | +MinionLv=+{totMinionLv}"
  echo &"  Resistencias (gear): Fire=+{totFire}% | Cold=+{totCold}% | Light=+{totLight}% | Chaos=+{totChaos}%"
  echo &"  Skills convertidas: {skCounter} grupos | mainSocketGroup={mainIdx} | hasCompanion={hasCompanion} | Itens={nextId - 1}"
  if weakSlots.len > 0:
    echo "  Gargalos estaticos de gear detectados:"
    for w in weakSlots: echo "    - " & w
  if unmatched.len > 0:
    echo "  Passivas nao mapeadas (primeiras 10): ", unmatched[0 ..< min(10, unmatched.len)].join(", ")
  echo &"  [OK] XML salvo: {outPath} ({getFileSize(outPath)} bytes)"

when isMainModule:
  main()
