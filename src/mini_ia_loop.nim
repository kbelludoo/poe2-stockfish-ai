## Ligacao da mini IA no loop de busca (montadora etapa16).
##
## Sinal real por lote (rodada): o arquivo MAP-Elites avancou?
## `celulasPreenchidas + substituicoes` e monotonico; se subiu no
## lote, a rodada melhorou o recorde do arquivo (resultado=bom);
## se ficou igual, estagnou (resultado=ruim). E o sinal que o
## proprio loop ja mede -- nao e DPS do PoB: `recordeDps` aqui e o
## maior dpsPred (previsto pela julgadora) entre as celulas, so
## como medida de entrada, nunca como veredito de build.
##
## Limite honesto: nesta fatia a mini IA observa e aprende (grava
## mini_ia.log em producao e retoma pesos ao reiniciar), mas o
## ajuste sugerido NAO muda lote/workers da montadora -- aplicar o
## orcamento mexeria no comportamento da busca e fica para fatia
## separada, com comparacao antes/depois. Montadora, julgadora e
## PoB intactos: so este adaptador e 4 pontos de chamada no loop.

import std/osproc
import mini_ia
export mini_ia

type EstadoLoopBusca* = object
  ia*: MiniIaPoe2
  recordeArquivo*: int      ## celulas+substituicoes ja vistos
  rodadasSemMelhora*: int
  pendente: bool
  medidasPendentes: MedidasBusca
  regimePendente: RegimeBusca

proc novoEstadoLoopBusca*(celulasIniciais = 0,
                          substituicoesIniciais = 0,
                          caminhoLog = "mini_ia.log"): EstadoLoopBusca =
  ## Abre retomando pesos do log; o recorde inicial e o estado do
  ## arquivo ao entrar no loop (populacao inicial nao conta como
  ## melhora da primeira rodada).
  result.ia = miniIaComLog(caminhoLog)
  result.recordeArquivo = celulasIniciais + substituicoesIniciais

proc iniciarRodada*(e: var EstadoLoopBusca, recordeDpsPred: float,
                    segundosPorRodada: float,
                    candidatosVivos: int): AjusteBusca =
  ## Comeco do lote: mede, sugere regime (ainda nao aplicado) e
  ## guarda o regime para aprender com o resultado do lote.
  e.medidasPendentes = MedidasBusca(
    recordeDps: recordeDpsPred,
    segundosPorRodada: segundosPorRodada,
    rodadasSemMelhora: e.rodadasSemMelhora,
    candidatosVivos: candidatosVivos,
    nucleos: countProcessors())
  result = ajustar(e.ia, e.medidasPendentes)
  e.regimePendente = result.regime
  e.pendente = true

proc concluirRodada*(e: var EstadoLoopBusca, celulasPreenchidas: int,
                     substituicoes: int): bool =
  ## Fim do lote: arquivo avancou = bom, igual = estagnou. Aprende
  ## e grava no mini_ia.log. Devolve se melhorou.
  if not e.pendente:
    discard e.iniciarRodada(0.0, 0.0, celulasPreenchidas)
  let agora = celulasPreenchidas + substituicoes
  result = agora > e.recordeArquivo
  if result:
    e.recordeArquivo = agora
    e.rodadasSemMelhora = 0
  else:
    inc e.rodadasSemMelhora
  e.ia.aprender(e.medidasPendentes, e.regimePendente, result)
  e.pendente = false
