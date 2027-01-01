## Ligação da mini IA no loop de busca (montadora etapa16).
## O arquivo MAP-Elites avançar mede a busca, não a eficácia do regime
## sugerido, nem DPS real conferido no PoB. O orçamento não é alterado.
import std/[osproc, os, times, monotimes, json, math, locks, strutils]
import mini_ia
export mini_ia

const LogObservacoesBusca* = "mini_ia.observations.jsonl"
const MaxLogBytes = 16 * 1024 * 1024
var logLock: Lock
initLock(logLock)

type EstadoLoopBusca* = object
  ia*: MiniIaPoe2
  recordeArquivo*: int      ## células+substituições já vistos
  rodadasSemMelhora*: int
  segundosUltimaRodada*: float
  caminhoObservacoes: string
  celulasAnteriores, substituicoesAnteriores: int
  pendente: bool
  medidasPendentes: MedidasBusca
  ajustePendente: AjusteBusca
  iniciou: MonoTime

proc somaValida(celulas, substituicoes: int): bool =
  celulas >= 0 and substituicoes >= 0 and celulas <= high(int) - substituicoes

proc novoEstadoLoopBusca*(celulasIniciais = 0,
                          substituicoesIniciais = 0,
                          caminhoLog = LogObservacoesBusca): EstadoLoopBusca =
  ## O legado rotulava sugestões não aplicadas: não carregar nem sobrescrever.
  result.ia = miniIaPadrao()
  result.ia.caminhoLog = ""
  if somaValida(celulasIniciais, substituicoesIniciais):
    result.celulasAnteriores = celulasIniciais
    result.substituicoesAnteriores = substituicoesIniciais
    result.recordeArquivo = celulasIniciais + substituicoesIniciais
  result.caminhoObservacoes = if caminhoLog.toLowerAscii.endsWith(".log"):
                               changeFileExt(caminhoLog, "observations.jsonl")
                             else: caminhoLog

proc iniciarRodada*(e: var EstadoLoopBusca, recordeDpsPred: float,
                    segundosPorRodada: float,
                    candidatosVivos: int): AjusteBusca =
  e.medidasPendentes = MedidasBusca(
    recordeDps: recordeDpsPred,
    segundosPorRodada: segundosPorRodada,
    rodadasSemMelhora: e.rodadasSemMelhora,
    candidatosVivos: candidatosVivos,
    nucleos: countProcessors())
  result = ajustar(e.ia, e.medidasPendentes)
  e.ajustePendente = result
  e.iniciou = getMonoTime()
  e.pendente = true

proc numeroValido(value: float): JsonNode =
  if value.classify in {fcNan, fcInf, fcNegInf} or value < 0: newJNull()
  else: %value

proc appendObservation(path, line: string) =
  if path.len == 0: return
  try:
    withLock logLock:
      if symlinkExists(path) or dirExists(path): return
      let size = if fileExists(path): getFileSize(path) else: 0
      if size > MaxLogBytes - line.len: return
      let parent = path.parentDir
      if parent.len > 0 and not dirExists(parent): createDir(parent)
      var f: File
      if open(f, path, fmAppend):
        defer: f.close()
        f.write(line)
  except CatchableError:
    discard

proc concluirRodada*(e: var EstadoLoopBusca, celulasPreenchidas: int,
                     substituicoes: int, conjuntosJulgados = -1,
                     julgamentosEsqueleto = -1): bool =
  ## Uma observação por lote realmente iniciado. Repetição sem início
  ## não produz amostra artificial. Contadores regredidos não são evidência.
  if not e.pendente: return false
  e.pendente = false
  e.segundosUltimaRodada = float((getMonoTime() - e.iniciou).inNanoseconds) / 1e9
  let valid = somaValida(celulasPreenchidas, substituicoes) and
    celulasPreenchidas >= e.celulasAnteriores and substituicoes >= e.substituicoesAnteriores
  let deltaCells = if valid: %(celulasPreenchidas - e.celulasAnteriores)
                   else: newJNull()
  let deltaReplacements = if valid: %(substituicoes - e.substituicoesAnteriores)
                          else: newJNull()
  result = valid and (celulasPreenchidas > e.celulasAnteriores or
                     substituicoes > e.substituicoesAnteriores)
  let m = e.medidasPendentes
  let a = e.ajustePendente
  let avancou = if valid: %result else: newJNull()
  let observation = %*{
    "schema": 1, "project": "poe2-stockfish-ai", "event": "archive_batch_observation",
    "ts": epochTime(), "dps_pred_before": numeroValido(m.recordeDps),
    "prior_batch_seconds": numeroValido(m.segundosPorRodada),
    "batch_duration_ms": numeroValido(e.segundosUltimaRodada * 1000.0),
    "prior_stagnant_batches": m.rodadasSemMelhora,
    "cpu_count": m.nucleos, "archive_cells_before": e.celulasAnteriores,
    "archive_replacements_before": e.substituicoesAnteriores,
    "archive_cells_after": celulasPreenchidas, "archive_replacements_after": substituicoes,
    "counts_valid": valid, "new_cells": deltaCells, "replacements": deltaReplacements,
    "archive_advanced": avancou,
    "evaluated_sets": (if conjuntosJulgados >= 0: %conjuntosJulgados else: newJNull()),
    "evaluated_skeletons": (if julgamentosEsqueleto >= 0: %julgamentosEsqueleto else: newJNull()),
    "suggested": $a.regime, "suggested_workers": a.workers,
    "suggested_iterations": a.iteracoes, "suggested_promotions": a.candidatosPromovidos,
    "suggested_generations": a.geracoesGeneticas,
    "action_applied": false, "reward": newJNull()
  }
  appendObservation(e.caminhoObservacoes, $observation & "\n")
  if valid:
    e.celulasAnteriores = celulasPreenchidas
    e.substituicoesAnteriores = substituicoes
    e.recordeArquivo = celulasPreenchidas + substituicoes
    if result: e.rodadasSemMelhora = 0
    elif e.rodadasSemMelhora < high(int): inc e.rodadasSemMelhora
