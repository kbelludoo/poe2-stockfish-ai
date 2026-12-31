# Build por classe e ascendência (2026-12-31)

## Resposta em linguagem simples

O catálogo do PoB2 0.28.1 tem **10 classes e 27 ascendências**.
Entregamos campeã nossa funcional, DPS > 0 e Spirit corrigido ≥ 0,
em **24 das 27**. Referência existente jogável com DPS > 0 existe
em **22**; comparáveis os dois lados em **22**. Nas 22 comparáveis:
**18 acima, 4 empates em 0,0%**, 0 perto (dentro de 10% abaixo)
e 0 longe (mais de 10% abaixo) da melhor existente jogável da
mesma ascendência.

Ressalva central, sem maquiagem: a referência de cada ascendência
é a própria semente da evolução — a melhor existente jogável que
coletamos de código público permitido. "Acima" significa que a
evolução melhorou a semente em 2 gerações; não prova que passamos
do topo humano real daquela ascendência, porque a amostra é a que
o código público permitiu coletar e a ladder inteira segue sem
medição. Em 4 ascendências a evolução só empatou com a semente
(Spirit Walker, Shaman, Chronomancer e Acolyte of Chayula, 0,0%),
com XML diferente do da semente e mudança declarada: Spirit Walker
desligou grupo de skill, Shaman desligou grupo, Chronomancer
transplantou peito de campeã nossa e Acolyte trocou suporte e
desligou grupo. Empate de DPS não é cópia.

## Como foi feito

- Catálogo enumerado dos dados do PoB2 (`TreeData/1_0/tree.json`):
  Ranger (Deadeye, Pathfinder), Huntress (Amazon, Spirit Walker,
  Ritualist), Warrior (Titan, Warbringer, Smith of Kitava),
  Duelist (Master at Arms, Knight), Mercenary (Tactician,
  Witchhunter, Gemling Legionnaire), Druid (Oracle, Shaman),
  Witch (Infernalist, Blood Mage, Lich, Abyssal Lich), Sorceress
  (Stormweaver, Chronomancer, Disciple of Varashta), Shadow
  (Assassin, Infiltrator), Monk (Martial Artist, Invoker,
  Acolyte of Chayula). Total: 27 ascendências.
- Por ascendência trabalhada: semente = melhor existente jogável
  da mesma ascendência; 2 gerações de evolução com a máquina
  existente, 3.000 receitas julgadas e 16 validadas no PoB por
  geração, seleção diversa, trava de Spirit corrigido ≥ 0.
  Blood Mage reaproveita a campeã da re-evolução anterior
  (5 gerações, 20.750.712 DPS). Knight e Infiltrator partiram da
  melhor existente medida mesmo sem referência jogável (Spirit
  corrigido −42 e −64 na semente) e entregaram campeã viável.
- Totais desta rodada: 24 ascendências evoluídas, 144.000 receitas
  julgadas, 768 validações no PoB, 694 viáveis com Spirit
  corrigido ≥ 0. Erro mediano da julgadora nas candidatas com
  DPS > 0: 92,1% — ela segue cega em bairro novo e serve só de
  filtro grosseiro; quem decide é a validação no PoB.
- Conferência final: os 24 XMLs de campeã remedidos no PoB na
  régua honesta, números exatos contra a tabela e 0 com Spirit
  corrigido negativo. Validação em pedaços de 16 por geração e
  ascendência, 1 processo por vez, resultado gravado linha a linha. Referências conhecidas remedidas exatas:
  semente Perfect Strike 14.321.242/10.212/Spirit corrigido +8,
  campeã Blood Mage 20.750.712/119.901/+15, Dark Consequences
  10.188.143/18.792/+3. Diferença 0%.

## Tabela por ascendência

DPS na régua honesta; distância = nossa contra a melhor existente
jogável da mesma ascendência. EHP e Spirit de cada lado estão no
TSV `tabela-build-por-ascendencia.tsv` (27 linhas, 1 por
ascendência do catálogo).

| Classe/Ascendência | Existente (DPS) | Nossa (DPS) | Distância % | Estado |
|---|---:|---:|---:|---|
| Ranger/Deadeye | 46.274 | 53.558 | 15,7 | comparável |
| Ranger/Pathfinder | 446.343 | 852.991 | 91,1 | comparável |
| Huntress/Amazon | 44.813 | 46.190 | 3,1 | comparável |
| Huntress/Spirit Walker | 101.974 | 101.974 | 0,0 | comparável (empate) |
| Huntress/Ritualist | 24.287 | 32.642 | 34,4 | comparável |
| Warrior/Titan | 578.059 | 778.056 | 34,6 | comparável |
| Warrior/Warbringer | 295.197 | 327.625 | 11,0 | comparável |
| Warrior/Smith of Kitava | 53.150 | 84.408 | 58,8 | comparável |
| Duelist/Master at Arms | 21.922 | 27.444 | 25,2 | comparável |
| Duelist/Knight | — | 1.367 | — | sem referência jogável |
| Mercenary/Tactician | — | — | — | sem referência jogável e não entregue (DPS 0 na régua) |
| Mercenary/Witchhunter | 279.023 | 486.401 | 74,3 | comparável |
| Mercenary/Gemling Legionnaire | 1.196.698 | 1.298.820 | 8,5 | comparável |
| Druid/Oracle | 1.062 | 1.933 | 82,0 | comparável |
| Druid/Shaman | 335.926 | 335.926 | 0,0 | comparável (empate) |
| Witch/Infernalist | 284.362 | 409.042 | 43,8 | comparável |
| Witch/Blood Mage | 14.321.242 | 20.750.712 | 44,9 | comparável |
| Witch/Lich | 31.317 | 43.478 | 38,8 | comparável |
| Witch/Abyssal Lich | — | — | — | sem referência e não entregue |
| Sorceress/Stormweaver | 236.428 | 336.831 | 42,5 | comparável |
| Sorceress/Chronomancer | 326.948 | 326.948 | 0,0 | comparável (empate) |
| Sorceress/Disciple of Varashta | 32.896 | 33.782 | 2,7 | comparável |
| Shadow/Assassin | — | — | — | sem referência e não entregue |
| Shadow/Infiltrator | — | 394.360 | — | sem referência jogável |
| Monk/Martial Artist | 10.916 | 11.260 | 3,2 | comparável |
| Monk/Invoker | 345.931 | 367.287 | 6,2 | comparável |
| Monk/Acolyte of Chayula | 10.188.143 | 10.188.143 | 0,0 | comparável (empate) |

## Leitura do mapa

- Maiores saltos sobre a semente: Pathfinder +91,1%, Oracle
  +82,0% (sobre referência fraca de 1.062 DPS), Witchhunter
  +74,3%, Smith of Kitava +58,8% e Blood Mage +44,9% sobre a
  semente mais forte da amostra.
- Empates em 0,0%: Spirit Walker (a classe do usuário segue
  fraca na busca — 2 gerações não passaram dos 101.974 DPS da
  semente), Shaman, Chronomancer e Acolyte of Chayula (teto duro
  já conhecido da Dark Consequences).
- Sem referência jogável: Knight e Infiltrator entregaram campeã
  viável a partir de semente não jogável. Na Infiltrator, fechar
  o Spirit custou caro: campeã viável de 394.360 DPS contra
  1.477.173 DPS da semente com Spirit corrigido −64.
- Não entregues: Assassin e Abyssal Lich — nenhuma build
  existente dessas ascendências no material coletado, sem semente
  para evoluir. Fila restante nomeada: essas 2, dependentes de
  semente nova permitida ou de campeã nossa próxima adaptada.
  Com a Tactician, a fila restante nomeada tem 3 ascendências.
- Tactician: referência e candidatas com DPS 0 na régua (skill
  Malice não pontua DPS no PoB padronizado); não conta como
  referência jogável nem como campeã entregue. Fila restante:
  Tactician, Assassin e Abyssal Lich.

## Testes

- `mapa_ascendencias`: **9/9 ok**, exit 0 (slug, distância, faixas).
- `evoluir_sementes`: **15/15 ok**, exit 0.
- `medir_distancia`: **17/17 ok**, exit 0 (correção de Spirit).
- Linhas da tabela = 27 = total do catálogo; Spirit corrigido
  ≥ 0 em 24/24 campeãs remedidas.

## Limites honestos

- Referência é a melhor existente jogável da amostra permitida
  (código público), não o topo real do jogo; em várias
  ascendências a referência é fraca (Oracle 1.062 DPS, Martial
  Artist 10.916, Master at Arms 21.922), então "acima" ali vale
  pouco como prova de força.
- Campeãs são descendentes próximos das sementes com transplantes
  de itens de campeãs nossas e sem limite de custo; não são builds
  montadas do zero nem têm preço estimado.
- Sustentação de mana/vida continua não medida pela régua; EHP é o
  da régua padronizada.
- XML de build de terceiro ficou fora do git; só medição,
  relatório e XMLs das campeãs nossas nesta branch.
