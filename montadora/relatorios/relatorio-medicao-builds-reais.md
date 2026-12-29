# Medição com builds reais — externas vs nossas campeãs

## Resumo leigo

Você vê build de milhões porque a configuração do PoB delas está marcada
a favor: inimigo chocado/ignitado, buffs ligados, boss no modo fácil.
Medimos as 58 builds reais baixadas do pobb.in e as nossas 472 campeãs
únicas das etapas 16/17 no mesmo PoB, de dois jeitos: como vieram, e
com uma configuração única e honesta pra todas.

Resultado: na configuração delas, 6 externas passam de 1 milhão e a
maior marca 2,84 milhões. Na configuração honesta, só **1** continua
acima de 1 milhão (1,10 milhão) e a maior cai pra esse valor. Nossa
campeã cai de 576.810 pra 460.840 na mesma régua. Ou seja: parte do
milhão é configuração, parte é real — a melhor build real continua
cerca de 2,4× nossa campeã na régua honesta, mas a build real típica
(mediana) é **mais fraca** que nossa campeã típica: 30.665 contra
101.485 de DPS na régua honesta. Estamos no caminho; falta o topo.

## Como foi medido

- PoB2 headless local (mesmo motor das etapas), ferramenta Nim
  `~/workspace/poe2-stockfish-linux/tools/medir_builds_reais.nim`,
  análise em `medicao-builds-reais/analisar_medicao.nim`, dados brutos
  em `medicao-builds-reais/shard{0..3}.tsv` + `analise.txt`.
- Externas: 58 XMLs de `etapa16/builds-externas/pobb/` (código público
  de importação, fontes em `fontes.tsv`). Campeãs: XMLs das etapas
  16/17 deduplicados por conteúdo — 472 únicas, 83 duplicadas
  ignoradas. Nível mediano 94 nos dois grupos.
- **Original**: XML como veio, com a configuração do autor.
- **Padronizada** (declarada): `enemyIsBoss=Pinnacle`,
  `resistancePenalty=-60` (endgame), nenhuma condição/multiplicador/
  buff manual ligado; mantidas só as recompensas de quest do ConfigSet
  ativo (progresso permanente do personagem). Nível, árvore, itens,
  gemas e skill principal intactos.
- DPS = `effectiveDps` do bridge (máximo entre player/minion, mesma
  métrica das etapas). **0 builds falharam ao carregar**, nas duas
  configurações. DPS zero: 6 externas e 4 campeãs (skill principal sem
  dano no PoB, ex. suporte/utility como principal).

## Distribuição

| grupo | config | mediana DPS | p75 | p90 | máx | ≥1M | ≥100k | mediana EHP | máx EHP |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|
| externas (58) | original | 59.438 | 361.099 | 1.076.222 | 2.844.055 | 6 | 25 | 15.298 | 807.422 |
| externas (58) | padronizada | 30.665 | 124.489 | 366.625 | 1.102.569 | 1 | 19 | 14.552 | 443.507 |
| campeãs (472) | original | 125.681 | 259.090 | 398.514 | 576.810 | 0 | 314 | 10.755 | 221.334 |
| campeãs (472) | padronizada | 101.485 | 152.217 | 255.682 | 460.840 | 0 | 244 | 10.755 | 221.334 |

Razão padronizada/original por build (DPS original ≥10k): externas
mediana **0,607** (p25 0,244) — a configuração infla a típica em ~1,6×
e as piores em 4×+; campeãs mediana **1,000** (p25 0,550) — metade das
nossas já estava sem condição manual, porque herdou configuração
mínima ou a condição não afetava a skill.

## Topo

Externas, original → padronizada:

1. Monk/Invoker Comet nv93: 2.844.055 → 366.625
2. Sorceress/Chronomancer Flameblast nv95: 2.190.925 → 805.032
3. Huntress/Amazon Twister nv97: 2.044.484 → 88.331
4. Witch/Blood Mage Coiling Bolts nv96: 1.985.888 → **1.102.569** (única ≥1M na régua honesta, EHP 231.171)
5. Mercenary/Gemling Shield Wall nv100: 1.112.103 → 670.943 (EHP 443.507)

Campeãs, original → padronizada:

1. Sorceress/Chronomancer Flameblast: 576.810 → 221.158
2. Warrior/Titan Oil Barrage: 553.008 → **460.840** (topo na régua honesta)
3. Witch/Blood Mage Coiling Bolts: 544.922 → 300.919 (EHP 199.565)
4. Mercenary/Tactician Fragmentation Rounds: 522.794 → 124.615
5. Huntress/Amazon Twister: 520.383 → 32.803

9 externas passam nossa campeã na configuração original; 4 passam na
padronizada. Detalhe honesto: nossas campeãs de Flameblast/Coiling
Bolts/Twister descendem dessas mesmas sementes externas — a evolução
já está trabalhando no bairro certo, mas ainda não alcança o teto da
semente original na régua honesta.

## Build do vídeo (reconstrução, não original)

Mercenary/Gemling Legionnaire Incendiary Shot + Oil Grenade, sem PoB
na descrição; Mobalytics e poe.ninja fora por termos/API fechada, nada
coletado. Receita equivalente montada com nosso catálogo a partir de
doador público já baixado, edições e limites declarados em
`etapa16/builds-externas/reconstrucao-video/README.md`. Rotulada no
PoB: **1.898,5 DPS / 3.827,0 EHP** — fraca, valor é diversidade de
receita. Entrou como semente no dataset `receitas-v19` (11.900
receitas, 11.581 rotuladas, dim 7.410).

## Leitura

- Milhão de site = configuração favorável + build de topo real. Na
  régua honesta sobra 1 build ≥1M entre 58 reais.
- Nossa mediana já supera a mediana real nas duas réguas; o buraco é
  o topo (460.840 contra 1.102.569) e EHP mediano (10.755 contra
  14.552).
- Próximo passo natural: evoluir mirando a régua padronizada (fitness
  sem condição manual) e ensinar a julgadora nas sementes externas,
  que é onde o teto real mora.

Sem push/merge/release; nada apagado. Um shard da medição morreu por
OOM com 4 processos paralelos e foi refeito sozinho; resultado final
completo, 530/530 builds nas duas configurações.
