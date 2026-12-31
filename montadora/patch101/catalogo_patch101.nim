## Catálogo do patch 1.0.1 da montadora PoE2 (Nim puro).
##
## Fonte: notas do patch 1.0.1 (23/12/2026), conferidas em
## 2026-12-30. Este módulo só registra o que o patch mudou e o que
## a busca pode ou não usar; ele não inventa DPS/EHP. Número de
## build continua vindo só do PoB2 na régua honesta (boss Pinnacle,
## resistência -60, sem buff manual).
##
## Regra dura: Spirit of the Primate foi desativado temporariamente
## (os primatas invocados nunca sumiam). Ele fica indisponível e
## fora da busca até o patch que o reativar.

import std/[strutils, tables]

const patchVersao* = "1.0.1"

type
  ReducaoMana* = object
    skill*: string
    reducaoPercentual*: float  ## aproximada, como nas notas

  ItemNovo* = object
    nome*: string
    tipo*: string

const crossbowMana* = [
  ReducaoMana(skill: "Fragmentation Rounds", reducaoPercentual: 10.0),
  ReducaoMana(skill: "Ice Shards", reducaoPercentual: 33.0),
  ReducaoMana(skill: "Rapid Shot", reducaoPercentual: 50.0),
  ReducaoMana(skill: "Galvanic Rounds", reducaoPercentual: 62.0),
  ReducaoMana(skill: "Armour Piercing Rounds", reducaoPercentual: 59.0),
  ReducaoMana(skill: "Shockburst Shards", reducaoPercentual: 20.0),
]

## Streamlined Rounds não tem mais multiplicador de custo de mana
## (antes 120%).
const streamlinedRoundsMultiplicadorMana* = 1.0

const limiteBaseTraps* = 7          ## antes 5
const limiteBaseTrapsAntes* = 5
const multitrapTrapsExtras* = 2     ## antes +1
const multitrapMenosDanoPercentual* = 20.0  ## antes 30% menos
const multitrapCooldownDelta* = -1  ## pode inviabilizar skill sem cooldown
const contingencyPlanTrapsExtras* = 2        ## antes +1
## Jogar várias traps de uma vez usa um cooldown só e elas caem em
## arco espaçado (bom para grupo, não empilha num boss só).
## Weaver's Trap mantém a regra antiga.
const trapCooldownUnicoPorJogada* = true
const weaversTrapRegraAntiga* = true
const fireTrapDanoMinPercentual* = 160.0  ## gemas 5-20, antes 158
const fireTrapDanoMaxPercentual* = 449.0  ## antes 398
const poisonTrapFlammabilityMaisPercentual* = 100.0
## Detonate agora atinge traps num raio grande do alvo (não todas)
## e virou spell.
const detonateEhSpell* = true
const detonateRaioGrande* = true

const cycloneMaisDanoBasePercentual* = 28.0  ## aproximado, todos os níveis
const cycloneCanalMinimoEncurtado* = true
const moltenFissureAftershockMenosDanoPercentual* = 40.0  ## antes 70
const worldcutterMaisDanoPercentual* = 15.0

## Infernalist: o Demon Magus (Vassal of K'Tash) conjura andando,
## segue o jogador e não trava mais longe do inimigo. É mudança de
## comportamento, não número de DPS: quem mede é o PoB2.
const infernalistDemonMagusConjuraAndando* = true
const infernalistDemonMagusSegueJogador* = true

const itensNovos* = [
  ItemNovo(nome: "Toxic Residue", tipo: "support"),
  ItemNovo(nome: "Scattered Fragments", tipo: "support"),
  ItemNovo(nome: "Goldshaper", tipo: "unique mace"),
  ItemNovo(nome: "Gatecrasher", tipo: "unique crossbow"),
  ItemNovo(nome: "Zalatl's Ire", tipo: "unique talisman"),
  ItemNovo(nome: "Enriched Crimson Amulet", tipo: "amulet"),
  ItemNovo(nome: "Enriched Bloodstone Amulet", tipo: "amulet"),
  ItemNovo(nome: "Bat Idol", tipo: "hunting grounds reward"),
  ItemNovo(nome: "Essence of the Sanguar", tipo: "essence"),
  ItemNovo(nome: "Bloodbound Essence", tipo: "essence"),
]

const passivasNovas* = [
  "Explosives Expert",     ## 40% crit damage com traps, -15% detonation
  "Infinite Incantation",  ## cast speed por spell ecoada recentemente
  "Harmony of Elements",   ## +1% max res elemental, exposure effect
]

## Indisponível no 1.0.1: fora da busca, sem exceção.
const indisponiveis* = ["Spirit of the Primate"]

proc normalizar(nome: string): string =
  nome.strip().toLowerAscii().replace("'", "").replace("-", " ")

proc disponivelNaBusca*(nome: string): bool =
  ## Falso para o que o patch desativou, em qualquer grafia comum.
  let n = normalizar(nome)
  for ind in indisponiveis:
    if n == normalizar(ind):
      return false
  true

proc filtrarCandidatos*(nomes: seq[string]): seq[string] =
  ## Remove indisponíveis mantendo a ordem dos demais.
  for nome in nomes:
    if disponivelNaBusca(nome):
      result.add(nome)

proc reducaoManaCrossbow*(skill: string): float =
  ## Redução aproximada de custo de mana; -1 se a skill não mudou.
  for r in crossbowMana:
    if normalizar(r.skill) == normalizar(skill):
      return r.reducaoPercentual
  -1.0

proc resumoCatalogo*(): Table[string, string] =
  result = initTable[string, string]()
  result["patch"] = patchVersao
  result["limite_base_traps"] = $limiteBaseTraps
  result["cyclone_mais_dano_base_pct"] = $cycloneMaisDanoBasePercentual
  result["spirit_of_the_primate_disponivel"] = "false"
  result["crossbow_skills_com_mana_menor"] = $crossbowMana.len
