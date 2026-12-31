## Sementes das reconstruções pedidas pelo usuário.
##
## Cada entrada é uma semente/macro-mutação declarada: peças que
## definem a ideia, classe/ascendência quando conhecida e estado
## honesto. Nenhuma tem DPS/EHP aqui: número só depois de montar a
## build completa e conferir no PoB2 na régua honesta (boss
## Pinnacle, resistência -60, sem buff manual). Sem código público
## de build para estas, a reconstrução é montada do catálogo, não
## copiada de site que proíbe coleta.

import std/strutils

type
  SementeReconstrucao* = object
    nome*: string
    classe*: string       ## "" = confirmar ao montar
    ascendencia*: string  ## "" = confirmar ao montar
    skillPrincipal*: string
    pecas*: seq[string]
    ideia*: string
    estado*: string

const sementes* = [
  SementeReconstrucao(
    nome: "autobomber Chayula Elemental Discharge",
    classe: "Monk", ascendencia: "Acolyte of Chayula",
    skillPrincipal: "Elemental Discharge",
    pecas: @["Radiant Grief", "Blueflame Bracers",
             "Blackflame Covenant", "Original Sin", "trigger"],
    ideia: "conversao para caos com disparo automatico",
    estado: "conferida no PoB2 2026-12-30: Monk/Acolyte of Chayula DPS pad 6294 EHP 6846 (semente fraca, trigger nao medido)"),
  SementeReconstrucao(
    nome: "minions com aura de congelamento",
    classe: "Mercenary/Monk/Shadow", ascendencia: "Gemling/Invoker/Infiltrator (3 perfis)",
    skillPrincipal: "",
    pecas: @["aura de congelamento", "minions"],
    ideia: "perto do personagem congela, minions batem",
    estado: "conferida no PoB2 2026-12-30: 3 perfis DPS pad 695-1062 (aproximacao Frost Mage+freeze, sem aura de congelamento no catalogo)"),
  SementeReconstrucao(
    nome: "Zyraan T15 Skeletal Reavers",
    classe: "Sorceress", ascendencia: "Disciple of Varashta",
    skillPrincipal: "Skeletal Reavers",
    pecas: @[], ideia: "build de custo baixo para T15",
    estado: "conferida no PoB2 2026-12-30: Sorceress/Disciple of Varashta DPS pad 24768 EHP 13039 (main medido Ruzhan, nao o Reaver)"),
  SementeReconstrucao(
    nome: "Zyraan T15 Thunderous Impact",
    classe: "Monk", ascendencia: "Acolyte of Chayula",
    skillPrincipal: "Thunderous Impact",
    pecas: @[], ideia: "build de custo baixo para T15",
    estado: "conferida no PoB2 2026-12-30: Monk/Acolyte of Chayula DPS pad 81484 EHP 6217"),
  SementeReconstrucao(
    nome: "Zyraan T15 Eviscerate vida",
    classe: "Warrior", ascendencia: "Smith of Kitava",
    skillPrincipal: "Eviscerate",
    pecas: @[], ideia: "build de custo baixo para T15, foco em vida",
    estado: "conferida no PoB2 2026-12-30: Warrior/Smith of Kitava DPS pad 8639 EHP 41958"),
  SementeReconstrucao(
    nome: "Zyraan T15 Behemoth Sunder+Earthshatter",
    classe: "Warrior", ascendencia: "Titan (proxy; Behemoth fora do catalogo)",
    skillPrincipal: "Sunder",
    pecas: @["Earthshatter"],
    ideia: "build de custo baixo para T15",
    estado: "conferida no PoB2 2026-12-30: Warrior/Titan (Behemoth nao existe no catalogo local) DPS pad 169633 EHP 7871"),
  SementeReconstrucao(
    nome: "Zyraan T15 Oil Grenade",
    classe: "Mercenary", ascendencia: "Tactician",
    skillPrincipal: "Oil Grenade",
    pecas: @[], ideia: "build de custo baixo para T15",
    estado: "conferida no PoB2 2026-12-30: Mercenary/Tactician DPS pad 0 EHP 11190 (main caiu em Berserk; Oil Grenade secundario)"),
  SementeReconstrucao(
    nome: "Zyraan T15 Squire",
    classe: "Duelist", ascendencia: "Knight",
    skillPrincipal: "",
    pecas: @["Squire"],
    ideia: "build de custo baixo para T15; Squire melhorou no 1.0.1",
    estado: "conferida no PoB2 2026-12-30: Duelist/Knight Summon Squire DPS pad 0 EHP 8562 (item Squire ausente do catalogo)"),
  SementeReconstrucao(
    nome: "Zyraan T15 Spiral Volley",
    classe: "Monk", ascendencia: "Martial Artist",
    skillPrincipal: "Spiral Volley",
    pecas: @[], ideia: "build de custo baixo para T15",
    estado: "conferida no PoB2 2026-12-30: Monk/Martial Artist DPS pad 860 EHP 13641 (grupo secundario fraco)"),
  SementeReconstrucao(
    nome: "Rakin Despair+Doedre's Undoing Witchtoads",
    classe: "Witch", ascendencia: "Lich",
    skillPrincipal: "Despair",
    pecas: @["Doedre's Undoing", "Witchtoads", "Cursed Ground",
             "Windscream", "Chaos Inoculation"],
    ideia: "maldicao com sapos e solo amaldiçoado, CI",
    estado: "conferida no PoB2 2026-12-30: Witch/Lich Despair+Doedre+Cursed Ground+Windscream+CI DPS pad 0 EHP 33724 (Dark Consequences nao pontua nesta regua)"),
]

proc pendentes*(): seq[SementeReconstrucao] =
  for s in sementes:
    if s.estado.startsWith("pendente"):
      result.add(s)
