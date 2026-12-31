## Etapa automática Megalomaniac + habilidades auxiliares.
##
## Lição registrada: Megalomaniac junto com habilidades auxiliares
## vale mais que as peças separadas (Arc 1.007.848 DPS no ciclo de
## sinergias, mas EHP 15.193, baixo contra tank de ~40 mil). DPS
## sem sustentação de mana/vida não é DPS sustentado.
##
## Esta etapa roda em cada rodada da montadora e alimenta a
## julgadora com sucessos E fracassos rotulados no PoB2 (régua
## honesta). Sem os fracassos, a julgadora só vê o bairro bom e a
## evolução explora o ponto cego dela na cauda. A julgadora
## ternária H_qat_percol_600 já passou no gate no PC (2,98 MB,
## erro histórico de DPS 14,10%, Spearman 0,989): esta etapa usa
## esse resultado, não refaz o comparativo. Ternário nasce
## ternário; nunca converter rede float pronta.

import std/strutils

type
  ResultadoCombo* = object
    combo*: string        ## ex.: "Megalomaniac+Arc+auxiliar"
    classe*: string
    ascendencia*: string
    skill*: string
    dpsPad*: float        ## PoB2, régua honesta
    ehpPad*: float        ## PoB2, régua honesta
    sustentado*: bool     ## mana/vida aguentam o DPS declarado
    conferidoNoPob*: bool

  LinhaTreino* = object
    combo*: string
    rotulo*: string       ## "sucesso" ou "fracasso"
    dpsPad*: float
    ehpPad*: float
    motivo*: string

proc temMegalomaniacEAuxiliar*(combo: string): bool =
  let c = combo.toLowerAscii()
  c.contains("megalomaniac") and
    (c.contains("aux") or c.contains("+"))

proc classificar*(r: ResultadoCombo, pisoDps, pisoEhp: float): LinhaTreino =
  ## Sucesso exige número conferido, DPS e EHP acima do piso e
  ## sustentação. Todo o resto vira fracasso rotulado, não lixo.
  if not r.conferidoNoPob:
    return LinhaTreino(combo: r.combo, rotulo: "fracasso",
      dpsPad: r.dpsPad, ehpPad: r.ehpPad,
      motivo: "sem conferencia no PoB2")
  if not r.sustentado:
    return LinhaTreino(combo: r.combo, rotulo: "fracasso",
      dpsPad: r.dpsPad, ehpPad: r.ehpPad,
      motivo: "DPS sem sustentacao de mana/vida")
  if r.dpsPad < pisoDps:
    return LinhaTreino(combo: r.combo, rotulo: "fracasso",
      dpsPad: r.dpsPad, ehpPad: r.ehpPad, motivo: "DPS abaixo do piso")
  if r.ehpPad < pisoEhp:
    return LinhaTreino(combo: r.combo, rotulo: "fracasso",
      dpsPad: r.dpsPad, ehpPad: r.ehpPad, motivo: "EHP abaixo do piso")
  LinhaTreino(combo: r.combo, rotulo: "sucesso",
    dpsPad: r.dpsPad, ehpPad: r.ehpPad, motivo: "ok")

proc gerarLinhasTreino*(resultados: seq[ResultadoCombo],
                        pisoDps, pisoEhp: float): seq[LinhaTreino] =
  ## Uma linha por combo testado: sucesso e fracasso entram os dois
  ## no treino da julgadora, na mesma rodada.
  for r in resultados:
    result.add(classificar(r, pisoDps, pisoEhp))

proc validarEtapaDaRodada*(resultados: seq[ResultadoCombo],
                           linhas: seq[LinhaTreino]): seq[string] =
  ## Erros da etapa; lista vazia = etapa válida para a rodada.
  var temCombo = false
  for r in resultados:
    if temMegalomaniacEAuxiliar(r.combo):
      temCombo = true
  if not temCombo:
    result.add("rodada sem combo Megalomaniac+auxiliar testado")
  if linhas.len != resultados.len:
    result.add("linhas de treino nao cobrem todos os combos testados")
  var fracassosNosResultados = 0
  for r in resultados:
    if not r.conferidoNoPob or not r.sustentado:
      inc fracassosNosResultados
  var fracassosNasLinhas = 0
  for l in linhas:
    if l.rotulo == "fracasso":
      inc fracassosNasLinhas
  if fracassosNosResultados > 0 and fracassosNasLinhas == 0:
    result.add("fracassos da rodada nao alimentaram a julgadora")
