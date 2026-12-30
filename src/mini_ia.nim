## Mini IA especialista da montadora PoE2 (ajusta a busca, nao julga).
##
## Ela entende somente deste programa: le medidas internas da
## busca (recorde atual, tempo por rodada, rodadas sem melhora,
## candidatos vivos, nucleos) e ajusta o orcamento da proxima
## rodada dentro de limite com numero: workers, iteracoes,
## candidatos promovidos e geracoes geneticas. Nao conversa, nao
## sabe do mundo, NAO substitui a montadora nem a julgadora/PoB:
## build completa continua sendo conferida do jeito de sempre.
##
## Pesos ternarios -1/0/+1 (1,58 bit, estilo BitNet), empacotados
## 5 por byte; leitura por soma/subtracao. Aprende com o resultado
## da rodada: recorde novo reforca o regime usado.

import std/[math, os, strutils, times]

type
  MedidasBusca* = object
    recordeDps*: float          ## melhor DPS completo ja medido
    segundosPorRodada*: float
    rodadasSemMelhora*: int
    candidatosVivos*: int
    nucleos*: int

  RegimeBusca* = enum
    rbEconomica, rbPadrao, rbProfunda

  AjusteBusca* = object
    regime*: RegimeBusca
    workers*: int               ## 1..8, nunca acima dos nucleos
    iteracoes*: int             ## 20..120 (padrao do programa: 25)
    candidatosPromovidos*: int  ## 4..16
    geracoesGeneticas*: int     ## 1..5 (padrao historico: 3)
    confianca*: float           ## 0..1

const
  NumEntradas = 5
  NumSaidas = 3

type MiniIaPoe2* = object
  pesos*: array[NumSaidas, array[NumEntradas, int]]
  vies*: array[NumSaidas, float]
  caminhoLog*: string  ## "" = sem log; ver miniIaComLog

proc empacotarTernario*(pesos: openArray[int]): seq[byte] =
  var i = 0
  while i < pesos.len:
    var valor = 0
    var potencia = 1
    for j in 0 ..< 5:
      if i + j < pesos.len:
        valor += (clamp(pesos[i + j], -1, 1) + 1) * potencia
      potencia *= 3
    result.add(byte(valor))
    i += 5

proc desempacotarTernario*(bytes: openArray[byte],
                           quantidade: int): seq[int] =
  for b in bytes:
    var valor = int(b)
    for _ in 0 ..< 5:
      if result.len >= quantidade: return
      result.add(valor mod 3 - 1)
      valor = valor div 3

proc miniIaPadrao*(): MiniIaPoe2 =
  ## Especialista: plato (rodadas sem melhora) pede profundidade
  ## ou economia conforme o custo; rodada barata com candidato
  ## vivo pede aprofundar; rodada cara sem melhora pede economizar.
  result.pesos = [
    [0, 1, 1, -1, 0],    # economica
    [0, 0, 0, 0, 0],     # padrao (regime historico do programa)
    [1, -1, 1, 1, 1],    # profunda
  ]
  result.vies = [-0.6, 0.5, -0.7]
  result.caminhoLog = "mini_ia.log"

proc entradas(m: MedidasBusca): array[NumEntradas, float] =
  result[0] = clamp(ln(max(1.0, m.recordeDps)) / ln(1e6), 0.0, 1.0)
  result[1] = clamp(ln(max(1.0, m.segundosPorRodada)) / ln(3600.0),
                    0.0, 1.0)
  result[2] = clamp(m.rodadasSemMelhora.float / 10.0, 0.0, 1.0)
  result[3] = clamp(ln(max(1, m.candidatosVivos).float) / ln(10000.0),
                    0.0, 1.0)
  result[4] = clamp(max(1, m.nucleos).float / 16.0, 0.0, 1.0)

proc pontuar(ia: MiniIaPoe2,
             x: array[NumEntradas, float]): array[NumSaidas, float] =
  for s in 0 ..< NumSaidas:
    var soma = ia.vies[s]
    for i in 0 ..< NumEntradas:
      case ia.pesos[s][i]
      of 1: soma += x[i]
      of -1: soma -= x[i]
      else: discard
    result[s] = soma

proc ajustar*(ia: MiniIaPoe2, m: MedidasBusca): AjusteBusca =
  let escores = pontuar(ia, entradas(m))
  var melhor = 0
  for s in 1 ..< NumSaidas:
    if escores[s] > escores[melhor]: melhor = s
  result.regime = RegimeBusca(melhor)
  let tetoWorkers = clamp(max(1, m.nucleos), 1, 8)
  case result.regime
  of rbEconomica:
    result.workers = max(1, tetoWorkers div 2)
    result.iteracoes = 20
    result.candidatosPromovidos = 4
    result.geracoesGeneticas = 1
  of rbPadrao:
    result.workers = min(4, tetoWorkers)
    result.iteracoes = 25
    result.candidatosPromovidos = 8
    result.geracoesGeneticas = 3
  of rbProfunda:
    result.workers = tetoWorkers
    result.iteracoes = 60
    result.candidatosPromovidos = 16
    result.geracoesGeneticas = 5
  result.workers = clamp(result.workers, 1, 8)
  result.iteracoes = clamp(result.iteracoes, 20, 120)
  result.candidatosPromovidos = clamp(result.candidatosPromovidos, 4, 16)
  result.geracoesGeneticas = clamp(result.geracoesGeneticas, 1, 5)
  var somaExp = 0.0
  for s in 0 ..< NumSaidas: somaExp += exp(escores[s] - escores[melhor])
  result.confianca = 1.0 / somaExp

proc ajustar*(m: MedidasBusca): AjusteBusca =
  ajustar(miniIaPadrao(), m)

# ------------------------------------------------------------------
# Log persistente: a mini IA nao perde o que coletou ao reiniciar,
# e IA/programador le depois o que ela aprendeu, linha a linha:
#   ts=<epoch> entradas=<csv> ajuste=<saida> resultado=bom|ruim
#   pesos=<hex ternario empacotado, 5 pesos por byte>
# Sem segredo nem dado pessoal: so medidas internas normalizadas.
# ------------------------------------------------------------------

proc pesosHex(ia: MiniIaPoe2): string =
  var planos: seq[int]
  for s in 0 ..< NumSaidas:
    for i in 0 ..< NumEntradas: planos.add(ia.pesos[s][i])
  for b in empacotarTernario(planos): result.add(toHex(int(b), 2))

proc registrarLog(ia: MiniIaPoe2, x: array[NumEntradas, float],
                  ajuste: string, funcionou: bool) =
  if ia.caminhoLog.len == 0: return
  var csv: seq[string]
  for v in x: csv.add(v.formatFloat(ffDecimal, 3))
  let linha = "ts=" & $int(epochTime()) &
    " entradas=" & csv.join(",") &
    " ajuste=" & ajuste &
    " resultado=" & (if funcionou: "bom" else: "ruim") &
    " pesos=" & pesosHex(ia) & "\n"
  try:
    let dir = parentDir(ia.caminhoLog)
    if dir.len > 0: createDir(dir)
    var f: File
    if open(f, ia.caminhoLog, fmAppend):
      f.write(linha)
      f.close()
  except IOError, OSError:
    discard  # log nunca derruba o programa

proc carregarLog*(ia: var MiniIaPoe2, caminho: string): bool =
  ## Retoma os pesos da ultima linha valida do log. Ausente ou
  ## corrompido = mantem os pesos atuais, sem crash.
  if caminho.len == 0 or not fileExists(caminho): return false
  let esperado = (NumSaidas * NumEntradas + 4) div 5
  var ultima = ""
  try:
    for linha in lines(caminho):
      let pos = linha.find("pesos=")
      if pos < 0: continue
      let hex = linha[pos + 6 .. ^1].strip()
      if hex.len != esperado * 2: continue
      var valido = true
      for c in hex:
        if c notin HexDigits: valido = false
      if valido: ultima = hex
  except IOError, OSError:
    return false
  if ultima.len == 0: return false
  var bytes: seq[byte]
  for i in countup(0, ultima.len - 2, 2):
    let b = parseHexInt(ultima[i .. i + 1])
    if b > 242: return false  # byte ternario valido e 0..242
    bytes.add(byte(b))
  let planos = desempacotarTernario(bytes, NumSaidas * NumEntradas)
  var n = 0
  for s in 0 ..< NumSaidas:
    for i in 0 ..< NumEntradas:
      ia.pesos[s][i] = planos[n]
      inc n
  ia.caminhoLog = caminho
  true

proc miniIaComLog*(caminho = "mini_ia.log"): MiniIaPoe2 =
  ## Padrao + log: retoma o aprendizado gravado e segue gravando
  ## cada `aprender` no mesmo arquivo.
  result = miniIaPadrao()
  discard carregarLog(result, caminho)
  result.caminhoLog = caminho

proc zerarLog*(caminho = "mini_ia.log") =
  ## Apaga o log: proxima abertura volta aos pesos iniciais.
  try:
    if fileExists(caminho): removeFile(caminho)
  except OSError:
    discard

proc aprender*(ia: var MiniIaPoe2, m: MedidasBusca,
               regime: RegimeBusca, bateuRecorde: bool) =
  ## Recorde novo (build completa conferida) reforca o regime.
  let x = entradas(m)
  let s = ord(regime)
  for i in 0 ..< NumEntradas:
    let sinal = if x[i] >= 0.5: 1 else: -1
    let passo = if bateuRecorde: sinal else: -sinal
    ia.pesos[s][i] = clamp(ia.pesos[s][i] + passo, -1, 1)
  registrarLog(ia, x, $regime, bateuRecorde)
