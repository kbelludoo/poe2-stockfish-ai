## Teste da mini IA da montadora: empacotamento, limites do
## orcamento de busca e aprendizado. Nao roda PoB nem julgadora.
import std/[unittest, os, strutils]
import ../src/mini_ia

suite "mini IA poe2":
  test "empacotamento 5 pesos por byte, ida e volta exata":
    var pesos: seq[int]
    for i in 0 ..< 406: pesos.add((i mod 3) - 1)
    let bytes = empacotarTernario(pesos)
    check bytes.len == 82
    check desempacotarTernario(bytes, 406) == pesos

  test "comeco de busca: regime padrao do programa":
    let ajuste = ajustar(MedidasBusca(recordeDps: 10000,
      segundosPorRodada: 60, rodadasSemMelhora: 0,
      candidatosVivos: 100, nucleos: 8))
    check ajuste.regime == rbPadrao
    check ajuste.iteracoes == 25
    check ajuste.workers <= 4

  test "plato com rodada barata e candidato vivo: aprofunda":
    let ajuste = ajustar(MedidasBusca(recordeDps: 500000,
      segundosPorRodada: 5, rodadasSemMelhora: 10,
      candidatosVivos: 5000, nucleos: 16))
    check ajuste.regime == rbProfunda
    check ajuste.iteracoes > 25
    check ajuste.workers <= 8

  test "limites nunca estouram, mesmo com medida extrema":
    let ajuste = ajustar(MedidasBusca(recordeDps: 1e12,
      segundosPorRodada: 1e6, rodadasSemMelhora: 1000,
      candidatosVivos: 1000000, nucleos: 256))
    check ajuste.workers >= 1 and ajuste.workers <= 8
    check ajuste.iteracoes >= 20 and ajuste.iteracoes <= 120
    check ajuste.candidatosPromovidos >= 4
    check ajuste.candidatosPromovidos <= 16
    check ajuste.geracoesGeneticas >= 1
    check ajuste.geracoesGeneticas <= 5

  test "aprender mantem peso ternario":
    var ia = miniIaPadrao()
    let medidas = MedidasBusca(recordeDps: 500000,
      segundosPorRodada: 5, rodadasSemMelhora: 10,
      candidatosVivos: 5000, nucleos: 16)
    for _ in 1 .. 3:
      ia.aprender(medidas, rbProfunda, true)
    for s in 0 ..< 3:
      for i in 0 ..< 5:
        check ia.pesos[s][i] in [-1, 0, 1]
    check ajustar(ia, medidas).regime == rbProfunda
  test "log persistente: aprender grava, nova instancia retoma":
    let caminho = getTempDir() / "mini-ia-log-poe2-stockfish-ai.log"
    if fileExists(caminho): removeFile(caminho)
    var ia = miniIaComLog(caminho)  # ausente: iniciais, sem crash
    check ia.pesos == miniIaPadrao().pesos
    let medidas = MedidasBusca(recordeDps: 500000, segundosPorRodada: 5, rodadasSemMelhora: 10, candidatosVivos: 5000, nucleos: 16)
    for _ in 1 .. 3:
      ia.aprender(medidas, rbProfunda, true)
    check fileExists(caminho)
    let conteudo = readFile(caminho)
    check "ts=" in conteudo
    check "entradas=" in conteudo
    check "ajuste=" in conteudo
    check "resultado=bom" in conteudo
    check "pesos=" in conteudo
    var retomada = miniIaComLog(caminho)
    check retomada.pesos == ia.pesos
    check $ajustar(retomada, medidas) == $ajustar(ia, medidas)
    writeFile(caminho, "lixo sem pesos validos\\n")
    var corrompida = miniIaComLog(caminho)
    check corrompida.pesos == miniIaPadrao().pesos
    zerarLog(caminho)
    check not fileExists(caminho)
