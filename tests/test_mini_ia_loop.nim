import std/[unittest, os, strutils, json, tempfiles, math]
import ../src/mini_ia_loop

proc rows(path: string): seq[JsonNode] =
  for l in lines(path): result.add parseJson(l)

suite "observações da mini IA no loop poe2":
  test "avanço e estagnação observados, regime não treinado":
    let dir = createTempDir("poe2-observation-", "")
    defer: removeDir(dir)
    let path = dir / LogObservacoesBusca
    let legacy = dir / "mini_ia.log"
    writeFile(legacy,"legacy untouched")
    var e = novoEstadoLoopBusca(10, 2, path)
    discard e.iniciarRodada(500000.0, 0.0, 10)
    check e.concluirRodada(12, 2, 3, 21)
    check e.rodadasSemMelhora == 0
    check e.segundosUltimaRodada >= 0
    discard e.iniciarRodada(500000.0, e.segundosUltimaRodada, 12)
    check not e.concluirRodada(12, 2, 3, 21)
    check e.rodadasSemMelhora == 1
    discard e.iniciarRodada(500000.0, e.segundosUltimaRodada, 12)
    check e.concluirRodada(12, 3, 2, 14)
    let r = rows(path)
    check r.len == 3
    check r[0]["new_cells"].getInt == 2
    check r[1]["archive_advanced"].getBool == false
    check r[2]["replacements"].getInt == 1
    check r[2]["evaluated_sets"].getInt == 2
    check r[2]["evaluated_skeletons"].getInt == 14
    for x in r:
      check x["schema"].getInt == 1
      check x["counts_valid"].getBool
      check x["batch_duration_ms"].getFloat >= 0
      check x["reward"].kind == JNull and not x["action_applied"].getBool
    check e.ia.pesos == miniIaPadrao().pesos
    check readFile(legacy) == "legacy untouched"
    var restarted = novoEstadoLoopBusca(12, 3, legacy)
    discard restarted.iniciarRodada(500000, 0, 12)
    discard restarted.concluirRodada(12, 3)
    check rows(path).len == 4
    check readFile(legacy) == "legacy untouched"
  test "sem início e repetição não fabricam amostra":
    let dir = createTempDir("poe2-observation-", "")
    defer: removeDir(dir)
    let path = dir / LogObservacoesBusca
    var e = novoEstadoLoopBusca(2, 0, path)
    check not e.concluirRodada(2, 0)
    check not fileExists(path)
    discard e.iniciarRodada(1, 0, 2)
    discard e.concluirRodada(2, 0)
    check not e.concluirRodada(2, 0)
    check rows(path).len == 1
  test "contadores inválidos não rotulam":
    let dir = createTempDir("poe2-observation-", "")
    defer: removeDir(dir)
    let path = dir / LogObservacoesBusca
    var e = novoEstadoLoopBusca(10, 1, path)
    discard e.iniciarRodada(NaN, Inf, 10)
    check not e.concluirRodada(9, 2)
    check e.recordeArquivo == 11
    let r = rows(path)[0]
    check not r["counts_valid"].getBool
    check r["archive_advanced"].kind == JNull
    check r["new_cells"].kind == JNull
    check r["dps_pred_before"].kind == JNull
    check r["prior_batch_seconds"].kind == JNull
    check r["reward"].kind == JNull
  test "limite e symlink não impedem conclusão":
    let dir = createTempDir("poe2-observation-", "")
    defer: removeDir(dir)
    let path = dir / LogObservacoesBusca
    writeFile(path,repeat("x",16*1024*1024))
    var e = novoEstadoLoopBusca(0, 0, path)
    discard e.iniciarRodada(1, 0, 0)
    check e.concluirRodada(1, 0)
    check getFileSize(path) == 16*1024*1024
    when defined(posix):
      removeFile(path)
      let target = dir / "target"
      writeFile(target,"untouched")
      createSymlink(target,path)
      discard e.iniciarRodada(1, 0, 1)
      check e.concluirRodada(2, 0)
      check readFile(target) == "untouched"
