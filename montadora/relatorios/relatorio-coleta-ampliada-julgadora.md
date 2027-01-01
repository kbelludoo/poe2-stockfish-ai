# Coleta ampliada, mapa remediado e retreino da julgadora

Fatia 2 da fila autorizada pelo usuário em 2026-12-31, executada
em 2027-01-01. Tudo medido no PoB2 0.28.1, régua honesta
(Pinnacle, resistência −60, sem buff manual) com Spirit
corrigido da campanha. Previsão da julgadora é filtro, nunca
resultado.

## Resposta curta

**Entraram 63 builds existentes novas únicas medidas** (meta:
pelo menos 60), só de código público permitido. Com a amostra
maior, **o mapa por ascendência mudou de verdade: de 21 acima,
1 empate e 0 abaixo, foi para 15 acima, 1 empate e 7 abaixo**
(23 comparáveis). Ou seja: em 7 ascendências apareceu build
existente jogável mais forte que a nossa campeã — a amostra
anterior era pequena e escondia isso. Também ganhamos
referência onde não havia: Knight (comparável, estamos acima),
Tactician e Assassin (referência existe, ainda não temos campeã
nossa nessas duas). Abyssal Lich e Infiltrator seguem sem
referência jogável na amostra. **A julgadora retreinada passou
no critério declarado antes: erro mediano de DPS de 34,8%
(atual) para 15,1% (candidata) no mesmo holdout novo —
promovida.**

## Inventário anterior e coleta nova

Antes desta rodada havia **208 builds existentes únicas já
medidas**: 84 das rodadas antigas (58 + 20 + 6; a quebra por
fonte dessas 84 não ficou registrada nas rodadas antigas) e
124 da rodada distância (GitHub 82, YouTube 29, fórum oficial
9, guia 4), além de 167 IDs descartados anteriores (não-PoE2
ou falha).

Coleta nova, só fonte permitida: busca de código do GitHub em
fatias novas (páginas seguintes das extensões já buscadas,
extensões novas e as ascendências que faltavam) e IDs
publicados em descrição de vídeo do YouTube, fórum oficial e
guia com código. pobb.in só por ID público já publicado,
página pública `https://pobb.in/<id>`, 1 requisição a cada 2
segundos, sem parada por limite. O `robots.txt` do pobb.in foi
relido em 2027-01-01 (via FloppyURL): proíbe `/api/`, `/pob/`,
`/*/raw$`, `/*/json$`, `/*/xml$`, `/login` e `/oauth2/*`; a
página pública da build não está proibida e foi o único
caminho usado. **0 coleta de poe.ninja, Maxroll e
Mobalytics.**

| Conta | Número |
|---|---:|
| Candidatos únicos encontrados | 377 |
| Já medidas antes (duplicadas por ID) | 87 |
| Descartadas em rodada anterior | 89 |
| IDs novos tentados | 201 |
| Não-PoE2 descartadas | 135 |
| Falhas (404) | 3 |
| **Builds novas PoE2 baixadas e medidas** | **63** |

Fecha: 87 + 89 + 201 = 377; 63 + 135 + 3 = 201. Duplicadas
por hash do XML contra as rodadas anteriores: 0. Tentativas
novas por fonte: GitHub 160, YouTube 33, guia 4, fórum
oficial 4. Novas por fonte: **YouTube 33, GitHub 25, guia 4,
fórum oficial 1**.
A fonte que mais rendeu build PoE2 de verdade foi descrição de
vídeo; a busca de código do GitHub trouxe muito PoE1 junto
(132 não-PoE2 em 160 tentativas novas).

Medição em 3 pedaços de 21 builds, resultado gravado linha a
linha no TSV de cada pedaço (checkpoint por pedaço), limite
de memória declarado de **2 GB por pedaço** — pico de RSS
medido na conferência de um pedaço inteiro abaixo desse
limite (pico medido de 1.108 MB de RSS num pedaço de 21, remedido idêntico). **63 de 63 medidas
com sucesso**, 38 jogáveis (DPS > 0 e
Spirit corrigido ≥ 0), 6 sem ascendência escolhida. Evidência:
`fontes-coleta-ampliada.tsv` (fonte, ID, hash, status de cada
candidato) e `medicao-coleta-ampliada.tsv` (DPS, EHP e Spirit
corrigido por build). XML de terceiro fora do git.

Topo das novas: Ritualist Spark **36.337.802 DPS / 37.255 EHP /
Spirit corrigido 0** (GitHub, nível 100; remedida uma segunda
vez, número idêntico — mas o Spirit só fecha com a correção
de +100 da campanha, Spirit medido −100). Depois Infernalist
Elemental Discharge 1.608.607 DPS e Gemling Flameblast
1.413.236 DPS.

## Mapa por ascendência remediado

Mesma regra de antes: referência é a melhor existente jogável
da amostra permitida na mesma ascendência. Nossa campeã é a do
mapa anterior, com a Spirit Walker atualizada para a campeã
jogável da fatia 1 (245.418 DPS / 16.230 EHP / Spirit +11).
Tabela completa em `mapa-por-ascendencia-coleta-ampliada.tsv`.

**Antes: 21 acima, 1 empate, 0 abaixo (22 comparáveis).**
**Depois: 15 acima, 1 empate, 7 abaixo (23 comparáveis)**,
2 sem referência (Abyssal Lich, Infiltrator) e 2 com
referência mas sem campeã nossa (Tactician, Assassin).

Referência nova que passou da nossa campeã, com os dois lados:

| Ascendência | Referência nova | Nossa campeã | Distância |
|---|---:|---:|---:|
| Ritualist | 36.337.802 DPS / 37.255 EHP / +0 | 32.642 / 23.658 / +17 | −99,9% |
| Infernalist | 1.608.607 / 16.445 / +6 | 409.042 / 9.452 / +9 | −74,6% |
| Martial Artist | 280.604 / 14.833 / +10 | 11.260 / 22.812 / +0 | −96,0% |
| Master at Arms | 214.121 / 42.625 / +0 | 27.444 / 14.060 / +0 | −87,2% |
| Smith of Kitava | 174.644 / 17.331 / +4 | 84.408 / 12.558 / +138 | −51,7% |
| Deadeye | 105.149 / 11.705 / +18 | 53.558 / 5.136 / +2 | −49,1% |
| Gemling Legionnaire | 1.413.236 / 21.044 / +2 | 1.298.820 / 11.344 / +59 | −8,1% |

Referências novas que não nos passaram: Knight 967 DPS
(nossa 1.367, +41,4% — ascendência que ganhou referência e
ficou comparável). Tactician ganhou referência de 71.104 DPS
/ 12.151 EHP / Spirit +5 e Assassin de 779.252 DPS / 27.888
EHP / Spirit +7; nessas duas ainda não temos campeã nossa, é
a fatia 3 da fila — agora com semente permitida achada para as
duas. Abyssal Lich segue sem semente jogável na amostra.

Leitura honesta: nossas campeãs foram evoluídas a partir da
melhor semente da amostra pequena; onde a amostra cresceu e
achou build existente mais forte, ficamos abaixo. Isso não
piora as campeãs — melhora a régua. As próximas evoluções
dessas 7 ascendências têm semente nova e mais forte para
partir.

## Retreino da julgadora

Critério de promoção declarado **antes** de treinar: holdout
fixo de 20% estratificado por origem, com semente
determinística declarada — a ordem é pelo hash SHA-1 do XML
dentro de cada origem (sem gerador aleatório), posições
4,9,14,... — separado antes
do treino; julgadora atual medida nesse mesmo holdout como
linha de base; candidata só promove se o erro mediano de DPS
dela no holdout (linhas com DPS > 0) for **estritamente
menor** que o da atual no mesmo holdout.

Linhas novas rotuladas: coleta ampliada 63 + ascendências
fracas 288 + Spirit Walker jogável 152 = 503 brutas; 9
excluídas por hash já treinado na rodada anterior e 23
duplicadas internas removidas: **471 únicas, 378 de treino e
93 de holdout** (91 com DPS > 0). Dataset da candidata:
8.118 receitas do dataset atual (as 265 de holdout da rodada
anterior entram como treino nesta, declarado) + 471 novas =
8.589, holdout novo de 93 marcado e fora do treino (treino
8.496). Mesma codificação (vocab v24, dim 8.994), mesma
arquitetura float dim→256→128→2, ensemble de 5 redes, 300
épocas, caminho existente. Evidência linha a linha em
`linhas-julgadora-coleta-ampliada.tsv` e
`erro-julgadora-coleta-ampliada.tsv`.

Julgadora atual neste holdout novo: **erro mediano de DPS de
34,8%** (n=91; por origem: coleta ampliada 66,8% n=11,
ascendências fracas 30,7% n=53, Spirit Walker jogável 28,6%
n=27). É um holdout mais difícil que o da rodada anterior
(19,5% lá), porque concentra bairro fraco e build existente
nova, que é onde ela enxerga pior.

**A candidata passou no critério: erro mediano de DPS de
15,1% contra 34,8% da atual no mesmo holdout (n=91) —
promovida.** Por origem: ascendências fracas 30,7% → 16,2%
(n=53), Spirit Walker jogável 28,6% → 7,0% (n=27), coleta
ampliada 66,8% → 64,1% (n=11). Bairro fraco: 29,9% → 12,5%
(n=82). Leitura honesta: ela aprendeu bem o bairro das nossas
candidatas, mas continua enxergando mal build existente nova
de fora (64,1% em 11 linhas) — amostra de existentes no
treino ainda é pequena perto da variedade real.

Treino das 5 redes (300 épocas, seed-offset 0–4) rodou em
sandbox Daytona de 1 núcleo, uma rede por vez, depois de o
treino local ser interrompido por reinício da VM e disputa de
CPU com outra frente; mesmo binário Nim, mesmo dataset, exit
0 nas 5. Erro de holdout por rede: 13,1 / 16,3 / 16,9 / 17,5 /
12,0%. Pesos da candidata promovida:
`pesos-julgadora-candidata.bin` (45 MB, SHA-256
`e9a089ebcf7defacf643f1de367217d930bf69cddcdca660aea0b648c8f86887`)
e dataset `dataset-coleta-ampliada.bin` (295 MB, SHA-256
`0ad7bb7ac39e0e1916b2505331afc2ac08f1dc2ead41d36dda72acc6c2fb030c`),
fora do git, na cópia de trabalho da rodada. Virar padrão
oficial da montadora é decisão do usuário; nesta rodada ela é
a julgadora promovida pelo critério declarado, com pesos
declarados.

## Limites honestos

- A referência de cada ascendência é a melhor existente
  jogável da **amostra de código público permitido**, não o
  topo humano real da ascendência. Amostra maior, ainda
  amostra.
- A Ritualist de 36,3M DPS só é jogável com a correção de
  Spirit da campanha (+100); sem ela, Spirit −100. Custo dela
  não foi medido, e sustentação de mana/vida segue fora da
  régua para todas.
- Nossas campeãs seguem descendentes das sementes, sem limite
  de custo; as 7 ascendências abaixo pedem re-evolução a
  partir das sementes novas, que é trabalho de outra fatia.
- Tactician e Assassin agora têm semente permitida; Abyssal
  Lich continua sem semente jogável nesta amostra.
- Pesos e dataset binários fora do commit de texto, na cópia
  de trabalho da rodada
  (`~/workspace/coleta-ampliada-julgadora/trabalho/`), hashes
  declarados acima. Virar padrão oficial é decisão do usuário.
- Testes Nim exit 0: coletar_existentes 5/5, medir_distancia
  17/17, analisar_coleta_ampliada 7/7, montar_linhas_julgadora
  1/1, retreinar_julgadora 5/5. Código novo em
  `montadora/coleta_ampliada/` (Nim puro, 0 Python novo).
