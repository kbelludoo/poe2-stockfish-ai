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
    estado: "pendente: montar e conferir no PoB2"),
  SementeReconstrucao(
    nome: "minions com aura de congelamento",
    classe: "", ascendencia: "",
    skillPrincipal: "",
    pecas: @["aura de congelamento", "minions"],
    ideia: "perto do personagem congela, minions batem",
    estado: "pendente: montar e conferir no PoB2"),
  SementeReconstrucao(
    nome: "Zyraan T15 Skeletal Reavers",
    classe: "", ascendencia: "",
    skillPrincipal: "Skeletal Reavers",
    pecas: @[], ideia: "build de custo baixo para T15",
    estado: "pendente: montar e conferir no PoB2"),
  SementeReconstrucao(
    nome: "Zyraan T15 Thunderous Impact",
    classe: "", ascendencia: "",
    skillPrincipal: "Thunderous Impact",
    pecas: @[], ideia: "build de custo baixo para T15",
    estado: "pendente: montar e conferir no PoB2"),
  SementeReconstrucao(
    nome: "Zyraan T15 Eviscerate vida",
    classe: "", ascendencia: "",
    skillPrincipal: "Eviscerate",
    pecas: @[], ideia: "build de custo baixo para T15, foco em vida",
    estado: "pendente: montar e conferir no PoB2"),
  SementeReconstrucao(
    nome: "Zyraan T15 Behemoth Sunder+Earthshatter",
    classe: "", ascendencia: "Behemoth",
    skillPrincipal: "Sunder",
    pecas: @["Earthshatter"],
    ideia: "build de custo baixo para T15",
    estado: "pendente: montar e conferir no PoB2"),
  SementeReconstrucao(
    nome: "Zyraan T15 Oil Grenade",
    classe: "", ascendencia: "",
    skillPrincipal: "Oil Grenade",
    pecas: @[], ideia: "build de custo baixo para T15",
    estado: "pendente: montar e conferir no PoB2"),
  SementeReconstrucao(
    nome: "Zyraan T15 Squire",
    classe: "", ascendencia: "Knight",
    skillPrincipal: "",
    pecas: @["Squire"],
    ideia: "build de custo baixo para T15; Squire melhorou no 1.0.1",
    estado: "pendente: montar e conferir no PoB2"),
  SementeReconstrucao(
    nome: "Zyraan T15 Spiral Volley",
    classe: "", ascendencia: "",
    skillPrincipal: "Spiral Volley",
    pecas: @[], ideia: "build de custo baixo para T15",
    estado: "pendente: montar e conferir no PoB2"),
  SementeReconstrucao(
    nome: "Rakin Despair+Doedre's Undoing Witchtoads",
    classe: "Witch", ascendencia: "Lich",
    skillPrincipal: "Despair",
    pecas: @["Doedre's Undoing", "Witchtoads", "Cursed Ground",
             "Windscream", "Chaos Inoculation"],
    ideia: "maldicao com sapos e solo amaldiçoado, CI",
    estado: "pendente: montar e conferir no PoB2"),
]

proc pendentes*(): seq[SementeReconstrucao] =
  for s in sementes:
    if s.estado.startsWith("pendente"):
      result.add(s)
