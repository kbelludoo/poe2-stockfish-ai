## Standalone verification suite for poe2-stockfish-ai (zero deps, zero Python, 0% GPU).
import std/[unittest, os, osproc, json, strutils]
import ../src/[poe2_ai_advisor, pob_build_xml]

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
    check rep["champions"].len == 5
    for ch in rep["champions"]:
      check ch["valid"].getBool(false)
      check ch["treeConnected"].getBool(false)
      check ch["activeSupportsPoB"].len == 5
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
      check decodePobExportCode(code) == xml

  test "keeps published study and champion artifacts free of absolute paths or literal escapes":
    let repoRoot = currentSourcePath().parentDir().parentDir()
    for rel in [
      "data" / "build_study.json",
      "builds" / "champions_report.json",
      "builds" / "ESTUDO_BUILDS.md",
      "builds" / "EXPLICACAO_BUILDS.md"
    ]:
      let txt = readFile(repoRoot / rel)
      let low = txt.toLowerAscii()
      check ("c:" & "\\users\\") notin low
      check ("c:" & "/users/") notin low
      check ("d:" & "\\projetos\\") notin low
      check ("d:" & "/projetos/") notin low
      if rel.endsWith(".md"):
        check "\\n" notin txt
