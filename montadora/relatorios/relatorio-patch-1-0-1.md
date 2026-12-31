# Patch 1.0.1 na montadora — branch separada, sem merge

Estado: catálogo e regras do patch registrados em código Nim puro
(`montadora/patch101/`), com teste. **A nova busca e a conferência
no PoB2 ainda não rodaram nesta fatia** — por isso nenhum DPS/EHP
novo entra aqui. Ranking abaixo só traz número já conferido no
PoB2 nas etapas anteriores, na régua honesta (boss Pinnacle,
resistência -60, sem buff manual). Merge e publicação desta branch
são decisão do usuário.

## O que o 1.0.1 mudou (notas de 23/12/2026)

- **Crossbow**: custo de mana menor — Galvanic Rounds ~62%,
  Armour Piercing Rounds ~59%, Rapid Shot ~50%, Ice Shards ~33%,
  Shockburst Shards ~20%, Fragmentation Rounds ~10%. Streamlined
  Rounds não aumenta mais o custo (antes multiplicador de 120%).
  Novo unique crossbow: Gatecrasher.
- **Trap**: limite base de traps ativas 5 → 7; jogar várias de uma
  vez usa um cooldown só e elas caem em arco espaçado (cobre área,
  não empilha num boss); Multitrap e Contingency Plan dão +2 traps
  (antes +1), Multitrap tira 20% do dano (antes 30%) e -1 de
  cooldown; Fire Trap 160%-449% do dano de ataque (antes
  158%-398%); Poison Trap com 100% a mais de Flammability
  Magnitude; Detonate atinge traps num raio grande do alvo e virou
  spell; nova passiva Explosives Expert.
- **Cyclone**: ~28% a mais de dano base em todos os níveis, canal
  mínimo e recuperação bem mais curtos.
- **Infernalist**: o Demon Magus (Vassal of K'Tash) conjura
  andando, segue o jogador e não trava mais longe do inimigo.
  Mudança de comportamento; número quem dá é o PoB2.
- **Spirit of the Primate: desativado temporariamente** (os
  primatas invocados nunca sumiam). No catálogo ele está
  indisponível e fora da busca (`disponivelNaBusca` falso,
  `filtrarCandidatos` remove), até um patch reativar.
- Novos: suportes Toxic Residue e Scattered Fragments; uniques
  Goldshaper (mace), Gatecrasher (crossbow), Zalatl's Ire
  (talisman); passivas Infinite Incantation e Harmony of Elements;
  Squire do Knight usando skills melhor (interessa à reconstrução
  Squire do Zyraan).

## Ranking conferido no PoB2 (antes do patch, régua honesta)

Só linhas já medidas no PoB2. EHP "não registrado" = o relatório
da etapa não guardou esse número; não foi inventado.

Externas públicas (pobb.in, código público):

| Classe/Ascendência | Skill | DPS honesto | EHP |
|---|---|---:|---:|
| Ranger/Deadeye | Snipe | 2.007.028 | não registrado |
| Witch/Blood Mage | Shattering Spite | 1.995.452 | 241.923 |
| Witch/Blood Mage | Coiling Bolts | 1.102.569 | 231.171 |
| Sorceress/Chronomancer | Flameblast | 805.032 | não registrado |
| Mercenary/Gemling | Shield Wall | 670.943 | 443.507 |
| Monk/Invoker | Comet | 366.625 | não registrado |
| Huntress/Amazon | Twister | 88.331 | não registrado |

Campeãs próprias da montadora:

| Classe/Ascendência | Skill | DPS honesto | EHP |
|---|---|---:|---:|
| Warrior/Titan | Oil Barrage | 460.840 | não registrado |
| Warrior/Titan | Oil Barrage (etapa 18) | 407.702 | não registrado |
| Witch/Blood Mage | Coiling Bolts | 300.919 | 199.565 |
| Sorceress/Chronomancer | Flameblast | 221.158 | não registrado |
| Mercenary/Tactician | Fragmentation Rounds | 124.615 | não registrado |
| Huntress/Amazon | Twister | 32.803 | não registrado |

Fora do ranking, declarado: Arc com Megalomaniac + auxiliares fez
1.007.848 DPS com EHP 15.193 no ciclo de sinergias — EHP baixo
contra tank de ~40 mil, e sustentação de mana/vida ainda precisa
ser provada antes de tratar como DPS sustentado.

## O que mudou contra o Top 10 anterior

- O Top anterior (medição das 58 externas + 472 campeãs, etapa
  16/17) tinha teto honesto externo de 1.102.569 (Blood Mage
  Coiling Bolts) e nosso teto de 460.840 (Titan Oil Barrage).
- A coleta ampliada da etapa 18 achou externas novas acima disso:
  Deadeye Snipe 2.007.028 e Blood Mage Shattering Spite
  1.995.452/241.923. O teto real subiu; o nosso não.
- Na etapa 18 nosso topo honesto foi 407.702, abaixo dos 460.840:
  a julgadora ainda é explorável na cauda (erro mediano das
  campeãs 53,7% de DPS). Não é platô de semente; é julgadora.
- O patch 1.0.1 empurra justamente crossbow (Fragmentation Rounds
  da nossa campeã Tactician fica mais barata de mana), trap e
  Cyclone. Se isso sobe nosso teto, só a nova busca conferida no
  PoB2 diz — ainda não rodou.

## Fila e estado honesto

1. **Patch 1.0.1**: catálogo, exclusão do Spirit of the Primate e
   teste prontos nesta branch. Falta: nova busca com o catálogo
   novo e ranking refeito só com conferência no PoB2.
2. **Reconstruções pedidas** (autobomber Chayula Elemental
   Discharge; minions com aura de congelamento; 7 builds de custo
   baixo T15 do Zyraan; Rakin Despair + Doedre's Undoing
   Witchtoads/Cursed Ground/Windscream CI): sementes declaradas em
   `montadora/patch101/reconstrucoes_pedidas.nim`, todas pendentes
   de montar a build completa e conferir no PoB2. Sem número
   inventado.
3. **Megalomaniac + auxiliares em cada rodada**: etapa codificada
   em `montadora/patch101/etapa_megalomaniac_auxiliares.nim` —
   sucesso e fracasso rotulados alimentam a julgadora, rodada sem
   combo ou sem fracasso rotulado é erro. Julgadora ternária
   H_qat_percol_600 já aprovada no gate (2,98 MB, erro histórico
   de DPS 14,10%, Spearman 0,989) é usada como está; comparativo
   não refeito. Falta ligar a etapa no loop de evolução com
   resultados reais do PoB2.

## Próximo passo exato

Rodar, com o catálogo 1.0.1, a busca mirando a régua padronizada
(crossbow/trap/Cyclone/Infernalist com cota própria, Spirit of the
Primate fora), conferir as campeãs no PoB2 com
`montadora/tools/medir_builds_reais.nim`, e só então atualizar este
ranking. Depois, montar as 10 sementes de reconstrução uma a uma,
cada uma com classe, ascendência, DPS e EHP conferidos.
