# Distância contra builds existentes públicas (2026-12-31)

Mede o quanto a montadora está longe das builds tops **já existentes**,
ampliando a amostra de builds existentes de código público permitido e
medindo todas na mesma régua honesta das nossas campeãs: PoB2 0.28.1,
boss Pinnacle, resistência -60, sem buff ou condição manual, com
Spirit não reservado declarado por build.

Relatório e evidência em `montadora/relatorios/`:
`relatorio-distancia-builds-existentes.md`,
`medicao-distancia-builds-existentes.tsv` (1 linha por build) e
`fontes-distancia-builds-existentes.tsv` (origem, ID público, hash,
status de cada candidato). XML de terceiro **não** sobe: fica só na
pasta local da coleta.

## Fontes permitidas (e só elas)

- Busca de código do GitHub (conector oficial), consultas fatiadas por
  extensão (`md`, `json`, `txt`, `csv`, `html`, com paginação) e por
  ascendência do PoE2, atrás de IDs `pobb.in/<id>` já publicados.
- IDs publicados em fórum oficial, descrição de vídeo do YouTube e
  guia/comunidade que publica o código, achados por busca web.
- pobb.in: o `robots.txt` (lido em 2026-12-31) proíbe `/api/`, `/pob/`,
  `/*/raw$`, `/*/json$`, `/*/xml$`, `/login` e `/oauth2/*`. Esta coleta
  **não** usa `/raw` (caminho das coletas anteriores): baixa a página
  pública `https://pobb.in/<id>`, que o robots permite, e lê o código
  do campo "Path of Building buildcode" que a própria página mostra.
  Sem enumeração do site: só ID já publicado por terceiro. Ritmo de
  1 requisição a cada 2 s, agente identificado, 1 tentativa por ID,
  parada no primeiro 429/403.
- Fora, como sempre: API fechada do poe.ninja, coleta de
  Maxroll/Mobalytics, contornar robots/login/paywall/limite.

## Programas (Nim puro)

- `coletar_existentes.nim` — junta candidatos das buscas + IDs web,
  deduplica por ID contra as já medidas (58 + 20 + 6) e contra as
  descartadas não-PoE2 anteriores, baixa a página pública, decodifica
  e deduplica por hash SHA-1 do XML. Compilar com `-d:ssl`.
- `gerar_variante_jogavel.nim` — desliga Rhoa Mount e Ghost Dance da
  campeã Deadeye (variante que fecha o Spirit).
- `medir_distancia.nim` — mede a lista no PoB2 headless na régua
  honesta, com Spirit; mesma padronização de
  `montadora/tools/medir_builds_reais.nim`. Desde 2026-12-31 declara
  também o **Spirit corrigido da campanha**: os 100 das três caveiras
  (30+30+40) são nós de quest na árvore 1_0 (14354, 46213, 55625) e
  build de árvore antiga sem esses nós perdia os 100 na medição.
  Fórmula: Spirit corrigido = Spirit medido + (100 − soma dos nós de
  quest alocados), piso de correção 0 e teto 100. Colunas novas no
  TSV: `spirit_corrigido`, `correcao_spirit`, `nos_quest_spirit`.
  DPS/EHP não mudam com a correção.
- `analisar_distancia.nim` — ranking por DPS, por EHP, fronteira
  dano+defesa (Pareto) e distâncias percentuais.
- `analisar_spirit_corrigido.nim` — junta medição antiga e remedicao
  com a régua corrigida, confere DPS/EHP inalterados, conta quantas
  viraram jogáveis e escreve o ranking jogável atualizado.

Cada programa tem modo `teste` com contagem de verificações.

## Reprodução (resumo)

```sh
export PATH="$HOME/.nimble/bin:$PATH"
nim c -d:release -d:ssl -o:coletar_existentes coletar_existentes.nim
nim c -d:release -o:medir_distancia medir_distancia.nim
nim c -d:release -o:analisar_distancia analisar_distancia.nim
./coletar_existentes teste && ./medir_distancia teste && \
  ./analisar_distancia teste
# coleta: buscas do GitHub + ids-web.tsv -> xmls locais + coleta.tsv
./coletar_existentes <dirBuscas> <idsWeb.tsv> <conhecidos.txt> \
  <descartados.txt> <dirSaida> <dirXmlConhecidos...>
# medição: precisa do clone com pob2/ 0.28.1 e da lib do LuaJIT
export LUAJIT_LIB="$HOME/workspace/luajit-build/install/lib/libluajit-5.1.so"
./medir_distancia ~/workspace/poe2-stockfish-linux lista.tsv medicao.tsv
./analisar_distancia medicao.tsv analise.txt
```
