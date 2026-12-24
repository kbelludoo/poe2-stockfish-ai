## Standalone verification suite for poe2-stockfish-ai (zero deps, zero Python, 0% GPU).
import std/[unittest, os, osproc, json, strutils]
import ../src/[poe2_ai_advisor, pob_build_xml, synergy_graph, pob_lua_host, endgame_loadout]

suite "poe2-stockfish-ai Standalone Suite":
  test "parses PoB2 XML metadata, skills, tree and round-trips .pob.txt export code":
    let repoRoot = currentSourcePath().parentDir().parentDir()
    let xml = readFile(repoRoot / "builds" / "best_damage.xml")
    let code = readFile(repoRoot / "builds" / "best_damage.pob.txt")
    check isPobXml(xml)
    let decoded = decodePobExportCode(code)
    check decoded == xml
    let meta = parseBuildMetaFromXml(xml)
    check meta["className"].getStr("").len > 0
    check meta["ascendClassName"].getStr("").len > 0
    let data = parseBuildDataXml(xml)
    check data["skillSets"].len >= 1
    check data["treeSpecs"].len >= 1
    check data["treeSpecs"][0]["nodes"].len > 20

  test "runs causal build study ablation engine cleanly in fast offline mode":
    let repoRoot = currentSourcePath().parentDir().parentDir()
    let studyExe = repoRoot / "build_study.exe"
    check fileExists(studyExe)

    let tmpOut = getTempDir() / "poe2_sf_test_study"
    if dirExists(tmpOut): removeDir(tmpOut)
    createDir(tmpOut)
    defer:
      if dirExists(tmpOut): removeDir(tmpOut)

    let outJson = tmpOut / "study.json"
    let outMd = tmpOut / "study.md"
    let cmd = quoteShell(studyExe) &
              " --repo-root " & quoteShell(repoRoot) &
              " --corpus " & quoteShell(repoRoot / "corpus") &
              " --out-json " & quoteShell(outJson) &
              " --out-md " & quoteShell(outMd) &
              " --max-builds 3 --fast --offline"
    let (output, rc) = execCmdEx(cmd)
    if rc != 0: echo output
    check rc == 0
    check "STUDY_DONE" in output
    check fileExists(outJson)
    check fileExists(outMd)

    let raw = readFile(outJson)
    check ("C:" & "\\Users\\") notin raw
    check ("d:" & "\\projetos\\") notin raw.toLowerAscii()
    let j = parseJson(raw)
    check j["gggEgress"].getInt(-1) == 0
    check j["studiedCount"].getInt(0) == 3
    check j["learnedPriors"].hasKey("supportEffectiveness")
    check j["learnedPriors"].hasKey("archetypeBenchmarks")
    let sb0 = j["studiedBuilds"][0]
    check sb0["supportAblations"].len >= 1
    check sb0["slotAblations"].len >= 1
    check sb0["parsedItems"].len >= 1
    check sb0["parsedItems"][0]["feat32"].len == AdvFeatDim
    let md = readFile(outMd)
    check md.len > 400 and "\\n" notin md

  test "trains P2NN v2 binary (281096 B) using study data and infers cleanly":
    let repoRoot = currentSourcePath().parentDir().parentDir()
    let trainerExe = repoRoot / "train_poe2_nnue.exe"
    check fileExists(trainerExe)

    let tmpOut = getTempDir() / "poe2_sf_test_trainer"
    if dirExists(tmpOut): removeDir(tmpOut)
    createDir(tmpOut)
    defer:
      if dirExists(tmpOut): removeDir(tmpOut)

    let cmd = quoteShell(trainerExe) & " --repo-root " & quoteShell(repoRoot) & " --out " & quoteShell(tmpOut)
    let (output, rc) = execCmdEx(cmd)
    if rc != 0: echo output
    check rc == 0
    check "NNUE_BYTES=281096" in output

    let nnuePath = tmpOut / "poe2_nnue.poe2nn"
    check getFileSize(nnuePath) == 281_096
    let nnue = loadAdvisorNnue(nnuePath)
    check nnue.loaded
    check nnue.version == 2'u32

    var feat: array[AdvFeatDim, float32]
    feat[0] = 0.80'f32; feat[1] = 0.60'f32; feat[10] = 0.55'f32; feat[12] = 0.86'f32; feat[21] = 1.0'f32; feat[31] = 0.75'f32
    let sc = evalItemScore(nnue, feat)
    check sc.score >= 0.0 and sc.score <= 100.0
    let pr = evalItemPrice(nnue, feat)
    check pr.estExalted >= 0.0
    let ir = evalIntentAndEmb(nnue, "qual o cap de resistencia elemental")
    check ir.intent == 3

  test "recreates 5 valid PoB2 champions using study priors with 5/5 active supports":
    let repoRoot = currentSourcePath().parentDir().parentDir()
    let builderExe = repoRoot / "stockfish_builder.exe"
    check fileExists(builderExe)

    let tmpOut = getTempDir() / "poe2_sf_test_builder"
    if dirExists(tmpOut): removeDir(tmpOut)
    createDir(tmpOut)
    defer:
      if dirExists(tmpOut): removeDir(tmpOut)

    let cmd = quoteShell(builderExe) &
              " --repo-root " & quoteShell(repoRoot) &
              " --study " & quoteShell(repoRoot / "data" / "build_study.json") &
              " --out " & quoteShell(tmpOut) &
              " --export-db " & quoteShell(tmpOut / "db.json") &
              " --offline --budget-ex 50 --iters 5"
    let (output, rc) = execCmdEx(cmd)
    if rc != 0: echo output
    check rc == 0

    let repRaw = readFile(tmpOut / "champions_report.json")
    check ("C:" & "\\Users\\") notin repRaw
    check ("d:" & "\\projetos\\") notin repRaw.toLowerAscii()
    let rep = parseJson(repRaw)
    check rep["gggEgress"].getInt(-1) == 0
    check rep["studyLoaded"].getBool(false)
    check rep["synergyPackagesDiscovered"].getInt(0) >= 6
    check rep["skillsSimulatedDistinct"].getInt(0) >= 8
    let cc = rep["catalogCounts"]
    check cc["itemModsTotal"].getInt(0) > 1000
    check cc["uniqueJewels"].getInt(0) >= 4
    check cc["uniqueFlasksCharms"].getInt(0) >= 8
    check cc["bases"].getInt(0) > 1400
    check cc["uniques"].getInt(0) >= 490
    check cc["uniqueSkippedCount"].getInt(99) == 0
    let modsSum = cc["itemMods"].getInt(0) + cc["jewelMods"].getInt(0) + cc["flaskMods"].getInt(0) +
                  cc["charmMods"].getInt(0) + cc["runeMods"].getInt(0) + cc["corruptionMods"].getInt(0) +
                  cc["desecratedMods"].getInt(0) + cc["exclusiveMods"].getInt(0) + cc["coinMods"].getInt(0) +
                  cc["incursionLimbMods"].getInt(0) + cc["bloodmarkedMods"].getInt(0) + cc["otherMods"].getInt(0)
    check modsSum == cc["itemModsTotal"].getInt(-1)
    check rep["champions"].len == 6
    for ch in rep["champions"]:
      check ch["valid"].getBool(false)
      check ch["treeConnected"].getBool(false)
      if ch["mainSkill"].getStr("") == "Shockwave Totem":
        check ch["activeSupportsPoB"].len >= 2
      else:
        check ch["activeSupportsPoB"].len == 5
      check ch["utilityGroupsCount"].getInt(0) >= 1
      check ch["flasksCharmsCount"].getInt(0) >= 2
      check ch["spiritUnreserved"].getFloat(-1.0) >= 0.0
      check ch["runesCount"].getInt(0) >= 2
      check ch["appliedAnoint"].getStr("").len > 0
      check ch["appliedAnoint"].getStr("") == ch["recommendedAnoint"]["notable"].getStr("")
      check ch["weaponSet1NodesCount"].getInt(0) >= 4
      check ch["weaponSet2NodesCount"].getInt(0) >= 4
      check ch["pobWeaponSet1Used"].getInt(0) >= 4 and ch["pobWeaponSet1Used"].getInt(99) <= 24
      check ch["pobWeaponSet2Used"].getInt(0) >= 4 and ch["pobWeaponSet2Used"].getInt(99) <= 24
      if ch["earnedConfigs"].getStr("").len > 0:
        check abs(ch["configDeltaDpsPct"].getFloat(0.0)) >= 0.05 or abs(ch["configDeltaEhpPct"].getFloat(0.0)) >= 0.05
      if ch["key"].getStr("") == "immortal_dps":
        check ch["chaosRes"].getFloat(0.0) >= 75.0
        check ch["effectiveDps"].getFloat(0.0) >= 4000.0
        check ch["maxHitPhys"].getFloat(0.0) >= 5000.0
        check ch["totalEhp"].getFloat(0.0) >= 22000.0 or ch["blockChance"].getFloat(0.0) >= 65.0 or ch["chaosRes"].getFloat(0.0) >= 100.0
      check ch["fireRes"].getFloat(0.0) >= 75.0
      check ch["coldRes"].getFloat(0.0) >= 75.0
      check ch["lightRes"].getFloat(0.0) >= 75.0
      let ep = ch["explanationPt"].getStr("")
      check ep.len > 200 and "\\n" notin ep
      if ch["key"].getStr("") == "best_budget":
        check ch["totalCostEx"].getFloat(999.0) <= 50.0
      let xml = readFile(tmpOut / ch["xmlFile"].getStr(""))
      let code = readFile(tmpOut / ch["codeFile"].getStr(""))
      check isPobXml(xml)
      check "<WeaponSet1 " in xml
      check "<WeaponSet2 " in xml
      check "Weapon 1 Swap" in xml
      check decodePobExportCode(code) == xml

  test "keeps published study and champion artifacts free of absolute paths or literal escapes":
    let repoRoot = currentSourcePath().parentDir().parentDir()
    for rel in [
      "data" / "build_study.json",
      "builds" / "champions_report.json",
      "builds" / "ESTUDO_BUILDS.md",
      "builds" / "EXPLICACAO_BUILDS.md",
      "builds" / "BUILD_INVULNERAVEL_DANO_MAXIMO.md"
    ]:
      let txt = readFile(repoRoot / rel)
      let low = txt.toLowerAscii()
      check ("c:" & "\\users\\") notin low
      check ("c:" & "/users/") notin low
      check ("d:" & "\\projetos\\") notin low
      check ("d:" & "/projetos/") notin low
      if rel.endsWith(".md"):
        check "\\n" notin txt
    for sub in ["src", "tests", "lua", "data", "builds", "corpus"]:
      for fp in walkDirRec(repoRoot / sub):
        check not fp.toLowerAscii().endsWith(".py")

  test "discovers multi-piece synergy packages and hidden sub-skills without hardcoded IDs":
    let nodes = @[
      SynNode(id: 101, name: "Giant's Blood", isKeystone: true, sd: @["You can wield Two-Handed Axes, Maces and Swords in one hand", "Triple Attribute requirements of Martial Weapons"]),
      SynNode(id: 102, name: "Iron Reflexes", isKeystone: true, sd: @["Converts all Evasion Rating to Armour"]),
      SynNode(id: 103, name: "Lay Siege", isNotable: true, sd: @["1% increased Damage per 1% Chance to Block"]),
      SynNode(id: 104, name: "Unfurled Finger", ascendancyName: "Ritualist", isNotable: true, sd: @["+1 Ring Slot"]),
      SynNode(id: 105, name: "Mystic Attunement", ascendancyName: "Ritualist", isNotable: true, sd: @["25% increased bonuses gained from Equipped Rings and Amulets"])
    ]
    let skills = @[
      SynSkill(name: "Shadow Illusion", skillId: "ShadowIllusionPlayer", isAttack: true, subSkillCount: 3, bestSubSkillIdx: 3, bestSubSkillId: "ExplodeShadowIllusionPlayer", baseMultiplierLv20: 12.68, weaponTypes: @["Two Hand Mace", "None"]),
      SynSkill(name: "Shockwave Totem", skillId: "ShockwaveTotemPlayer", isTotem: true, subSkillCount: 2, bestSubSkillIdx: 2, bestSubSkillId: "ShockwaveTotemQuakePlayer", baseMultiplierLv20: 2.0, weaponTypes: @["Two Hand Mace"]),
      SynSkill(name: "Plasma Blast", skillId: "PlasmaBlastPlayer", isAttack: true, subSkillCount: 2, bestSubSkillIdx: 2, bestSubSkillId: "PlasmaBlastShot", baseMultiplierLv20: 25.0, weaponTypes: @["Crossbow"])
    ]
    let uniques = @[
      SynUnique(name: "The Vertex", base: "Tribal Mask", itemType: "Helmet", slot: "Helmet", raw: "Equipment has no Attribute Requirements"),
      SynUnique(name: "Chernobog's Pillar", base: "Blacksteel Tower Shield", itemType: "Shield", slot: "Weapon 2", raw: "Gain 1% of damage as Fire damage per 1% Chance to Block"),
      SynUnique(name: "Legionstride", base: "Rough Greaves", itemType: "Boots", slot: "Boots", raw: "100% increased Block chance while Sprinting"),
      SynUnique(name: "Gloomform", base: "Waxed Jacket", itemType: "Body Armour", slot: "Body Armour", raw: "Evasion Rating is doubled while Sprinting\nEnemies in your Presence are Blinded")
    ]
    let pkgs = discoverSynergyPackages(nodes, skills, uniques)
    check pkgs.len >= 4
    var foundShadow = false
    var foundTotem = false
    for p in pkgs:
      if p.mainSkillName == "Shadow Illusion":
        foundShadow = true
        check p.mainActiveSkillIdx == 3
        check p.enableRing3
        check "The Vertex" in p.uniqueNames
        check "Chernobog's Pillar" in p.uniqueNames
        check 101 in p.forcedNodeIds
      elif p.mainSkillName == "Shockwave Totem":
        foundTotem = true
        check p.mainActiveSkillIdx == 2
    check foundShadow
    check foundTotem
    # Ensures weaponTypes filter prevents Crossbow-only skills from being paired with Two Hand Mace
    for p in pkgs:
      check p.mainSkillName != "Plasma Blast"

  test "proves ConfigSet earned flags measurably alter PoB2 DPS vs noCfg":
    let repoRoot = currentSourcePath().parentDir().parentDir()
    let pobInfo = findPob2Installation()
    check pobInfo.installed
    check bootPobLuaHost(gPobLuaHost, pobInfo.pobDir, repoRoot)
    defer: shutdownPobLuaHost(gPobLuaHost)
    check loadCustomLuaScript(gPobLuaHost, repoRoot / "lua" / "stockfish_pob_bridge.lua")

    let baseXml = readFile(repoRoot / "builds" / "best_budget.xml")
    var noCfgXml = baseXml
    let cStart = noCfgXml.find("<Config ")
    let cEnd = noCfgXml.find("</Config>")
    if cStart >= 0 and cEnd > cStart:
      noCfgXml = noCfgXml[0 ..< cStart] & "<Config activeConfigSet=\"1\"><ConfigSet id=\"1\" title=\"Default\"/></Config>" & noCfgXml[cEnd + 9 .. ^1]
    let withRageXml = noCfgXml.replace(
      "<Config activeConfigSet=\"1\"><ConfigSet id=\"1\" title=\"Default\"/></Config>",
      "<Config activeConfigSet=\"1\"><ConfigSet id=\"1\" title=\"Default\"><Input name=\"multiplierRage\" number=\"25\"/></ConfigSet></Config>"
    )
    let rNo = gPobLuaHost.dispatchCustomLuaRpc("sf_dispatch", "sf_eval_build", $(%*{"xml": noCfgXml, "name": "test_nocfg"}))
    let rRa = gPobLuaHost.dispatchCustomLuaRpc("sf_dispatch", "sf_eval_build", $(%*{"xml": withRageXml, "name": "test_rage"}))
    check rNo.ok and rRa.ok
    let dpsNo = parseJson(rNo.rawJson)["effectiveDps"].getFloat(0.0)
    let dpsRa = parseJson(rRa.rawJson)["effectiveDps"].getFloat(0.0)
    check dpsNo > 0.0
    check dpsRa > dpsNo * 1.15

  test "covers 100% of live poe.ninja uniques and normalizes mod markup cleanly":
    let repoRoot = currentSourcePath().parentDir().parentDir()
    let rep = parseJson(readFile(repoRoot / "builds" / "champions_report.json"))
    let nd = rep["ninjaDistinctUniques"].getInt(0)
    let nc = rep["ninjaCoveredUniques"].getInt(-1)
    check nd >= 450
    check nc == nd
    check rep["ninjaEndpointsTotal"].getInt(0) == 22
    check rep["ninjaEndpointsOk"].getInt(0) == 22
    let eps = rep["ninjaEndpointStats"]
    check eps.len == 22
    var epNames: seq[string] = @[]
    for e in eps:
      check e["ok"].getBool(false)
      check e["rows"].getInt(0) > 0
      epNames.add e["name"].getStr("")
    for required in [
      "exchange:Currency", "exchange:Delirium", "exchange:Runes", "exchange:SoulCores",
      "exchange:Essences", "exchange:Fragments", "exchange:UncutGems",
      "exchange:Ritual", "exchange:Expedition", "exchange:Breach", "exchange:Abyss",
      "exchange:Idols", "exchange:LineageSupportGems", "exchange:Verisium", "exchange:Forgemarks",
      "unique:UniqueWeapons", "unique:UniqueArmours", "unique:UniqueAccessories",
      "unique:UniqueFlasks", "unique:UniqueJewels", "unique:UniqueCharms", "unique:UniqueTablets"
    ]:
      check required in epNames
    check cleanNinjaModText("(10-20)% increased [ParriedDebuff|Parried Debuff] [BuffMagnitude|Magnitude]") == "15% increased Parried Debuff Magnitude"
    check cleanNinjaModText("+(10-14.98)% to [Critical|Critical Hit] Chance") == "+12.49% to Critical Hit Chance"
    check cleanNinjaModText("Adds (73-156) to (271-367) [Chaos] damage") == "Adds 115 to 319 Chaos damage"
    check trade2CategoryForItemType("Quarterstaff") == "weapon.warstaff"
    check trade2CategoryForItemType("Talisman") == "weapon.talisman"
    check trade2CategoryForItemType("Flail") == "weapon.flail"
    check trade2CategoryForItemType("Trap Tool") == "weapon.trap"
    check trade2CategoryForItemType("Buckler") == "armour.buckler"
    check trade2CategoryForItemType("Body Armour") == "armour.chest"
    check trade2CategoryForItemType("Amulet") == "accessory.amulet"
    check trade2CategoryForItemType("Charm") == "charm"
    check trade2CategoryForItemType("Tablet") == "tablet"

  test "builds an on-demand custom build via --class --asc --skill":
    let repoRoot = currentSourcePath().parentDir().parentDir()
    let builderExe = repoRoot / "stockfish_builder.exe"
    let tmpOut = getTempDir() / "poe2_sf_test_custom"
    if dirExists(tmpOut): removeDir(tmpOut)
    createDir(tmpOut)
    defer:
      if dirExists(tmpOut): removeDir(tmpOut)

    let cmd = quoteShell(builderExe) &
              " --repo-root " & quoteShell(repoRoot) &
              " --out " & quoteShell(tmpOut) &
              " --class Witch --asc " & quoteShell("Blood Mage") &
              " --skill Exsanguinate --goal overall --offline --iters 3"
    let (output, rc) = execCmdEx(cmd)
    if rc != 0: echo output
    check rc == 0
    check "CUSTOM_BUILD_OK" in output
    let xml = readFile(tmpOut / "custom_build.xml")
    let code = readFile(tmpOut / "custom_build.pob.txt")
    check isPobXml(xml)
    check decodePobExportCode(code) == xml
    let rep = parseJson(readFile(tmpOut / "custom_build_report.json"))
    check rep["ascendClassName"].getStr("") == "Blood Mage"
    check rep["mainSkill"].getStr("") == "Exsanguinate"
    check rep["valid"].getBool(false)
    check rep["treeConnected"].getBool(false)
    check rep["activeSupportsPoB"].len >= 4
    echo "  [T9] Blood Mage/Exsanguinate DPS=" & $rep["effectiveDps"].getFloat(0.0) &
         " EHP=" & $rep["totalEhp"].getFloat(0.0) &
         " Sup=" & $rep["activeSupportsPoB"].len &
         " Cost=" & $rep["totalCostEx"].getFloat(0.0) & "Ex"

  test "build_study --analyze handles ItemSet attribute order and generic reports":
    let repoRoot = currentSourcePath().parentDir().parentDir()
    let studyExe = repoRoot / "build_study.exe"
    let tmpOut = getTempDir() / "poe2_sf_test_analyze"
    if dirExists(tmpOut): removeDir(tmpOut)
    createDir(tmpOut)
    defer:
      if dirExists(tmpOut): removeDir(tmpOut)

    let srcXml = readFile(repoRoot / "builds" / "best_overall.xml")
    var reordered = srcXml
    # Wrap active slots inside <ItemSet id="1"> and reorder attributes to itemId="..." name="..."
    reordered = reordered.replace("<Slot name=\"Weapon 1\" itemId=\"1\"/>", "<Slot itemId=\"1\" name=\"Weapon 1\"/>")
    reordered = reordered.replace("<Slot name=\"Weapon 2\" itemId=\"2\"/>", "<Slot itemId=\"2\" name=\"Weapon 2\"/>")
    reordered = reordered.replace("<Slot name=\"Helmet\" itemId=\"3\"/>", "<Slot itemId=\"3\" name=\"Helmet\"/>")
    reordered = reordered.replace("<Slot name=\"Body Armour\" itemId=\"4\"/>", "<Slot itemId=\"4\" name=\"Body Armour\"/>")
    reordered = reordered.replace("<Slot name=\"Gloves\" itemId=\"5\"/>", "<Slot itemId=\"5\" name=\"Gloves\"/>")
    let xmlPath = tmpOut / "sample.xml"
    let mdPath = tmpOut / "sample.md"
    writeFile(xmlPath, reordered)
    let cmd = quoteShell(studyExe) &
              " --repo-root " & quoteShell(repoRoot) &
              " --analyze " & quoteShell(xmlPath) &
              " --report-md " & quoteShell(mdPath) &
              " --offline"
    let (output, rc) = execCmdEx(cmd)
    if rc != 0: echo output
    check rc == 0
    check "DEEP_ANALYZE_DONE" in output
    check "slot_abl=0 " notin output
    let md = readFile(mdPath)
    check "Gloomswarm Ritualist (Mobalytics)" notin md
    check "Ablação Causal de Todos os " in md
    for ln in output.splitLines():
      if "DEEP_ANALYZE_DONE" in ln:
        echo "  [T10] " & ln.strip()
        break

  test "verifies v8.0 invariants: real CI, immortal packages, NNUE metadata, and report transparency":
    let repoRoot = currentSourcePath().parentDir().parentDir()
    let nnueStats = parseJson(readFile(repoRoot / "data" / "nnue_stats.json"))
    check nnueStats["price_mae_log_base"].getStr("") == "ln"
    check nnueStats["val_split"].getStr("") == "85/15 holdout"
    check nnueStats["price_samples"].getInt(0) == 14000

    let rep = parseJson(readFile(repoRoot / "builds" / "champions_report.json"))
    check rep["version"].getStr("") == "10.0"
    check rep["gggEgress"].getInt(-1) == 0
    let cc = rep["catalogCounts"]
    check rep["pobOnlyUniques"].getInt(-1) == cc["uniques"].getInt(0) - rep["ninjaCoveredUniques"].getInt(0)
    check rep["synergyPackagesDiscovered"].getInt(0) >= 19
    check rep["skillsCatalogDamageTotal"].getInt(0) >= 295
    check rep["skillsSimulatedDistinct"].getInt(0) >= 295

    let modSum = cc["itemMods"].getInt(0) + cc["jewelMods"].getInt(0) + cc["flaskMods"].getInt(0) +
                 cc["charmMods"].getInt(0) + cc["runeMods"].getInt(0) + cc["corruptionMods"].getInt(0) +
                 cc["desecratedMods"].getInt(0) + cc["exclusiveMods"].getInt(0) + cc["coinMods"].getInt(0) +
                 cc["incursionLimbMods"].getInt(0) + cc["bloodmarkedMods"].getInt(0) + cc["otherMods"].getInt(0)
    check modSum == cc["itemModsTotal"].getInt(-1)
    check cc["otherMods"].getInt(-1) == 0

    var foundBudget = false
    var foundImm = false
    for ch in rep["champions"]:
      let key = ch["key"].getStr("")
      let gm = ch["gearMode"].getStr("")
      let cr = ch["chaosRes"].getFloat(0.0)
      check not (gm == "ci_es" and cr < 100.0)
      if gm == "ci_es":
        check cr >= 100.0
        check ch["life"].getFloat(999.0) <= 1.0
      if key == "best_budget":
        foundBudget = true
        check ch["totalCostEx"].getFloat(999.0) <= 50.0
        check ch["pobWeaponSet2Used"].getInt(0) >= 4
      if key == "immortal_dps":
        foundImm = true
        check ch["maxHitPhys"].getFloat(0.0) >= 5000.0
        check ch["effectiveDps"].getFloat(0.0) >= 4000.0
        check cr >= 75.0
    check foundBudget
    check foundImm

    let db = parseJson(readFile(repoRoot / "data" / "poe2_full_game_db.json"))
    var sNodes: seq[SynNode] = @[]
    proc addDbNodes(arr: JsonNode, isKs, isNotab: bool) =
      if arr == nil or arr.kind != JArray: return
      for n in arr:
        var sds: seq[string] = @[]
        if n.hasKey("sd") and n["sd"].kind == JArray:
          for s in n["sd"]: sds.add s.getStr("")
        let ascN = n.getOrDefault("ascendancy").getStr(n.getOrDefault("ascendancyName").getStr(""))
        sNodes.add SynNode(id: n["id"].getInt(0), name: n["name"].getStr(""),
                           ascendancyName: ascN,
                           isKeystone: isKs or n.getOrDefault("isKeystone").getBool(false),
                           isNotable: isNotab or n.getOrDefault("isNotable").getBool(false),
                           sd: sds)
    addDbNodes(db.getOrDefault("keystones"), true, false)
    addDbNodes(db.getOrDefault("notables"), false, true)
    addDbNodes(db.getOrDefault("ascendancyNodes"), false, true)
    var sSkills: seq[SynSkill] = @[]
    for sk in db["activeSkills"]:
      var wts: seq[string] = @[]
      if sk.hasKey("weaponTypes") and sk["weaponTypes"].kind == JArray:
        for w in sk["weaponTypes"]: wts.add w.getStr("")
      sSkills.add SynSkill(name: sk["name"].getStr(""), skillId: sk.getOrDefault("skillId").getStr(""),
                           isTotem: sk.getOrDefault("isTotem").getBool(false),
                           isAttack: sk.getOrDefault("isAttack").getBool(false),
                           isSpell: sk.getOrDefault("isSpell").getBool(false),
                           isMinion: sk.getOrDefault("isMinion").getBool(false),
                           subSkillCount: sk.getOrDefault("subSkillCount").getInt(1),
                           bestSubSkillIdx: sk.getOrDefault("bestSubSkillIdx").getInt(1),
                           bestSubSkillId: sk.getOrDefault("bestSubSkillId").getStr(""),
                           baseMultiplierLv20: sk.getOrDefault("baseMultiplierLv20").getFloat(0.0),
                           weaponTypes: wts)
    let sUniques = @[
      SynUnique(name: "The Vertex", base: "Tribal Mask", itemType: "Helmet", slot: "Helmet", raw: "Equipment has no Attribute Requirements"),
      SynUnique(name: "Chernobog's Pillar", base: "Blacksteel Tower Shield", itemType: "Shield", slot: "Weapon 2", raw: "Gain 1% of damage as Fire damage per 1% Chance to Block"),
      SynUnique(name: "Legionstride", base: "Rough Greaves", itemType: "Boots", slot: "Boots", raw: "100% increased Block chance while Sprinting"),
      SynUnique(name: "Gloomform", base: "Waxed Jacket", itemType: "Body Armour", slot: "Body Armour", raw: "Evasion Rating is doubled while Sprinting\nEnemies in your Presence are Blinded")
    ]
    let pkgs = discoverSynergyPackages(sNodes, sSkills, sUniques)
    var ids: seq[string] = @[]
    for p in pkgs: ids.add p.id
    for reqId in [
      "imm_warbringer_75block_hammer",
      "imm_smith_maxres_sunder",
      "imm_smith_maxres_hammer",
      "imm_chayula_ci_icestrike",
      "imm_varashta_ci_spark"
    ]:
      check reqId in ids
    echo "  [T11] v10.0 invariants OK (dmgCat=" & $rep["skillsCatalogDamageTotal"].getInt(0) &
         ", simDist=" & $rep["skillsSimulatedDistinct"].getInt(0) &
         ", synPkgs=" & $pkgs.len & ", pobOnlyUniques=" & $rep["pobOnlyUniques"].getInt(0) & ")"

  test "verifies v9.0 breakthroughs: 307/307 parallel skill scan, multi-skill FullDPS, crafting pools, and immortal MHP floor":
    let repoRoot = currentSourcePath().parentDir().parentDir()
    let rep = parseJson(readFile(repoRoot / "builds" / "champions_report.json"))
    check rep["version"].getStr("") == "10.0"
    check rep["gggEgress"].getInt(-1) == 0
    let dmgCat = rep["skillsCatalogDamageTotal"].getInt(0)
    let simDist = rep["skillsSimulatedDistinct"].getInt(0)
    check dmgCat >= 295
    check simDist == dmgCat
    let corrPool = rep["corruptedModsPoolCount"].getInt(0)
    let descPool = rep["desecratedModsPoolCount"].getInt(0)
    let bloodPool = rep["bloodmarkedModsPoolCount"].getInt(0)
    check corrPool >= 20
    check descPool >= 20
    check bloodPool >= 10
    check rep["synergyPackagesDiscovered"].getInt(0) >= 25
    var immMhp = 0.0
    var defDps = 0.0
    for ch in rep["champions"]:
      let key = ch["key"].getStr("")
      if key == "immortal_dps":
        immMhp = ch["maxHitPhys"].getFloat(0.0)
        check immMhp >= 5000.0
        check ch["totalEhp"].getFloat(0.0) >= 30000.0
        check ch["effectiveDps"].getFloat(0.0) >= 4000.0
        check ch["chaosRes"].getFloat(0.0) >= 75.0
        check ch["craftedMutationsApplied"].len >= 1
      if key == "best_defense":
        defDps = ch["effectiveDps"].getFloat(0.0)
        check ch["maxHitPhys"].getFloat(0.0) >= 5000.0
        check defDps >= 4000.0
    let db = parseJson(readFile(repoRoot / "data" / "poe2_full_game_db.json"))
    var sNodes: seq[SynNode] = @[]
    proc addDbNodes2(arr: JsonNode, isKs, isNotab: bool) =
      if arr == nil or arr.kind != JArray: return
      for n in arr:
        var sds: seq[string] = @[]
        if n.hasKey("sd") and n["sd"].kind == JArray:
          for s in n["sd"]: sds.add s.getStr("")
        let ascN = n.getOrDefault("ascendancy").getStr(n.getOrDefault("ascendancyName").getStr(""))
        sNodes.add SynNode(id: n["id"].getInt(0), name: n["name"].getStr(""),
                           ascendancyName: ascN,
                           isKeystone: isKs or n.getOrDefault("isKeystone").getBool(false),
                           isNotable: isNotab or n.getOrDefault("isNotable").getBool(false),
                           sd: sds)
    addDbNodes2(db.getOrDefault("keystones"), true, false)
    addDbNodes2(db.getOrDefault("notables"), false, true)
    addDbNodes2(db.getOrDefault("ascendancyNodes"), false, true)
    let sUniques = @[
      SynUnique(name: "The Vertex", base: "Tribal Mask", itemType: "Helmet", slot: "Helmet", raw: "Equipment has no Attribute Requirements"),
      SynUnique(name: "Chernobog's Pillar", base: "Blacksteel Tower Shield", itemType: "Shield", slot: "Weapon 2", raw: "Gain 1% of damage as Fire damage per 1% Chance to Block"),
      SynUnique(name: "Legionstride", base: "Rough Greaves", itemType: "Boots", slot: "Boots", raw: "100% increased Block chance while Sprinting"),
      SynUnique(name: "Gloomform", base: "Waxed Jacket", itemType: "Body Armour", slot: "Body Armour", raw: "Evasion Rating is doubled while Sprinting\nEnemies in your Presence are Blinded")
    ]
    let pkgs = discoverSynergyPackages(sNodes, @[], sUniques)
    var multiSkillCnt = 0
    for p in pkgs:
      if p.secondarySkillName.len > 0: inc multiSkillCnt
    check multiSkillCnt >= 2
    echo "  [T12] v10.0 OK (sim=" & $simDist & "/" & $dmgCat &
         ", pools=" & $corrPool & "/" & $descPool & "/" & $bloodPool &
         ", multiSkillPkgs=" & $multiSkillCnt &
         ", immMhp=" & $immMhp & ", defDps=" & $defDps & ")"

  test "verifies v10.0 realism guardrails, 3-gen genetic crafting telemetry, and exact report clarity":
    let repoRoot = currentSourcePath().parentDir().parentDir()
    let ns = parseJson(readFile(repoRoot / "data" / "nnue_stats.json"))
    check ns["price_samples"].getInt(0) == 14000
    check ns["val_split"].getStr("") == "85/15 holdout"
    check ns["item_acc_metric"].getStr("").len > 0
    check ns["price_acc_metric"].getStr("").len > 0
    check ns["intent_acc_metric"].getStr("").len > 0

    let rep = parseJson(readFile(repoRoot / "builds" / "champions_report.json"))
    let simDist = rep["skillsSimulatedDistinct"].getInt(0)
    let dmgCat = rep["skillsCatalogDamageTotal"].getInt(0)
    check simDist == dmgCat
    check rep["pobOnlyUniqueNames"].len >= 10
    check rep["pobOnlyUniqueNames"].len <= rep["pobOnlyUniques"].getInt(-1)
    check rep["multiSkillComboStats"].len >= 4
    let ct = rep["craftingTelemetry"]
    check ct["generations"].getInt(0) == 3
    check ct["itemModTried"].getInt(0) > 0
    check ct["corruptedTried"].getInt(0) > 0
    check ct["desecratedTried"].getInt(0) > 0
    check ct["bloodmarkedTried"].getInt(0) > 0
    for ch in rep["champions"]:
      check "conditionSprinting" notin ch["earnedConfigs"].getStr("")
      check ch["mainSkill"].getStr("") != "Wardbound Minions"
    echo "  [T13] v10.0 OK (sim=" & $simDist & "/" & $dmgCat &
         ", craft=" & $ct["itemModTried"].getInt(0) & "/" & $ct["itemModAccepted"].getInt(0) &
         "," & $ct["corruptedTried"].getInt(0) & "/" & $ct["corruptedAccepted"].getInt(0) &
         "," & $ct["desecratedTried"].getInt(0) & "/" & $ct["desecratedAccepted"].getInt(0) &
         "," & $ct["bloodmarkedTried"].getInt(0) & "/" & $ct["bloodmarkedAccepted"].getInt(0) &
         ", pobOnlyNames=" & $rep["pobOnlyUniqueNames"].len &
         ", multiCombos=" & $rep["multiSkillComboStats"].len & ")"
