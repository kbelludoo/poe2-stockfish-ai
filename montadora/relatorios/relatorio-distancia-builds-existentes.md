# Distância contra as builds tops já existentes (2026-12-31)

Branch `muse/distancia-builds-existentes`, sem merge e sem release.
Evidência bruta nesta pasta: `medicao-distancia-builds-existentes.tsv`
(1 linha por build medida) e
`fontes-distancia-builds-existentes.tsv` (origem, ID público, hash e
status de cada candidato). Programas em Nim puro em
`montadora/distancia/` (coletar, medir, analisar, variante jogável).
XML de build de terceiro **não** subiu: ficou só na pasta local da
coleta. O que sobe é fonte, ID público, hash, medição e este relatório.

## Resumo leigo: a distância era maior do que a amostra antiga mostrava

Na amostra antiga, a melhor build existente medida fazia
**2.007.028 DPS** na régua honesta, e nossa Deadeye jogável
(2.457.864 DPS) estava **+22,5%** na frente dela. Parecia que a gente
já tinha passado das tops existentes.

Ampliando a amostra com **124 builds existentes novas**, apareceram
tops bem maiores na **mesma régua** (PoB2 0.28.1, boss Pinnacle,
resistência -60, sem buff manual):

| Build existente | DPS | EHP | Spirit |
|---|---:|---:|---:|
| Witch/Blood Mage Perfect Strike nv92 (GitHub público) | **14.321.242** | 10.212 | -92 |
| Monk/Acolyte of Chayula Dark Consequences nv97 (YouTube) | **10.188.143** | 18.792 | +3 |
| Monk/Acolyte of Chayula Dark Consequences nv97 (YouTube) | 6.792.095 | 18.792 | +3 |
| Monk/Acolyte of Chayula Lightning Spear nv95 (guia) | 2.689.322 | 10.229 | +6 |
| Ranger/Deadeye Snipe nv95 (referência antiga) | 2.007.028 | 17.731 | -157 |
| Witch/Blood Mage Shattering Spite nv100 (referência antiga) | 1.995.452 | **241.923** | -218 |

Ou seja: **em DPS puro estamos longe de novo.** Nossa Deadeye jogável
(2.457.864 DPS / 21.835 EHP / Spirit +2) está **-82,8%** abaixo da
melhor existente medida (14.321.242) e **-75,9%** abaixo da melhor
existente com Spirit fechado (Dark Consequences, 10.188.143, Spirit
+3). A amostra antiga é que era pequena: o teto real mora bem acima
dos 2 milhões.

O outro lado, também medido: a build existente **típica** é fraca
perto das nossas. Nas 124 novas, a mediana é **51.265 DPS** e
**11.856 EHP**; só **7** passam de 1 milhão de DPS e **42** passam de
100 mil. A gente já ganha da maioria com folga; o buraco é o topo,
como antes — só que o topo é mais alto do que a gente sabia.

## Dano e defesa juntos (fronteira)

A fronteira dano+defesa das existentes (novas + referências) tem só
3 builds não-dominadas:

- Blood Mage Perfect Strike: 14.321.242 DPS / 10.212 EHP
- Acolyte of Chayula Dark Consequences: 10.188.143 DPS / 18.792 EHP
- Blood Mage Shattering Spite: 1.995.452 DPS / 241.923 EHP

Nossa Deadeye jogável (2.457.864 / 21.835) **não é dominada** por
nenhuma delas: tem menos dano que as duas primeiras, mas mais defesa
(+16,2% de EHP contra a Dark Consequences), e mais dano que a
Shattering Spite (+23,2%), com muito menos defesa (-91,0% de EHP).
Ela está na fronteira, mas no canto de dano baixo da fronteira.

Nossa Blood Mage Plasma Blast (1.517.132 DPS / 118.906 EHP /
Spirit -148) **é dominada** pela Shattering Spite existente: -24,0%
de DPS e -50,8% de EHP contra a mesma build. Em build equilibrada, a
melhor existente continua bem na frente.

Spirit: 93 das 124 existentes novas também medem Spirit negativo
nesta régua, incluindo a topo de 14,3 milhões (-92) e a Shattering
Spite (-218). Spirit negativo não é defeito só nosso; mas a topo
jogável com Spirit fechado existe e faz 10,2 milhões, então a régua
cobrar Spirit ≥ 0 continua sendo o caminho certo.

## Como foi coletado (só código público permitido)

- **GitHub público** (busca de código do conector oficial): consultas
  por extensão (`md` com 3 páginas, `json`, `txt`, `csv`, `html`) e
  por ascendência do PoE2 (Blood Mage, Infernalist, Titan,
  Chronomancer, Stormweaver, Invoker, Gemling, Tactician, Witchhunter,
  Warbringer, Ritualist, Amazon, Deadeye, Oracle, Shaman, Lich),
  atrás de IDs `pobb.in/<id>` já publicados: **240 IDs únicos** de
  12 caracteres.
- **Busca web** atrás de ID publicado em fórum oficial, descrição de
  vídeo do YouTube e guia/comunidade que publica o código:
  **42 IDs** (9 fórum oficial, 29 YouTube, 4 guia). ID que só aparecia
  em página do Mobalytics foi deixado fora.
- **pobb.in**: o `robots.txt` lido em 2026-12-31 proíbe `/api/`,
  `/pob/`, `/*/raw$`, `/*/json$`, `/*/xml$`, `/login` e `/oauth2/*`.
  Esta coleta **não** usou `/raw` (caminho das coletas anteriores):
  baixou a página pública `https://pobb.in/<id>`, que o robots
  permite, e leu o código do campo "Path of Building buildcode" que a
  própria página mostra, a 1 requisição a cada 2 s, com agente
  identificado e parada no primeiro 429/403 (não ocorreu). Sem
  enumeração do site: só ID já publicado por terceiro.
- Fora, como sempre: API fechada do poe.ninja, coleta de
  Maxroll/Mobalytics, contornar robots/login/paywall/limite.

### Contagens, fechando a conta

Candidatos únicos: **281** (240 do GitHub + 42 da web - 1 repetido
entre as duas fontes).

| Destino | Quantidade |
|---|---:|
| Duplicadas já medidas (58 + 20 + 6 anteriores) | 24 |
| Já descartadas não-PoE2 na coleta anterior (não rebaixadas) | 24 |
| **Novas PoE2 baixadas e medidas** | **124** |
| Descartadas não-PoE2 nesta coleta | 106 |
| Falhas de download (404, ID falso em código) | 3 |
| Duplicadas por hash de conteúdo | 0 |
| Não tentadas (parada por limite) | 0 |
| **Total** | **281** |

Novas por fonte: GitHub público 82, YouTube 29, fórum oficial 9,
guia 4. Meta era ≥ 50 novas únicas: **124**, mais que o dobro.

Medição: 124 novas + 2 referências existentes + 3 nossas =
**129 builds, 129 medidas com sucesso, 0 falhas** no PoB2. DPS zero
em 9 novas (skill principal sem dano no PoB, ex.: suporte/utility
como principal); elas ficam no TSV e fora do topo.

## Remedição das referências (mesma rodada, mesma régua)

Bateu exato com o registrado, diferença **0,0%** nas quatro:

- Externa topo antiga Deadeye Snipe: **2.007.028 DPS** (registrado
  2.007.028), EHP 17.731, Spirit -157.
- Blood Mage Shattering Spite: **1.995.452 DPS / 241.923 EHP**
  (registrado igual), Spirit -218.
- Nossa Deadeye jogável (sem Rhoa Mount e Ghost Dance):
  **2.457.864 DPS / 21.835 EHP / Spirit +2** (registrado igual).
- Nossa Blood Mage Plasma Blast: **1.517.132 DPS / 118.906 EHP**
  (registrado igual), Spirit -148.

As 4 novas do topo também foram remedidas uma segunda vez e
reproduziram o número exato (14.321.242; 10.188.143; 6.792.095;
2.689.322).

## Onde a coleta bateu no limite permitido

- pobb.in não tem listagem e os IDs são aleatórios: **não existe
  varrer "todas as builds do pobb.in"** dentro das regras. Só entra
  ID que terceiro já publicou em lugar permitido.
- Busca de código do GitHub só mostra o trecho do arquivo onde o ID
  aparece; arquivo com muitos IDs pode esconder parte deles fora do
  trecho. Consultas foram fatiadas e paginadas, mas não é o GitHub
  inteiro.
- Fórum oficial, YouTube e guias entraram só pelo que a busca web
  mostrou em trecho público; não houve varredura de fórum, canal ou
  site de guia.
- poe.ninja (API fechada), Maxroll e Mobalytics (coleta proibida)
  ficaram fora, como combinado. É lá que mora boa parte do topo da
  ladder, então **a ladder inteira do jogo continua sem medição
  nossa**: o que medimos é o topo das builds existentes de código
  público permitido que alcançamos, não o topo absoluto do jogo.
- Sustentação de mana/vida continua fora da régua; DPS/EHP/Spirit é
  o que foi medido.

## Leitura honesta

Antes desta rodada a gente achava que tinha passado das tops
existentes em DPS. Não passou: a amostra era pequena. Com 124 builds
existentes novas, o topo medido subiu de 2,0 para **14,3 milhões** de
DPS (10,2 milhões com Spirit fechado), e nossa campeã jogável está
**-75,9%** abaixo desse topo jogável. Em dano+defesa juntos ela está
na fronteira, mas no canto fraco dela; e nossa build equilibrada
perde nos dois números para a melhor existente equilibrada.

O próximo salto da montadora tem nome agora: as sementes novas de
Dark Consequences (Acolyte of Chayula) e Perfect Strike (Blood Mage)
são o bairro onde o teto real mora, do mesmo jeito que as sementes de
2 milhões eram o bairro anterior. Evoluir a partir delas, com a régua
cobrando Spirit ≥ 0, é o caminho medido — não impressão.

## Testes

Programas Nim da rodada, modo `teste`, exit 0:
`coletar_existentes` 5/5, `medir_distancia` 7/7,
`analisar_distancia` 8/8, `gerar_variante_jogavel` 3/3.
Coleta exit 0 com a conta fechando (281 = soma das partes); medição
em pedaços de 15 (a máquina estava dividida com outra rodada e a
medição inteira morreu uma vez por falta de memória; o medidor passou
a gravar linha a linha e os pedaços fecharam 129/129, exit 0 em cada
pedaço). Sem merge, sem release, 0 XML de terceiro, 0 segredo,
0 binário, 0 peso e 0 dataset no commit.
