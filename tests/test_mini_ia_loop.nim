## Integracao mini IA x loop de busca: lote que avanca o arquivo
## grava resultado=bom, lote estagnado grava ruim, pesos retomam.
import std/[unittest, os, strutils]
import ../src/mini_ia_loop

suite "mini IA no loop poe2":
  test "melhorou/estagnou viram bom/ruim no log e retomam":
    let caminho = getTempDir() / "mini-ia-loop-poe2.log"
    if fileExists(caminho): removeFile(caminho)
    var e = novoEstadoLoopBusca(10, 2, caminho)
    discard e.iniciarRodada(500000.0, 5.0, 10)
    check e.concluirRodada(12, 2)        # celulas subiram: bom
    check e.rodadasSemMelhora == 0
    discard e.iniciarRodada(500000.0, 5.0, 12)
    check not e.concluirRodada(12, 2)    # igual: estagnou
    check e.rodadasSemMelhora == 1
    discard e.iniciarRodada(500000.0, 5.0, 12)
    check e.concluirRodada(12, 3)        # substituicao conta
    let conteudo = readFile(caminho)
    check conteudo.count("resultado=bom") == 2
    check conteudo.count("resultado=ruim") == 1
    var retomado = novoEstadoLoopBusca(12, 3, caminho)
    check retomado.ia.pesos == e.ia.pesos
    zerarLog(caminho)
