# Montadora — etapa 18 (fechada 2026-12-29 ~20h15 BRT)

Foco: build completa — classe, ascendência, passivas, itens,
gemas, suportes — validada no PoB nas duas réguas.

## OOM corrigido e julgadora retreinada no v19

O treinador CUDA morreu de OOM no Kaggle (exit=137, versões
21–24): dataset denso em 3 cópias + grafo por lote. Novo
treinador CPU esparso em Nim puro
(`examples/receita_eval_cpu_esparso.nim`): lê o RECIPE1 uma vez,
converte para CSR (nnz médio 240,2; esparso 21,8 MB), libera o
denso, forward/backward à mão, AdamW preguiçoso por linha.
Sem Kaggle nesta rodada: fila + OOM estourariam o prazo das 21h;
o desenho esparso roda local e é o conserto do vazamento.

Ensemble 5 redes dim 7.410, 250 épocas, holdout aleatório
(n=1.747): DPS erro mediano **9,7–13,3%**, Spearman
**0,986–0,988**; EHP **6,2–6,9%**, Spearman **0,937–0,941**.
Pesos: `etapa18/pesos-receita-v19.bin`, **37 MB** — binário
grande demais para o push-files (limite 16 MiB UTF-8, sem
binário); não forçado. Caminho alternativo: anexo de release
(decisão do usuário) ou retreinar no PC com o código do repo.

## Coleta pobb.in ampliada (máximo permitido)

robots.txt lido em 2026-12-29: `Disallow: /api/, /pob/,
/*/raw$, /*/json$, /*/xml$, /login, /oauth2/*`. Não há
listagem/enumeracao permitida e os IDs são aleatórios: "todas
as builds do pobb.in" não é coletável dentro das regras.
Entraram só IDs já publicados em código público (busca de
código do GitHub) e links públicos do YouTube, 1 req/2 s, UA
identificado, parada em 429/403 (não ocorreu):

- GitHub público: 81 IDs únicos → **20 PoE2 novas**,
  58 descartadas não-PoE2, 3 falhas, 0 duplicadas das 58.
- YouTube (links dados pelo usuário): **6/6 baixadas**
  (Sapo/Toad, Titan Earthquake, Assassin Blade of Night,
  Gemling Radiant Grief Flameblast, Infernalist Spectres,
  Monk Falling Thunder). Fontes em `fontes.tsv` de cada pasta.
- Medição PoB das novas: topo original Deadeye Snipe
  25.023.325 DPS → padronizada **2.007.028**; Blood Mage
  Shattering Spite 2.414.224 → **1.995.452** (EHP 241.923);
  Falling Thunder do YouTube 4.026.767 → 100.977. Configuração
  infla muito, mas sobra build externa acima de 2M na régua
  honesta — teto real maior que o medido na etapa 17.
  Ressalva: números como o PoB local calculou; build de outra
  versão/config pode inflar além da padronização.

## Reconstruções do vídeo top10 meta 1.0

Sem PoB na descrição; doador da ascendência + gema principal
trocada, declarado em `etapa18/reconstrucoes-video2/xmls/README.md`.
5 feitas e rotuladas: Sandblast 0 DPS, Tornado 520,
Thunderous Impact (doador Rend manteve 524.482 — a troca não
pegou como principal no cálculo, declarado), Cyclone (doador
Shield Wall 1.112.103/819.225 EHP), Gas Arrow 0. Valor é
diversidade de receita, não número. Fora: Gloomswarm, Instant
Snipe+Opportunity, Radiant Fire, Squire (skill ausente no
catálogo local) e Doom Blast (efeito de suporte, não skill).

## Evolução MAP-Elites (julgadora v19)

30.000 conjuntos, 778.788 julgamentos de esqueleto, seed 3,
cota 36/âncora, 3 perfis: **276/324 células, 27/27 grupos**.
Validação PoB: **270/276 ok** nas duas réguas, 16 DPS zero.

| Perfil | Classe/Ascendência | Skill | Âncora | DPS orig | EHP orig | DPS pad |
|---|---|---|---|---:|---:|---:|
| dps | Huntress/Amazon | Twister | The Black Insignia | **1.469.312** | 4.617 | 55.965 |
| tank | Mercenary/Gemling | Shield Wall | The Black Insignia | 240.883 | **45.544** | 120.652 |
| fácil | Huntress/Amazon | Twister | Blackheart | 1.300.549 | 3.795 | 51.004 |
| topo pad | Warrior/Titan | Oil Barrage | The Black Insignia | 489.242 | 3.468 | **407.702** |
| topo EHP | Witch/Blood Mage | Coiling Bolts | The Black Insignia | 454.124 | **249.103** | — |

Leitura honesta: o milhão da campeã é configuração herdada da
semente (padronizada cai para 55.965). Na régua honesta o topo
**não** subiu: 407.702 contra 460.840 da etapa 17. Erro
absoluto mediano das campeãs **53,7% DPS / 84,0% EHP**
(assinado +46,3%): a julgadora nova enxerga o bairro externo
no holdout, mas a evolução ainda explora o ponto cego dela —
optimizer's curse segue vivo. Não é platô de teto de semente
(as externas novas passam de 2M na régua honesta); é platô de
julgadora na cauda.

## Dataset v20

`receitas-v20`: **12.207 receitas, 11.859 rotuladas, dim
8.994** (v19 + 276 campeãs etapa 18 + 20 pobb novas + 6
YouTube + 5 reconstruções, todas rotuladas no PoB).
Manifesto/vocab em `kaggle-input/receitas-v20.*`.

## GitHub

Código da montadora subido para `kbelludoo/poe2-stockfish-ai`
em `montadora/` (commit `2912d73`), sem release, sem
segredo/binário/dataset. Pesos (37 MB) fora pelo limite do
push-files; alternativa declarada acima.

Próximo desenho: fitness mirando a régua padronizada,
pessimismo recalibrado no erro da etapa 18, retreino no v20
com o treinador esparso e evolução semeada nas externas novas.
