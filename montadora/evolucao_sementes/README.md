# Evolução a partir das sementes Dark Consequences e Perfect Strike

Rodada autorizada pelo usuário em 2026-12-31: evoluir a partir
das 2 sementes novas da medição de distância contra builds
existentes públicas, com Spirit >= 0 como trava dura de campeã.

Desenho, operadores, filtro e juiz estão escritos no cabeçalho
de `evoluir_sementes.nim`, antes dos números. Resumo: mutação
direta no XML da semente (nós folha/fronteira, liga/desliga
grupo de skill, troca de suporte, transplante de item do pool),
julgadora etapa 22 (pesos-tudo, vocab v24) como filtro com
pessimismo k=0,5 da calibração etapa22, e PoB2 0.28.1 na régua
honesta como juiz, via `montadora/distancia/medir_distancia`,
em pedaços com resultado gravado linha a linha.

## Rodar

```sh
export PATH="$HOME/.nimble/bin:$PATH"
cd montadora/evolucao_sementes
nim c -d:release -o:/tmp/evoluir_sementes evoluir_sementes.nim
/tmp/evoluir_sementes teste   # 15/15, exit 0

# gerar candidatos de 1 geração (pais = xmls da geração anterior)
/tmp/evoluir_sementes gerar --semente-nome=dark \
  --pais=<dir pais> --pool=<dir pool> \
  --vocab=<receitas-v24.vocab.json> --pesos=<pesos-tudo.bin> \
  --tree=<TreeData/1_0/tree.json> --out=<dir saida> \
  --n=4000 --top=40 --seed=11 --geracao=1

# validar no PoB2 em pedaços (lista gerada ao lado)
/tmp/medir_distancia ~/workspace/poe2-stockfish-linux \
  <dir saida>/lista-medicao.tsv <dir saida>/medicao.tsv

# juntar previsão + medição
/tmp/evoluir_sementes analisar \
  --candidatos=<candidatos.tsv>[,<outro.tsv>] \
  --medicoes=<dir com tsvs de medição> --out=<campeas.tsv>
```

Material de entrada (sementes XML de terceiro, pesos, vocab,
catálogo do PoB2) fica fora do git. XML de campeã nossa pode
ir, como nas rodadas anteriores. Relatório:
`montadora/relatorios/relatorio-evolucao-sementes-spirit.md`.
