# Montadora de builds PoE2 (estado em 2026-12-29, ~19h30 BRT)

IA que monta build completa — classe, ascendência, passivas, itens,
gemas e suportes — itens primeiro por sinergia, classe depois,
3 perfis obrigatórios (tank, DPS, fácil de jogar), MAP-Elites com
cota por âncora, campeãs validadas no PoB2 headless. Tudo em Nim.
Sem limite de custo; build honesta, só mais quebrada.

## Números provados (PoB)

- Teto: **576.810 DPS / 29.410 EHP** — Sorceress/Chronomancer,
  The Black Insignia (etapa 17). Na régua padronizada: 221.158.
- Tank: **505.539 DPS / 205.746 EHP** — Witch/Blood Mage.
- Régua honesta (config padronizada): nosso topo 460.840 DPS
  (Titan Oil Barrage); única externa ≥1M: Blood Mage Coiling
  Bolts 1.102.569/231.171. Mediana nossa já supera a mediana real.
- Dataset v19: 11.900 receitas, 11.581 rotuladas, dim 7.410.
  Inclui 58 builds públicas pobb.in (catálogo Lifeline MIT).

## Etapa 18 (fechada; ver relatorios/relatorio-montadora-etapa18.md)

- OOM do treinador Kaggle corrigido por desenho: treinador CPU
  esparso novo (`examples/receita_eval_cpu_esparso.nim`), sem grafo
  nem cópia densa (nnz médio 240, esparso 21,8 MB).
- Julgadora retreinada no v19, ensemble 5 redes dim 7.410:
  holdout DPS erro mediano 9,7–13,3%, Spearman 0,986–0,988;
  EHP 6,2–6,9%, Spearman 0,937–0,941.
- Coleta pobb.in ampliada dentro do permitido: robots.txt
  desautoriza /api/, /pob/, /*/raw, /*/json, /*/xml — não há
  listagem para varrer. Entraram só IDs publicados em código
  público: +20 PoE2 novas (58 descartadas não-PoE2, 3 falhas) e
  6 builds de links públicos do YouTube, 1 req/2 s, UA
  identificado. Fontes declaradas nos `fontes.tsv` locais.
- Reconstruções do vídeo top10 meta 1.0: 5 feitas (Sandblast,
  Tornado, Thunderous Impact, Cyclone, Gas Arrow) com doador da
  ascendência + gema principal trocada; 5 fora por skill ausente
  no catálogo local (Gloomswarm, Instant Snipe, Radiant Fire,
  Squire, Doom Blast não é skill principal).
- Evolução etapa 18 fechada: 276/324 células, 270/276 ok no PoB;
  campeã original 1.469.312 DPS (Twister, config herdada; pad 55.965),
  topo padronizado 407.702, EHP máximo 249.103. Erro mediano das
  campeãs 53,7% DPS — julgadora ainda explorável na cauda.
- Dataset v20: 12.207 receitas, 11.859 rotuladas, dim 8.994.

## Como rodar

Dependências: Nim 2.4.4, torchnim (github.com/kbelludoo/torchnim)
para `examples/`, PoB2 Community headless para validar/medir.

- Treinar julgadora: `receita_eval_cpu_esparso --data=receitas-v19.bin
  --epochs=250 --seed-offset=I --out=pesos-netI.bin` (5 processos)
  + `merge_pesos`.
- Evoluir: ver `etapa18/comando-evolucao.md`.
- Codificar dataset: `tools/codificar_receita.nim`.
- Validar/medir no PoB: `tools/validar_build_pob.nim`,
  `tools/medir_builds_reais.nim` (original + padronizada).

Datasets, pesos e XMLs de campeãs ficam fora do GitHub
(binário/grande); relatórios em `relatorios/`.

### Observação da mini IA na montadora etapa16

O executável de `examples/montadora_etapa16.nim` grava cada lote
concluído em `--out/mini_ia.observations.jsonl` (schema 1, até 16 MiB).
Inclui números de conjuntos e esqueletos realmente julgados, tempo
monotônico da rodada, células/substituições antes/depois, DPS previsto
(não medido) e regime sugerido. O orçamento não é modificado. Arquivo
avançar/estagnar não é recompensa de um regime não aplicado, portanto
`action_applied=false` e `reward=null`. As linhas antigas de aprendizado
não são lidas nem modificadas no loop. Não há IDs, XMLs, caminhos,
texto de builds ou dados pessoais no log. O limite preserva histórico;
um processo por arquivo. Não é evidência de melhoria ou DPS real no PoB.

Teste do adaptador: `nim c -r tests/test_mini_ia_loop.nim` na raiz.
O fixture de processo em `tests/fixture_montadora.py` fabrica entradas
locais sintéticas (rede constante, doador e âncora fictícios), permitindo
rodar o binário real com 7 conjuntos e verificar 3 observações sem PoB.
Execute `python tests/test_montadora_observation.py ./montadora` após
compilar a etapa16 com TorchNim disponível. Não representa uma build válida
nem uma rede treinada. As versões externas
dos binários das etapas posteriores precisam ser recompiladas e verificadas.
