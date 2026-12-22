## Standalone verification suite for poe2-stockfish-ai (zero deps, zero Python, 0% GPU).
import std/[unittest, os, osproc, json, strutils]
import ../src/[poe2_ai_advisor, pob_build_xml]

suite "poe2-stockfish-ai Standalone Suite":
  test "trains P2NN v2 binary (281096 B) and infers cleanly via poe2_ai_advisor":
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

  test "generates 5 valid PoB2 champions with relative paths and round-trip export codes":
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
              " --out " & quoteShell(tmpOut) &
              " --export-db " & quoteShell(tmpOut / "db.json") &
              " --offline --budget-ex 50 --iters 5"
    let (output, rc) = execCmdEx(cmd)
    if rc != 0: echo output
    check rc == 0

    let repRaw = readFile(tmpOut / "champions_report.json")
    check "C:\\Users\\" notin repRaw
    check "d:\\projetos\\" notin repRaw.toLowerAscii()
    let rep = parseJson(repRaw)
    check rep["gggEgress"].getInt(-1) == 0
    check rep["champions"].len == 5
    for ch in rep["champions"]:
      check ch["valid"].getBool(false)
      check ch["treeConnected"].getBool(false)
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
      check isPobXml(decodePobExportCode(code))
