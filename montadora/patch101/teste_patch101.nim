## Testes do catálogo 1.0.1, da etapa Megalomaniac+auxiliares e
## das sementes de reconstrução. Rodar:
##   nim c -r montadora/patch101/teste_patch101.nim
import std/[unittest, tables]
import catalogo_patch101
import etapa_megalomaniac_auxiliares
import reconstrucoes_pedidas

suite "catalogo patch 1.0.1":
  test "Spirit of the Primate indisponivel e fora da busca":
    check disponivelNaBusca("Spirit of the Primate") == false
    check disponivelNaBusca("spirit of the primate") == false
    check disponivelNaBusca("Cyclone") == true
    check filtrarCandidatos(
      @["Cyclone", "Spirit of the Primate", "Fire Trap"]) ==
      @["Cyclone", "Fire Trap"]

  test "crossbow mana menor nas 6 skills":
    check crossbowMana.len == 6
    check reducaoManaCrossbow("Galvanic Rounds") == 62.0
    check reducaoManaCrossbow("Armour Piercing Rounds") == 59.0
    check reducaoManaCrossbow("Rapid Shot") == 50.0
    check reducaoManaCrossbow("Ice Shards") == 33.0
    check reducaoManaCrossbow("Shockburst Shards") == 20.0
    check reducaoManaCrossbow("Fragmentation Rounds") == 10.0
    check reducaoManaCrossbow("Cyclone") == -1.0
    check streamlinedRoundsMultiplicadorMana == 1.0

  test "traps: limite 7, multitrap e contingency +2":
    check limiteBaseTraps == 7
    check limiteBaseTrapsAntes == 5
    check multitrapTrapsExtras == 2
    check multitrapMenosDanoPercentual == 20.0
    check contingencyPlanTrapsExtras == 2
    check trapCooldownUnicoPorJogada
    check detonateEhSpell

  test "Cyclone e Infernalist":
    check cycloneMaisDanoBasePercentual == 28.0
    check infernalistDemonMagusConjuraAndando
    check infernalistDemonMagusSegueJogador

  test "itens novos entram no catalogo":
    var nomes: seq[string]
    for i in itensNovos: nomes.add(i.nome)
    check "Gatecrasher" in nomes
    check "Toxic Residue" in nomes
    check resumoCatalogo()["spirit_of_the_primate_disponivel"] == "false"

suite "etapa Megalomaniac+auxiliares":
  test "sucesso e fracasso alimentam a julgadora":
    let resultados = @[
      ResultadoCombo(combo: "Megalomaniac+Arc+auxiliar",
        classe: "Sorceress", ascendencia: "Stormweaver",
        skill: "Arc", dpsPad: 1_007_848.0, ehpPad: 15_193.0,
        sustentado: true, conferidoNoPob: true),
      ResultadoCombo(combo: "Megalomaniac+Arc+auxiliar-sem-mana",
        classe: "Sorceress", ascendencia: "Stormweaver",
        skill: "Arc", dpsPad: 900_000.0, ehpPad: 30_000.0,
        sustentado: false, conferidoNoPob: true),
    ]
    # Piso de EHP de 10 mil: o Arc de sinergia passa como sucesso
    # rotulado, mas o EHP baixo continua declarado na linha.
    let linhas = gerarLinhasTreino(resultados, 100_000.0, 10_000.0)
    check linhas.len == 2
    check linhas[0].rotulo == "sucesso"
    check linhas[0].ehpPad == 15_193.0
    check linhas[1].rotulo == "fracasso"
    check validarEtapaDaRodada(resultados, linhas).len == 0

  test "rodada sem combo e erro":
    let resultados = @[ResultadoCombo(combo: "Arc sozinho",
      dpsPad: 1.0, ehpPad: 1.0, sustentado: true,
      conferidoNoPob: true)]
    let linhas = gerarLinhasTreino(resultados, 0.0, 0.0)
    check validarEtapaDaRodada(resultados, linhas).len > 0

  test "sem conferencia no PoB2 nunca e sucesso":
    let r = ResultadoCombo(combo: "Megalomaniac+X+aux",
      dpsPad: 9_999_999.0, ehpPad: 99_999.0,
      sustentado: true, conferidoNoPob: false)
    check classificar(r, 1.0, 1.0).rotulo == "fracasso"

suite "reconstrucoes pedidas":
  test "10 sementes declaradas, todas pendentes de PoB2":
    check sementes.len == 10
    check pendentes().len == 10
    check sementes[0].ascendencia == "Acolyte of Chayula"
    check "Original Sin" in sementes[0].pecas
