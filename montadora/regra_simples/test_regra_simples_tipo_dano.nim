## Teste da regra simples por tipo de dano e das métricas.
## Uso: nim c -r test_regra_simples_tipo_dano.nim (exit 0 = verde)
import std/[tables, math]
import regra_simples_tipo_dano

var total, falhas = 0
proc conferir(nome: string, ok: bool) =
  inc total
  if ok: echo "ok - ", nome
  else: inc falhas; echo "FALHOU - ", nome

# termos de cada tipo
conferir("elemental generico",
  percentualDoTipo("10% increased Elemental Damage", tdElemental) == 10.0)
conferir("elemental inclui fogo",
  percentualDoTipo("12% increased Fire Damage", tdElemental) == 12.0)
conferir("elemental inclui gelo com Attacks",
  percentualDoTipo("12% increased Cold Damage with Attacks",
    tdElemental) == 12.0)
conferir("elemental condicional",
  percentualDoTipo(
    "30% increased Lightning Damage if you've Shocked an Enemy Recently",
    tdElemental) == 30.0)
conferir("chaos",
  percentualDoTipo("21% increased Chaos Damage", tdChaos) == 21.0)
conferir("fisico",
  percentualDoTipo("15% increased Physical Damage", tdFisico) == 15.0)
conferir("minion forma Minions deal",
  percentualDoTipo("Minions deal 20% increased Damage", tdMinion) == 20.0)
conferir("minion forma increased Minion Damage",
  percentualDoTipo("50% increased Minion Damage while you have at " &
    "least two different active Offerings", tdMinion) == 50.0)
conferir("tipo errado nao conta",
  percentualDoTipo("12% increased Fire Damage", tdChaos) == 0.0 and
  percentualDoTipo("Minions deal 20% increased Damage", tdFisico) == 0.0)
conferir("generico nao conta",
  percentualDoTipo("10% increased Damage", tdElemental) == 0.0 and
  percentualDoTipo("10% increased Attack Damage", tdFisico) == 0.0)
conferir("armadura e resistencia nao contam",
  percentualDoTipo("+15% of Armour also applies to Elemental Damage",
    tdElemental) == 0.0 and
  percentualDoTipo("+3% to all Elemental Resistances", tdElemental) == 0.0)
conferir("soma do no com dois mods do tipo",
  somaDoTipoNo(@["10% increased Fire Damage",
                 "8% increased Elemental Damage",
                 "10% increased Freeze Buildup"], tdElemental) == 18.0)

# classificação do tipo pela skill (prioridade escrita)
conferir("minion ganha de fisico",
  tipoPorTags(@["Minion", "Physical"], "Spell") == tdMinion)
conferir("elemental ganha de fisico",
  tipoPorTags(@["Physical", "Fire"], "Spell") == tdElemental)
conferir("chaos", tipoPorTags(@["Chaos"], "Spell") == tdChaos)
conferir("ataque sem tag de dano e fisico",
  tipoPorTags(@["Projectile", "AoE"], "Attack") == tdFisico)
conferir("buff sem dano e sem_tipo",
  tipoPorTags(@["Buff", "Persistent"], "Spell") == tdSemTipo)

# pontuação da build, incluindo build sem nó do tipo = 0
let catalogo = {1: [10.0, 0, 0, 0], 2: [8.0, 0, 0, 0],
                3: [0.0, 0, 0, 0], 4: [0.0, 21, 0, 0]}.toTable
let p1 = pontuarBuild(@[1, 2, 3], catalogo, tdElemental)
conferir("soma da build", p1.soma == 18.0 and p1.nosDoTipo == 2 and
  p1.nosAlocados == 3)
let p0 = pontuarBuild(@[3], catalogo, tdElemental)
conferir("build sem no do tipo pontua 0",
  p0.soma == 0.0 and p0.nosDoTipo == 0)
let pChaos = pontuarBuild(@[1, 4], catalogo, tdChaos)
conferir("soma so do tipo da build",
  pChaos.soma == 21.0 and pChaos.nosDoTipo == 1)
let pFora = pontuarBuild(@[1, 999], catalogo, tdElemental)
conferir("no fora do catalogo contado",
  pFora.soma == 10.0 and pFora.nosForaCatalogo == 1)

# ordenação de ranking e métricas
conferir("spearman perfeito",
  abs(spearman(@[1.0, 2, 3, 4], @[10.0, 20, 30, 40]) - 1.0) < 1e-9)
conferir("spearman invertido",
  abs(spearman(@[4.0, 3, 2, 1], @[10.0, 20, 30, 40]) + 1.0) < 1e-9)
let (acerto, pares) = acertoPares(@[1.0, 2, 3], @[10.0, 30, 20])
conferir("acerto de pares 2 de 3", pares == 3 and abs(acerto - 2.0 / 3) < 1e-9)
let (acertoEmpate, _) = acertoPares(@[0.0, 0, 5], @[10.0, 20, 30])
conferir("empate na previsao vale meio",
  abs(acertoEmpate - 2.5 / 3) < 1e-9)
conferir("erro mediano absoluto",
  abs(erroMedianoAbs(@[110.0, 90, 200], @[100.0, 100, 100]) - 0.1) < 1e-9)

echo "testes: ", total - falhas, "/", total
if falhas > 0: quit(1)
