# Coleta ampliada + mapa remediado + retreino da julgadora

Fatia 2 da fila autorizada pelo usuário em 2026-12-31 (trabalhar
na montadora até 2027-01-02 às 22h America/Sao_Paulo), executada
em 2027-01-01. Relatório leigo e números em
`montadora/relatorios/relatorio-coleta-ampliada-julgadora.md`.

## O que foi feito

- Coleta nova só de código público permitido, reusando
  `montadora/distancia/coletar_existentes.nim`: busca de código
  do GitHub (conector oficial) em fatias novas — páginas seguintes
  de `extension:md/json/js/rs/ts/tsx/xml`, extensões novas
  (`yml/yaml/toml/ini/cfg/jsx/go/nim/lua/sh/rst/ipynb`) e
  ascendências não buscadas na rodada anterior (Pathfinder,
  Spirit Walker, Smith of Kitava, Master at Arms, Knight,
  Disciple of Varashta, Acolyte, Martial Artist, Infiltrator,
  Assassin, Abyssal Lich) — mais IDs publicados em descrição de
  vídeo do YouTube, fórum oficial e guia com código, achados por
  busca web. pobb.in só por ID público já publicado, página
  pública, robots.txt respeitado, 1 requisição a cada 2 s, parada
  no primeiro 429/403 (não houve parada). Sem poe.ninja, sem
  Maxroll, sem Mobalytics, sem enumeração.
- Dedup por ID contra as 208 builds existentes já medidas e as
  167 descartadas anteriores, e por hash SHA-1 do XML contra as
  fontes e linhas rotuladas anteriores.
- Medição das novas no PoB2 0.28.1 headless
  (`montadora/distancia/medir_distancia.nim`), régua honesta
  (Pinnacle, resistência −60, sem buff manual) com Spirit
  corrigido da campanha, em 3 pedaços de 21 builds com
  checkpoint por pedaço.
- Mapa por ascendência remediado com a amostra ampliada
  (`analisar_coleta_ampliada.nim`): referência = melhor
  existente jogável (DPS > 0, Spirit corrigido ≥ 0) da amostra
  permitida, mesma regra da rodada build-por-ascendencia.
- Retreino da julgadora (`montar_linhas_julgadora.nim` +
  `montadora/julgadora/retreinar_julgadora.nim` + treinador
  esparso existente): linhas novas rotuladas da coleta, das
  ascendências fracas e da Spirit Walker jogável, holdout fixo
  de 20% estratificado por origem (ordem por hash do XML,
  posições 4,9,14,...), critério de promoção declarado antes de
  treinar no relatório.

XML de terceiro, pesos e dataset binários ficam fora do git, na
cópia de trabalho da rodada
(`~/workspace/coleta-ampliada-julgadora/trabalho/`), com hashes
declarados no relatório.

## Reprodução (resumo)

```sh
export PATH="$HOME/.nimble/bin:$PATH"
nim c -d:release -o:/tmp/analisar_coleta_ampliada \
  montadora/coleta_ampliada/analisar_coleta_ampliada.nim
/tmp/analisar_coleta_ampliada teste   # 7/7, exit 0
nim c -d:release -o:/tmp/montar_linhas_julgadora \
  montadora/coleta_ampliada/montar_linhas_julgadora.nim
/tmp/montar_linhas_julgadora teste    # 1/1, exit 0
# coleta e medição: ver montadora/distancia/README.md
# retreino: ver montadora/julgadora/README.md
```
