# Julgadora retreinada e ascendências fracas atacadas

Rodada autorizada pelo usuário em 2026-12-31: retreinar a
julgadora com as linhas rotuladas novas e atacar as
ascendências fracas do mapa, começando pela Spirit Walker.
Tudo medido no PoB2 0.28.1, régua honesta (Pinnacle,
resistência −60, sem buff manual) com Spirit corrigido.
Previsão da julgadora é filtro, nunca resultado.

## Resposta curta

**A julgadora nova enxerga muito melhor: erro mediano de
DPS no teste caiu de 95,0% para 19,5%.** Ela passou no
critério de promoção declarado antes (erro novo menor que o
antigo no mesmo teste) e foi a julgadora da busca desta
rodada. **A Spirit Walker saiu do empate: 101.974 →
243.142 DPS (+138,4%)**, com 5.770 EHP e Spirit corrigido
+78. Shaman e Chronomancer também saíram do empate;
Acolyte of Chayula segue no teto duro de 10.188.143.

## Inventário das linhas rotuladas novas

Linhas brutas por origem, duplicadas por hash de XML
removidas, únicas separadas em treino/teste (20% de teste
estratificado por origem, separado antes do treino, nunca
treinado nesta rodada):

| Origem | Brutas | Duplicadas removidas | Únicas | Treino | Teste |
|---|---:|---:|---:|---:|---:|
| Distância (existentes) | 129 | 0 | 127 | 102 | 25 |
| Evolução das sementes | 344 | 55 | 289 | 232 | 57 |
| Re-evolução | 230 | 18 | 212 | 170 | 42 |
| Mapa por ascendência | 998 | 292 | 706 | 565 | 141 |
| **Total** | **1.701** | **365** | **1.334** | **1.069** | **265** |

2 linhas da distância são referências antigas sem XML local
e ficaram fora (129 brutas → 127 únicas). Evidência linha a
linha em `linhas-julgadora.tsv` (origem, id, ascendência,
DPS, EHP, conjunto, arquivo, hash do XML).

## Retreino e critério de promoção

Mesma codificação (vocab v24, dim 8.994) e mesma arquitetura
float dim→256→128→2 do caminho existente; a julgadora não
é ternária, então a regra "ternário nasce ternário" não se
aplica a ela. Dataset novo = dataset etapa22 tudo-treino
(6.784 receitas, o mesmo que treinou os pesos antigos) +
1.069 linhas novas de treino = 8.118 receitas, com as 265
de teste marcadas holdout. Ensemble de 5 redes, 300 épocas,
treinador esparso existente, merge dos pesos.

Erro mediano de previsão de DPS no mesmo teste (254 linhas
com DPS > 0), recalculável de `erro-julgadora.tsv`:

| Conjunto | n | Antiga | Nova |
|---|---:|---:|---:|
| Teste total | 254 | 95,0% | **19,5%** |
| Bairro fraco (Spirit Walker, Shaman, Chronomancer, Acolyte) | 50 | 98,0% | **23,4%** |
| Distância | 24 | 66,7% | 42,4% |
| Evolução das sementes | 56 | 98,8% | 19,4% |
| Mapa por ascendência | 132 | 75,2% | 18,6% |
| Re-evolução | 42 | 98,9% | 16,8% |

Critério declarado antes: a nova só substitui a antiga na
busca se o erro mediano dela no teste for menor. 19,5% <
95,0%: **promovida** e usada na evolução abaixo. Referência
anterior bate: a antiga marcava 92,1% de erro mediano no
mapa por ascendência e perto de 99% no bairro Perfect
Strike; aqui, 95,0% no teste novo.

Pesos novos e dataset novo são binários fora do commit de
texto, na cópia de trabalho da rodada
(`~/workspace/julgadora-ascendencias-fracas/trabalho/`):
`pesos-julgadora-nova.bin` (45 MB, SHA-256
`e822fd5d3f0443beb684f53ad6d885d6d0fdbf9cd3b5bee8581dcba5b9d8844b`)
e `dataset-julgadora-nova.bin` (279 MB, SHA-256
`781d5bcb43ddbb62a688a652ce53e0c2a40e3eb313e880bb0d317663941399cd`).
Reproduzir: `montadora/julgadora/README.md`. Virar padrão
oficial da montadora (versão nova na fonte única, anexo de
release) é decisão do usuário; nesta rodada ela é a
julgadora promovida da busca, com pesos declarados.

## Ascendências fracas atacadas

Ordem declarada: Spirit Walker, Shaman, Chronomancer,
Acolyte of Chayula. Por ascendência: 3 gerações, 4.000
receitas julgadas e 24 validadas no PoB por geração
(12.000 julgadas, 72 validadas por ascendência; 48.000
julgadas e 288 validadas no total), seleção diversa, trava
Spirit corrigido ≥ 0, pais = campeã atual do mapa + top
viáveis da rodada anterior. Evidência das 288 candidatas em
`campeas-ascendencias-fracas.tsv`; XMLs das campeãs em
`montadora/builds-xml/fracas-*.xml`.

| Ascendência | Referência | Campeã nossa nova | Distância |
|---|---:|---:|---:|
| Spirit Walker | 101.974 DPS / 5.731 EHP / +83 | **243.142 DPS / 5.770 EHP / +78** | **+138,4%** |
| Shaman | 335.926 / 15.387 / +41 | **437.196 / 511 / +41** | **+30,1%** |
| Chronomancer | 326.948 / 11.201 / +25 | **418.778 / 13.306 / +47** | **+28,1%** |
| Acolyte of Chayula | 10.188.143 / 18.792 / +3 | 10.188.143 / 18.792 / +30 | 0,0% empate |

- **Spirit Walker** (Companion: Starlit Harvester): saiu
  do empate já na geração 1 (232.920) e fechou em 243.142
  na geração 2, platô na 3. O ganho veio de transplante de
  peito de campeã nossa. Erro mediano da julgadora nova nas
  candidatas validadas: 13,7%.
- **Shaman** (Spark): +30,1% de DPS, mas EHP desabou para
  511 — glass cannon declarado, não é build equilibrada.
  Erro mediano da julgadora nas candidatas: 63,4%, o bairro
  onde ela ainda enxerga mal.
- **Chronomancer** (Flameblast): +28,1% com EHP subindo
  junto (11.201 → 13.306). Erro mediano: 23,4%.
- **Acolyte of Chayula** (Dark Consequences): teto duro
  confirmado de novo, nenhuma das 72 candidatas passou de
  10.188.143; variantes empatam com Spirit folgado (+30).
  Erro mediano: 26,2%.

Viáveis com Spirit corrigido ≥ 0: 69 + 70 + 71 + 71 = 281
das 288 validadas; 100% das campeãs entregues com Spirit
corrigido ≥ 0. Tabela por ascendência atualizada nas 4
linhas trabalhadas (`tabela-build-por-ascendencia.tsv`):
agora 21 acima, 1 empate (Acolyte), 5 sem referência ou não
entregues, sem apagar o estado das demais linhas.

## Limites honestos

- A referência de cada ascendência continua sendo a melhor
  existente jogável da amostra de código público permitido,
  não o topo humano real da ascendência.
- Campeãs são descendentes próximos da semente/campeã
  anterior, com transplantes nossos e sem limite de custo.
- Sustentação de mana/vida segue não medida pela régua.
- A julgadora nova ainda erra 19,5% mediano no teste e
  63,4% nas candidatas Shaman; é filtro melhor, não juiz.
- O teste é das linhas novas; desempenho em bairro nunca
  visto (skill nova de patch, por exemplo) segue sem prova.
- Tactician, Assassin e Abyssal Lich continuam na fila do
  mapa, fora desta rodada.
