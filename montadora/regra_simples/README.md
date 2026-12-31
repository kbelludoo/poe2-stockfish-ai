# Regra simples por tipo de dano

Regra de comparação da montadora a partir da heurística do vídeo
twink do gzao1 indicado pelo usuário, generalizada pela correção
dele: pegar o máximo do dano **do tipo da build** na árvore de
passivas (elemental, chaos, físico, minion). A pontuação é a soma
dos percentuais dos nós alocados que nomeiam o tipo; a comparação
principal é dentro de cada tipo, contra o ranking de DPS da
julgadora etapa 22, nas mesmas builds medidas no PoB2 na régua
honesta. Termos de cada tipo, prioridade de classificação e
critério de leitura estão escritos no cabeçalho do programa,
antes dos números. Relatório:
`montadora/relatorios/regra-simples-tipo-dano.md`. Evidência:
`montadora/relatorios/regra-simples-tipo-dano-evidencia.tsv`
(1 linha por build).

## Rodar

```sh
export PATH="$HOME/.nimble/bin:$PATH"
cd montadora/regra_simples
nim c -d:release --hints:off --warnings:off \
  -o:/tmp/regra_simples regra_simples_tipo_dano.nim
/tmp/regra_simples \
  --rotulos=<rotulos-etapa22.tsv> \
  --bin=<receitas-pad-direto.bin> \
  --pesos=<pesos-holdout.bin> \
  --tree=<TreeData/1_0/tree.json> \
  --gems=<Data/Gems.lua> \
  --campeas=<campeas.tsv> --campeas-xml-dir=<dir xmls campeãs> \
  --out-tsv=../relatorios/regra-simples-tipo-dano-evidencia.tsv
```

Conferência de uma build, nó a nó:

```sh
/tmp/regra_simples --detalhe=<build.xml> --tree=<tree.json> \
  --tipo=elemental   # ou chaos, fisico, minion
```

## Teste

```sh
nim c -d:release --hints:off --warnings:off \
  -o:/tmp/test_regra test_regra_simples_tipo_dano.nim
/tmp/test_regra   # 26/26, exit 0
```

Material de entrada (rótulos, bin de receitas, pesos, catálogos
do PoB2, XMLs) fica fora do git, como pesos e dataset: o programa
recebe os caminhos por argumento e não baixa nada.
