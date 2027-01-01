# Spirit Walker jogável

Camada defensiva obrigatória (Ghost Dance, Convalescence, Pain
Offering) sobre a campeã Spirit Walker de 243.142 DPS / 5.770 EHP
/ Spirit corrigido +78. Critério de jogável declarado antes:
camada presente, Spirit corrigido >= 0, EHP medido >= 15.000 no
PoB2 na régua honesta. Resultado e fronteira em
`montadora/relatorios/relatorio-spirit-walker-jogavel.md`;
tabela das 152 medidas em
`montadora/relatorios/candidatas-spirit-walker-jogavel.tsv`;
XMLs da fronteira em `montadora/builds-xml/jogavel-spirit-walker-*.xml`.

## Reproduzir (Nim puro, material local das rodadas anteriores)

```bash
export PATH="$HOME/.nimble/bin:$PATH"
nim c -d:release -o:trabalho/spirit_walker_jogavel \
  montadora/spirit_walker_jogavel/spirit_walker_jogavel.nim
nim c -d:release -o:trabalho/evoluir_sementes \
  montadora/evolucao_sementes/evoluir_sementes.nim
nim c -d:release -o:trabalho/medir_distancia \
  montadora/distancia/medir_distancia.nim
./trabalho/spirit_walker_jogavel teste   # 12/12
./trabalho/evoluir_sementes teste        # 19/19
./trabalho/medir_distancia teste         # 17/17

# 1) variantes isoladas: base + 3 peças + 3 pares + trio
./trabalho/spirit_walker_jogavel variantes \
  --campea=montadora/builds-xml/fracas-spirit-walker.xml \
  --out=trabalho/variantes
./trabalho/medir_distancia <repoComPob2> \
  trabalho/variantes/lista-medicao.tsv trabalho/variantes/medicao.tsv
./trabalho/evoluir_sementes analisar \
  --candidatos=trabalho/variantes/candidatos.tsv \
  --medicoes=trabalho/variantes/medicao.tsv \
  --out=trabalho/variantes/campeas.tsv

# 2) por geração (1..3): pais = 7 variantes com camada na g1;
#    nas seguintes, fronteira de Pareto dos medidos
./trabalho/spirit_walker_jogavel pais \
  --tsvs=trabalho/campeas-g<anterior>.tsv,trabalho/variantes/campeas.tsv \
  --dirs=trabalho/gen-g<anterior>,trabalho/variantes \
  --out=trabalho/pais-g<g> --n=7
./trabalho/evoluir_sementes gerar --semente-nome=spirit-walker-jogavel \
  --pais=trabalho/pais-g<g> --pool=<pool local das rodadas anteriores> \
  --vocab=<receitas-v24.vocab.json> --pesos=<pesos-julgadora-nova.bin> \
  --tree=<TreeData/1_0/tree.json> --out=trabalho/gen-g<g> \
  --n=8400 --top=48 --seed=<9101/9202/9303> --geracao=<g> \
  --selecao=defesa --defesa-obrigatoria=1
# validar as 48 no PoB2 em pedaços de 24 (medir_distancia),
# depois evoluir_sementes analisar -> trabalho/campeas-g<g>.tsv

# 3) fronteira e campeã jogável
./trabalho/spirit_walker_jogavel fronteira \
  --tsvs=trabalho/variantes/campeas.tsv,trabalho/campeas-g1.tsv,trabalho/campeas-g2.tsv,trabalho/campeas-g3.tsv \
  --dirs=trabalho/variantes,trabalho/gen-g1,trabalho/gen-g2,trabalho/gen-g3 \
  --out=montadora/relatorios/candidatas-spirit-walker-jogavel.tsv
```

Pesos da julgadora e dataset são binários fora do git (rodada
`muse/julgadora-ascendencias-fracas`); pool é o material local
das rodadas anteriores. Nenhuma coleta nova nesta rodada.
