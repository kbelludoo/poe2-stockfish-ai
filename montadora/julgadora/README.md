# Retreino da julgadora + ascendências fracas

Rodada autorizada pelo usuário em 2026-12-31: retreinar a
julgadora com as linhas rotuladas novas (distância, evolução
das sementes, re-evolução e mapa por ascendência) e atacar
as ascendências fracas do mapa, começando pela Spirit Walker.

Desenho, critério de promoção e split de teste estão no
cabeçalho de `retreinar_julgadora.nim`, antes dos números.
A julgadora é MLP float dim->256->128->2 (não é ternária);
treino pelo treinador existente
`montadora/examples/receita_eval_cpu_esparso.nim`, ensemble
de 5 redes, 300 épocas, merge com `merge_pesos` existente.
Evolução das fracas com a máquina existente
(`montadora/evolucao_sementes`), seleção diversa, juiz PoB2
0.28.1 na régua honesta com Spirit corrigido.

Relatório: `montadora/relatorios/relatorio-julgadora-ascendencias-fracas.md`.
Evidência: `montadora/relatorios/linhas-julgadora.tsv`,
`montadora/relatorios/erro-julgadora.tsv`,
`montadora/relatorios/campeas-ascendencias-fracas.tsv` e
tabela atualizada `montadora/relatorios/tabela-build-por-ascendencia.tsv`.
XMLs das campeãs novas: `montadora/builds-xml/fracas-*.xml`.

## Rodar

```sh
export PATH="$HOME/.nimble/bin:$PATH"
cd montadora/julgadora
nim c -d:release -o:/tmp/retreinar_julgadora retreinar_julgadora.nim
/tmp/retreinar_julgadora teste   # 5/5, exit 0
/tmp/retreinar_julgadora montar \
  --linhas=<linhas-com-xml.tsv> \
  --vocab=<receitas-v24.vocab.json> \
  --dataset-antigo=<receitas-pad-direto-tudo.bin> \
  --out-bin=<dataset-novo.bin> --out-linhas=<linhas.tsv>
# treinar 5 redes com receita_eval_cpu_esparso e merge_pesos
/tmp/retreinar_julgadora avaliar \
  --linhas=<linhas-com-xml.tsv> \
  --vocab=<receitas-v24.vocab.json> \
  --pesos-antigo=<pesos-tudo.bin> \
  --pesos-novo=<pesos-novos.bin> --out-erro=<erro.tsv>
```

Material de entrada (XMLs de terceiro, pesos, dataset,
vocab) fica fora do git; pesos novos e dataset novo são
binários fora do commit de texto, com caminho e hash
declarados no relatório. XML de campeã nossa pode ir.
