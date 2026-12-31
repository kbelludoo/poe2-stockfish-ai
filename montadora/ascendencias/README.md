# Build por ascendência

Mapa de distância da montadora por classe e ascendência:
campeã nossa evoluída contra a melhor build existente
jogável da mesma ascendência, na régua honesta do PoB2
0.28.1 (Pinnacle, resistência −60, sem buff manual) com
Spirit corrigido (100 da campanha quando os nós de quest
faltam). Desenho, fórmula da distância e faixas estão no
cabeçalho de `mapa_ascendencias.nim`, antes dos números.

Evolução por ascendência com a máquina existente
(`montadora/evolucao_sementes`): 2 gerações, 3.000 receitas
julgadas e 16 validadas no PoB por geração, seleção diversa,
semente = melhor existente jogável da ascendência já
coletada de código público permitido. Blood Mage reaproveita
a campeã da re-evolução anterior (5 gerações). Relatório:
`montadora/relatorios/relatorio-build-por-ascendencia.md`.
Tabela: `montadora/relatorios/tabela-build-por-ascendencia.tsv`.
Evidência das candidatas:
`montadora/relatorios/campeas-por-ascendencia.tsv`.
XMLs das campeãs: `montadora/builds-xml/ascendencia-*.xml`.

## Rodar

```sh
export PATH="$HOME/.nimble/bin:$PATH"
cd montadora/ascendencias
nim c -d:release -o:/tmp/mapa_ascendencias mapa_ascendencias.nim
/tmp/mapa_ascendencias teste   # 9/9, exit 0
/tmp/mapa_ascendencias \
  --tree=<TreeData/1_0/tree.json> \
  --ranking=../relatorios/ranking-jogavel-spirit-corrigido.tsv \
  --campeas-dir=<dir com campeas-<slug>.tsv> \
  --out=../relatorios/tabela-build-por-ascendencia.tsv
```

Material de entrada (sementes XML de terceiro, pesos, vocab,
catálogo do PoB2) fica fora do git. XML de campeã nossa pode
ir, como nas rodadas anteriores.
