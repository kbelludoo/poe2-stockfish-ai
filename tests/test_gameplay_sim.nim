## Testes automatizados do Simulador de Gameplay Real PoE 2 (Nim 2.4+, --mm:orc, zero deps).
import std/[unittest, os, json, strutils, math, monotimes, times, algorithm]
import ../src/[gameplay_sim, pob_build_xml]

proc hasGap(res: GameplaySimResult, code: string): bool =
  for g in res.gaps:
    if g.code == code: return true
  false

proc baseProfile(name, skill: string): GameplayProfile =
  result = GameplayProfile(
    name: name,
    sourcePath: "synthetic/" & name,
    className: "Witch",
    ascName: "Infernalist",
    mainSkill: skill,
    dpsSource: "player",
    pobDps: 25000.0,
    averageHit: 12500.0,
    speed: 2.0,
    castTime: 0.5,
    mana: 1200.0,
    manaUnreserved: 1200.0,
    manaCost: 25.0,
    manaRegen: 120.0,
    spirit: 200.0,
    spiritUnreserved: 40.0,
    life: 2500.0,
    es: 3000.0,
    fireRes: 75.0,
    coldRes: 75.0,
    lightRes: 75.0,
    chaosRes: 75.0,
    maxHitPhys: 6000.0,
    maxHitFire: 22000.0,
    maxHitCold: 22000.0,
    maxHitLight: 22000.0,
    maxHitChaos: 18000.0,
    lifeRegen: 80.0,
    esRecharge: 900.0,
    esRechargeDelay: 3.0,
    moveSpeedMod: 0.30,
    valid: true,
    treeConnected: true
  )
  classifyProfileFlags(result)

suite "gameplay_sim physical fidelity suite":
  test "Paper EHP Block Trap vs high raw Max Hit Physical":
    var blockTrap = baseProfile("block_trap", "Spark")
    blockTrap.pobDps = 6000.0
    blockTrap.averageHit = 3000.0
    blockTrap.life = 1700.0
    blockTrap.es = 0.0
    blockTrap.blockChance = 50.0
    blockTrap.maxHitPhys = 2400.0
    blockTrap.maxHitFire = 9000.0
    blockTrap.maxHitCold = 9000.0
    blockTrap.maxHitLight = 9000.0
    blockTrap.maxHitChaos = 7000.0
    let rTrap = simulateGameplay(blockTrap, seed = 42'u64, runs = 200)
    check rTrap.oneShotPct > 10.0
    check hasGap(rTrap, "PAPER_EHP_BLOCK_TRAP") or hasGap(rTrap, "ONE_SHOT_PHYS")

    var solid = baseProfile("solid_pool", "Spark")
    solid.pobDps = 6000.0
    solid.averageHit = 3000.0
    solid.life = 2500.0
    solid.es = 3000.0
    solid.blockChance = 0.0
    solid.maxHitPhys = 6200.0
    solid.lifeRegen = 280.0
    solid.esRechargeDelay = 1.6
    let rSolid = simulateGameplay(solid, seed = 42'u64, runs = 200)
    check rSolid.oneShotPct == 0.0
    check rSolid.bossSurvivalPct >= 85.0
    check rSolid.bossSurvivalPct > rTrap.bossSurvivalPct

  test "OOM Trap drastically lowers fidelity and real DPS":
    var oom = baseProfile("oom_spark", "Spark")
    oom.mana = 700.0
    oom.manaUnreserved = 700.0
    oom.manaCost = 90.0
    oom.speed = 3.0
    oom.manaRegen = 30.0
    let rOom = simulateGameplay(oom, seed = 7'u64, runs = 200)
    check rOom.oomBossPct > 25.0
    check rOom.pobFidelityPct < 75.0
    check hasGap(rOom, "OOM_RISK")

    var sustained = oom
    sustained.manaRegen = 320.0
    let rSus = simulateGameplay(sustained, seed = 7'u64, runs = 200)
    check rSus.oomBossPct == 0.0
    check rSus.realBossDps > rOom.realBossDps * 1.5

  test "Cooldown DPS Mirage flags Hammer of the Gods":
    var hotg = baseProfile("hotg", "Hammer of the Gods")
    hotg.pobDps = 380000.0
    hotg.averageHit = 380000.0
    hotg.speed = 0.8
    hotg.cooldown = 16.0
    hotg.cooldownOrigin = "PoB2"
    classifyProfileFlags(hotg)
    let r = simulateGameplay(hotg, seed = 11'u64, runs = 200)
    check hasGap(r, "COOLDOWN_DPS_MIRAGE")
    check r.realBossDps < hotg.pobDps * 0.20

  test "Corpse starvation vs self-sustaining minions during dodge roll":
    var unearth = baseProfile("unearth_bare", "Unearth")
    unearth.dpsSource = "minion"
    unearth.pobDps = 80000.0
    unearth.auxSkills = @["Grim Feast", "Pain Offering"]
    classifyProfileFlags(unearth)
    let rUn = simulateGameplay(unearth, seed = 19'u64, runs = 200)
    check hasGap(rUn, "CORPSE_ARENA_STARVATION")

    var arsonist = baseProfile("arsonist_ok", "Skeletal Arsonist")
    arsonist.dpsSource = "minion"
    arsonist.pobDps = 80000.0
    arsonist.auxSkills = @["Grim Feast", "Pain Offering"]
    classifyProfileFlags(arsonist)
    let rAr = simulateGameplay(arsonist, seed = 19'u64, runs = 200)
    check not hasGap(rAr, "CORPSE_ARENA_STARVATION")
    check rAr.pobFidelityPct >= 85.0
    check rAr.pobFidelityPct > rUn.pobFidelityPct

  test "Determinism and P1 latency budget (<= 25 ms mean per 200-run sim)":
    let p = baseProfile("perf_check", "Skeletal Arsonist")
    let a = simulateGameplay(p, seed = 2026'u64, runs = 200)
    let b = simulateGameplay(p, seed = 2026'u64, runs = 200)
    check a.realBossDps == b.realBossDps
    check a.bossSurvivalPct == b.bossSurvivalPct
    check a.oneShotPct == b.oneShotPct

    var durs: seq[float]
    for _ in 0 ..< 10:
      let t0 = getMonoTime()
      discard simulateGameplay(p, seed = 2026'u64, runs = 200)
      durs.add(float((getMonoTime() - t0).inMicroseconds) / 1000.0)
    durs.sort()
    var sum = 0.0
    for d in durs: sum += d
    let meanMs = sum / float(durs.len)
    echo "    [METRIC] sim_200_ms mean=", round(meanMs * 100) / 100, " p99=", round(durs[durs.len - 1] * 100) / 100, " max=", round(durs[durs.len - 1] * 100) / 100
    check meanMs <= 25.0

  test "Handles missing Client.txt gracefully":
    let s = readClientLogTelemetry(getTempDir() / "nonexistent_poe2_client_log.txt")
    check not s.found
    check s.zonesVisited == 0

  test "Generated champion artifacts round-trip cleanly with <=6 rare mods and zero path leaks":
    let repoRoot = currentSourcePath().parentDir().parentDir()
    let xmlPath = repoRoot / "builds" / "gameplay_real_champion.xml"
    let codePath = repoRoot / "builds" / "gameplay_real_champion.pob.txt"
    let auditPath = repoRoot / "builds" / "gameplay_audit.json"
    let mdPath = repoRoot / "builds" / "RELATORIO_GAMEPLAY_REAL.md"
    let readmePath = repoRoot / "README.md"
    check fileExists(xmlPath)
    check fileExists(codePath)
    check fileExists(auditPath)
    check fileExists(mdPath)

    let xml = readFile(xmlPath)
    let code = readFile(codePath).strip()
    check isPobXml(xml)
    if code.len > 0:
      check isPobXml(decodePobExportCode(code))

    # Invariante real do PoE 2: todo item raro tem no maximo 6 mods explicitos
    var pos = 0
    while true:
      let s = xml.find("<Item id=\"", pos)
      if s < 0: break
      let e = xml.find("</Item>", s)
      if e < 0: break
      let blk = xml[s ..< e]
      if "Rarity: RARE" in blk:
        let ls = blk.split('\n')
        var impIdx = -1
        var impCnt = 0
        for idx, ln in ls:
          let st = ln.strip()
          if st.startsWith("Implicits:"):
            impIdx = idx
            impCnt = parseInt(st[10 .. ^1].strip())
            break
        if impIdx >= 0:
          var expCnt = 0
          for idx in (impIdx + 1 + impCnt) ..< ls.len:
            let st = ls[idx].strip()
            if st.len > 0 and not st.startsWith("{rune}") and st != "Corrupted":
              inc expCnt
          check expCnt <= 6
      pos = e + 7

    for fp in [xmlPath, codePath, auditPath, mdPath, readmePath]:
      let norm = readFile(fp).toLowerAscii().replace('\\', '/')
      check "c:/users/" notin norm
      check "d:/projetos/" notin norm
      check "e:/steamlibrary/" notin norm

    let aj = parseJson(readFile(auditPath))
    check aj["gggEgress"].getInt(-1) == 0
    check aj.hasKey("champion")
    let g = aj["champion"]["gameplay"]
    check g["oneShotPct"].getFloat(100.0) <= 5.0
    check g["oomBossPct"].getFloat(100.0) <= 5.0
    check g["bossSurvivalPct"].getFloat(0.0) >= 95.0
    check g["gameplayEaseScore"].getFloat(0.0) >= 80.0
    check aj["champion"]["pob"]["maxHitPhys"].getFloat(0.0) >= 4800.0

  test "AI-created from-scratch gameplay_real build passes all legal and real-combat invariants":
    let repoRoot = currentSourcePath().parentDir().parentDir()
    let xmlPath = repoRoot / "builds" / "ai_created_gameplay_build.xml"
    let codePath = repoRoot / "builds" / "ai_created_gameplay_build.pob.txt"
    let repPath = repoRoot / "builds" / "ai_created_gameplay_report.json"
    let mdPath = repoRoot / "builds" / "AI_CREATED_BUILD.md"
    let readmePath = repoRoot / "README.md"
    check fileExists(xmlPath)
    check fileExists(codePath)
    check fileExists(repPath)
    check fileExists(mdPath)

    let xml = readFile(xmlPath)
    let code = readFile(codePath).strip()
    check isPobXml(xml)
    check code.len > 100
    check isPobXml(decodePobExportCode(code))

    # Todos os raros estritamente <= 6 mods explicitos (ignorando {rune} e marcador Corrupted)
    var pos = 0
    while true:
      let s = xml.find("<Item id=\"", pos)
      if s < 0: break
      let e = xml.find("</Item>", s)
      if e < 0: break
      let blk = xml[s ..< e]
      if "Rarity: RARE" in blk:
        let ls = blk.split('\n')
        var impIdx = -1
        var impCnt = 0
        for idx, ln in ls:
          let st = ln.strip()
          if st.startsWith("Implicits:"):
            impIdx = idx
            impCnt = parseInt(st[10 .. ^1].strip())
            break
        if impIdx >= 0:
          var expCnt = 0
          for idx in (impIdx + 1 + impCnt) ..< ls.len:
            let st = ls[idx].strip()
            if st.len > 0 and not st.startsWith("{rune}") and st != "Corrupted":
              inc expCnt
          check expCnt <= 6
      pos = e + 7

    for fp in [xmlPath, codePath, repPath, mdPath, readmePath]:
      let norm = readFile(fp).toLowerAscii().replace('\\', '/')
      check "c:/users/" notin norm
      check "d:/projetos/" notin norm
      check "e:/steamlibrary/" notin norm

    let rep = parseJson(readFile(repPath))
    check rep["loadedReadyBuilds"].getBool(true) == false
    check rep["gggEgress"].getInt(-1) == 0
    let ch = rep["champion"]
    check ch["valid"].getBool(false)
    check ch["treeConnected"].getBool(false)
    check ch["activeSupports"].len == 5
    check ch["anointCostEx"].getFloat(999.0) <= 150.0
    check ch["rareExplicitsMax"].getInt(99) <= 6
    check ch["pob"]["spiritUnreserved"].getFloat(-1.0) >= 0.0
    check ch["pob"]["maxHitPhys"].getFloat(0.0) >= 4800.0
    let gp = ch["gameplay"]
    check gp["oneShotPct"].getFloat(100.0) <= 5.0
    check gp["oomBossPct"].getFloat(100.0) <= 5.0
    check gp["bossSurvivalPct"].getFloat(0.0) >= 95.0
    check gp["pobFidelityPct"].getFloat(0.0) >= 75.0
    check gp["gameplayEaseScore"].getFloat(0.0) >= 80.0
    check gp["bossTtkSec"].getFloat(999.0) <= 60.0
    check gp["mapClearSec"].getFloat(999.0) <= 95.0
    check ch["mainSkillCount"].getInt(0) >= 6

  test "Zero-respec leveling 0->40 checkpoints pass real PoE2 campaign constraints":
    let repoRoot = currentSourcePath().parentDir().parentDir()
    let repPath = repoRoot / "builds" / "leveling_0_40_report.json"
    let mdPath = repoRoot / "builds" / "BUILD_LEVELING_0_40.md"
    let readmePath = repoRoot / "README.md"
    check fileExists(repPath)
    check fileExists(mdPath)

    let rep = parseJson(readFile(repPath))
    check rep["loadedReadyBuilds"].getBool(true) == false
    check rep["gggEgress"].getInt(-1) == 0
    check rep["simRuns"].getInt(0) == 100
    check rep["classesTested"].getInt(0) == 10
    check rep["ascendanciesTested"].getInt(0) == 27
    check rep["champion"]["monotonicZeroRespec"].getBool(false)
    check rep["champion"]["allHardGatesPass"].getBool(false)
    for ar in rep["archetypesRanking"]:
      check ar["lv40Dps"].getFloat(0.0) > 0.0
    let stages = rep["stages"]
    check stages.len == 4

    var prevNodeSet: seq[int] = @[]
    let lvls = [10, 20, 30, 40]
    let maxExps = [4, 4, 5, 5]
    let maxGemLvs = [4, 6, 8, 10]
    for i, lv in lvls:
      let xmlPath = repoRoot / "builds" / ("leveling_0_40_lv" & $lv & ".xml")
      let codePath = repoRoot / "builds" / ("leveling_0_40_lv" & $lv & ".pob.txt")
      check fileExists(xmlPath)
      check fileExists(codePath)
      let xml = readFile(xmlPath)
      let code = readFile(codePath).strip()
      check isPobXml(xml)
      check code.len > 100
      check isPobXml(decodePobExportCode(code))

      for fp in [xmlPath, codePath]:
        let norm = readFile(fp).toLowerAscii().replace('\\', '/')
        check "c:/users/" notin norm
        check "d:/projetos/" notin norm
        check "e:/steamlibrary/" notin norm

      # Verifica subconjunto monotonico de nos direto do XML (0 respec!)
      let parsed = parseBuildDataXml(xml)
      var curNodes: seq[int] = @[]
      for nv in parsed["treeSpecs"][0]["nodes"]:
        curNodes.add(nv.getInt(0))
      for pn in prevNodeSet:
        check pn in curNodes
      prevNodeSet = curNodes

      # Verifica TODOS os <Gem ...> com quality="0" exato e level <= maxGemLvs[i]
      var gemCount = 0
      var gPos = 0
      while true:
        let gs = xml.find("<Gem ", gPos)
        if gs < 0: break
        let ge = xml.find(">", gs)
        if ge < 0: break
        let gtag = xml[gs .. ge]
        inc gemCount
        let qIdx = gtag.find("quality=\"")
        check qIdx >= 0
        if qIdx >= 0:
          let qEnd = gtag.find("\"", qIdx + 9)
          check qEnd > qIdx + 9
          check gtag[qIdx + 9 ..< qEnd] == "0"
        let lIdx = gtag.find("level=\"")
        check lIdx >= 0
        if lIdx >= 0:
          let lEnd = gtag.find("\"", lIdx + 7)
          check lEnd > lIdx + 7
          check parseInt(gtag[lIdx + 7 ..< lEnd]) <= maxGemLvs[i]
        gPos = ge + 1
      check gemCount >= 1

      # Verifica ilvl <= stageLevel e <= maxExp explicits
      var pos = 0
      while true:
        let s = xml.find("<Item id=\"", pos)
        if s < 0: break
        let e = xml.find("</Item>", s)
        if e < 0: break
        let blk = xml[s ..< e]
        if "Rarity: RARE" in blk:
          let ls = blk.split('\n')
          var impIdx = -1; var impCnt = 0
          for idx, ln in ls:
            let st = ln.strip()
            if st.startsWith("Item Level:"):
              let ilv = parseInt(st[11 .. ^1].strip())
              check ilv <= lv
            elif st.startsWith("Implicits:"):
              impIdx = idx
              impCnt = parseInt(st[10 .. ^1].strip())
          if impIdx >= 0:
            var expCnt = 0
            for idx in (impIdx + 1 + impCnt) ..< ls.len:
              let st = ls[idx].strip()
              if st.len > 0 and not st.startsWith("{rune}") and st != "Corrupted":
                inc expCnt
            check expCnt <= maxExps[i]
        pos = e + 7

      let st = stages[i]
      check st["stageLevel"].getInt(0) == lv
      check st["gemLevel"].getInt(99) <= maxGemLvs[i]
      check st["gemQuality"].getInt(99) == 0
      check st["mainSkillReqLevel"].getInt(99) <= lv
      check st["maxGemReqLevel"].getInt(99) <= lv
      check st["maxItemBaseReqLevel"].getInt(99) <= lv
      check st["hardGatesPass"].getBool(false) == true
      for sd in st["supportDetails"]:
        check sd["reqLevel"].getInt(99) <= lv
      check st["bossSurvivalPct"].getFloat(0.0) >= 95.0
      check st["oneShotPct"].getFloat(100.0) <= 5.0
      check st["bossTtkSec"].getFloat(999.0) <= 45.0
      check st["oomPct"].getFloat(100.0) <= 10.0

    for fp in [repPath, mdPath, readmePath]:
      let norm = readFile(fp).toLowerAscii().replace('\\', '/')
      check "c:/users/" notin norm
      check "d:/projetos/" notin norm
      check "e:/steamlibrary/" notin norm

  test "Twink speedrun 0->40 covers 10 classes and benchmarks cleanly against Rakin Mobalytics":
    let repoRoot = currentSourcePath().parentDir().parentDir()
    let repPath = repoRoot / "builds" / "leveling_twink_report.json"
    let mdPath = repoRoot / "builds" / "BUILD_LEVELING_TWINK_VS_RAKIN.md"
    let readmePath = repoRoot / "README.md"
    check fileExists(repPath)
    check fileExists(mdPath)

    let rep = parseJson(readFile(repPath))
    check rep["loadedReadyBuilds"].getBool(true) == false
    check rep["gggEgress"].getInt(-1) == 0
    check rep["simRuns"].getInt(0) == 100
    check rep["classesTested"].getInt(0) == 10
    let rakin = rep["rakinReference"]
    check rakin["stages"].len == 4
    for rs in rakin["stages"]:
      check rs["realBossDps"].getFloat(0.0) > 0.0
      check rs["pobDps"].getFloat(0.0) > 0.0
    check rakin["stages"][3]["geyserPulseAvg"].getFloat(0.0) > 0.0
    check rakin["stages"][3]["supports"].len == 4

    let tw = rep["aiTwinkChampion"]
    check tw["allHardGatesPass"].getBool(false)
    check tw["monotonicZeroRespec"].getBool(false)
    check tw["stages"].len == 4

    var prevNodeSet: seq[int] = @[]
    let lvls = [10, 20, 30, 40]
    let maxExps = [4, 4, 5, 5]
    let maxGemLvs = [4, 6, 8, 10]
    for i, lv in lvls:
      let xmlPath = repoRoot / "builds" / ("leveling_twink_lv" & $lv & ".xml")
      let codePath = repoRoot / "builds" / ("leveling_twink_lv" & $lv & ".pob.txt")
      let rakinXml = repoRoot / "builds" / ("leveling_rakin_ref_lv" & $lv & ".xml")
      check fileExists(xmlPath)
      check fileExists(codePath)
      check fileExists(rakinXml)
      let xml = readFile(xmlPath)
      let code = readFile(codePath).strip()
      check isPobXml(xml)
      check isPobXml(readFile(rakinXml))
      check code.len > 100
      check isPobXml(decodePobExportCode(code))

      for fp in [xmlPath, codePath, rakinXml]:
        let norm = readFile(fp).toLowerAscii().replace('\\', '/')
        check "c:/users/" notin norm
        check "d:/projetos/" notin norm
        check "e:/steamlibrary/" notin norm

      let parsed = parseBuildDataXml(xml)
      var curNodes: seq[int] = @[]
      for nv in parsed["treeSpecs"][0]["nodes"]:
        curNodes.add(nv.getInt(0))
      for pn in prevNodeSet:
        check pn in curNodes
      prevNodeSet = curNodes

      var gemCount = 0
      var gPos = 0
      while true:
        let gs = xml.find("<Gem ", gPos)
        if gs < 0: break
        let ge = xml.find(">", gs)
        if ge < 0: break
        let gtag = xml[gs .. ge]
        inc gemCount
        let qIdx = gtag.find("quality=\"")
        check qIdx >= 0
        if qIdx >= 0:
          let qEnd = gtag.find("\"", qIdx + 9)
          check gtag[qIdx + 9 ..< qEnd] == "0"
        let lIdx = gtag.find("level=\"")
        check lIdx >= 0
        if lIdx >= 0:
          let lEnd = gtag.find("\"", lIdx + 7)
          check parseInt(gtag[lIdx + 7 ..< lEnd]) <= maxGemLvs[i]
        gPos = ge + 1
      check gemCount >= 1

      var pos = 0
      while true:
        let s = xml.find("<Item id=\"", pos)
        if s < 0: break
        let e = xml.find("</Item>", s)
        if e < 0: break
        let blk = xml[s ..< e]
        if "Rarity: RARE" in blk:
          let ls = blk.split('\n')
          var impIdx = -1; var impCnt = 0
          for idx, ln in ls:
            let st = ln.strip()
            if st.startsWith("Item Level:"):
              check parseInt(st[11 .. ^1].strip()) <= lv
            elif st.startsWith("Implicits:"):
              impIdx = idx
              impCnt = parseInt(st[10 .. ^1].strip())
          if impIdx >= 0:
            var expCnt = 0
            for idx in (impIdx + 1 + impCnt) ..< ls.len:
              let st = ls[idx].strip()
              if st.len > 0 and not st.startsWith("{rune}") and st != "Corrupted":
                inc expCnt
            check expCnt <= maxExps[i]
        pos = e + 7

      let st = tw["stages"][i]
      check st["maxGemReqLevel"].getInt(99) <= lv
      check st["maxItemBaseReqLevel"].getInt(99) <= lv
      check st["hardGatesPass"].getBool(false)

    for fp in [repPath, mdPath, readmePath]:
      let norm = readFile(fp).toLowerAscii().replace('\\', '/')
      check "c:/users/" notin norm
      check "d:/projetos/" notin norm
      check "e:/steamlibrary/" notin norm
