# Montadora de builds — etapa 16: grafo da árvore + builds existentes como semente

## Resumo leigo

Três frentes nesta etapa, por diretriz do usuário: julgadora
com grafo da árvore, juntar todas as builds já existentes e
pegar builds de outros sites.

1. **Grafo não ganhou no conjunto.** Difusão de 2 saltos na
   fatia de nós (x + 0,5·vizinhos + 0,25·vizinhos dos
   vizinhos), mesma MLP, A/B pareado no mesmo holdout por
   combo: DPS erro mediano **28,1% contra 33,1%** do
   controle, Spearman 0,963 contra 0,966; EHP erro **9,2%
   contra 7,5%**, Spearman 0,917 contra 0,928. Ganhou em
   magnitude de DPS, perdeu em EHP nas 5 sementes. Evolução
   rodou com a julgadora controle retreinada no v15.
2. **Builds existentes entraram**: 2.565 XMLs únicos que
   estavam fora do dataset (pilotos das etapas 8–12 e
   builds do repo do usuário), deduplicados por conteúdo,
   todos rotulados no PoB (2.565/2.565 ok).
3. **Builds de outros sites**: catálogo Lifeline
   (github.com/RCFromCLE/Lifeline, MIT) linka 59 builds
   públicas no pobb.in; baixadas 58 pelo código público de
   importação, ritmo de 1 req/2 s, UA identificado, todas
   rotuladas no PoB. poe.ninja não foi usado (API de
   builds fechada); Maxroll/Mobalytics só como fonte
   citada no catálogo, sem coleta. Fontes em
   `etapa16/builds-externas/pobb/fontes.tsv`.
4. **O teto quebrou forte**: melhor DPS real **553.008**
   (Warrior/Titan, Kaom's Heart, EHP 7.582), fácil
   **478.806**, acima dos 472.685 da etapa 15. Mas com
   ressalva grande: erro absoluto mediano das campeãs
   explodiu para **33,7%** (etapa 15: 10,3%), cobertura
   caiu para **277/324**, 3 campeãs com DPS zero e o tank
   marcou **210.114 de EHP** com previsão de 10.709 —
   esqueleto externo com configuração do PoB herdada que a
   julgadora não enxerga. Parte do ganho é semente nova de
   verdade, parte é ponto cego novo. Não declarar vitória
   limpa.

## A/B grafo vs controle (Kaggle GPU, lote único)

Kernel privado `poe2-receita-julgadora-gpu`, **versão 20**,
20 redes em pares nas 2 T4, 400 épocas: 5 controle
aleatório (pesos), 5 grafo aleatório (pesos), 5 controle
combo, 5 grafo combo, mesmas sementes. Dataset v15
esparso xz embutido (runner 797 KB); difusão feita dentro
do kernel em Nim (`examples/difundir_grafo.nim`, adjacência
da árvore 1_0 restrita ao vocabulário: 1.420 nós, 1.492
arestas, grau médio 2,10). Fila longa (~1h15) + execução,
todos `exit=0`. Pesos em `kaggle-out-receita-v15/eval-out/`
(ctrl e grafo).

Holdout por combo (170 combos fora, 1.030 receitas, 995
rotuladas), mediana das 5 redes, pareado:

| Métrica combo | Controle v15 | Grafo | Controle v14 (etapa 15) |
|---|---:|---:|---:|
| DPS erro mediano | 33,1% | **28,1%** | 33,4% |
| DPS Spearman | **0,966** | 0,963 | 0,965 |
| EHP erro mediano | **7,5%** | 9,2% | 7,8% |
| EHP Spearman | **0,928** | 0,917 | 0,933 |

Holdout aleatório (1.284 rotuladas): controle DPS
10,9%/0,987, EHP 6,0%/0,928; grafo DPS 11,1%/0,987, EHP
6,4%/0,926 (medianas). Leitura: a vizinhança ajuda a
magnitude do DPS fora do bairro conhecido, mas borra o
EHP. Difusão fixa não é GNN aprendida; fica como fatia
medida, não adotada.

## Builds existentes e externas

- Inventário: 11.581 XMLs no colab, 8.721 no dataset v15.
  Fora: 2.860 + 20 do repo `poe2-stockfish-ai/builds`.
  Dedupe por MD5 contra o manifesto e entre si: **2.565
  únicas**, copiadas para `etapa16/builds-faltando/`,
  rotuladas no PoB2 headless local em 4 lotes:
  **2.565/2.565 ok**.
- Externas: 58/59 pobb.in baixadas (1 falha SSL),
  `etapa16/builds-externas/pobb/`, rotuladas 58/58. DPS
  real delas chega a 2,19M com configuração herdada —
  número do PoB, mas não comparável às nossas campeãs sem
  normalizar configuração.
- Correção de parser: `<Slot>` externo traz atributos em
  outra ordem e as externas codificavam com itens=0.
  Corrigido no codificador e na montadora; itens das
  externas passaram a entrar (15/build).
- Dataset **v16**: 11.344 receitas, 11.029 rotuladas,
  **dim 7.404** (vocabulário expandiu: 2.865 nós, 608
  gems, 1.258 mods). A evolução desta etapa usou o
  manifesto v16 como sementes (11.342 doadores) com
  vocabulário e pesos v15 — feature fora do vocabulário é
  ignorada pela julgadora, declarado. Dataset **v17**
  (v16 + 277 campeãs desta etapa): 11.621 receitas,
  11.303 rotuladas, dim 7.404.

## Evolução MAP-Elites

Mesmo desenho da etapa 15 (itens-primeiro + nós/gems, cota
36/âncora, 3 perfis, piso tank 20.000, 40.000 conjuntos,
seed 1), julgadora controle v15, sementes do manifesto
v16. Validação PoB: **277/277 ok, 3 com DPS zero**,
27/27 grupos.

| Perfil | Grupo | Âncora | DPS | EHP | Previsto DPS |
|---|---|---|---:|---:|---:|
| dps | Warrior/Titan | Kaom's Heart | **553.008** | 7.582 | 409.995 |
| tank | Witch/Blood Mage | Belmund's Bandolier | 348.720 | **210.114** | 2.513 |
| fácil | Warrior/Titan | Blackheart | 478.806 | 6.898 | 412.297 |

Erro mediano das campeãs: DPS −18,1%, EHP −4,9%;
absoluto mediano DPS **33,7%**. Cobertura 277/324.

## Comparação etapas 13/14/15/16

| Métrica | Etapa 13 | Etapa 14 | Etapa 15 | Etapa 16 |
|---|---:|---:|---:|---:|
| Melhor DPS real | 471.676 | 452.455 | 472.685 | **553.008** |
| Tank EHP real | 39.817 | 38.050 | 36.511 | 210.114* |
| Erro absoluto mediano DPS | 11,2% | 11,5% | **10,3%** | 33,7% |
| Cobertura | 279/324 | 280/324 | **283/324** | 277/324 |
| Dataset rotulado | 7.939 | 8.219 | 8.502 | **11.303 (v17)** |

\* tank com configuração externa herdada, previsão 10.709:
não comparável sem normalizar.

## Próximo passo (ciclos até 19h)

Retreinar no vocabulário expandido (v16/v17, dim 7.404)
para a julgadora enxergar as sementes novas, repetir
evolução e rotular. Se duas rodadas não quebrarem
553.008, declarar platô e mudar o desenho (normalizar
configuração das externas, grafo aprendido ou objetivo
novo).

Sem push/merge/release; repo original intocado; nada
apagado. Uma aprovação de sistema expirou durante o
download das builds externas; o download já tinha rodado
e completou 58/59 — registrado, sem repetir a ação.

## Adendo: Maxroll e outros sites de guias

Pedido do usuário: "Pegue do maxroll, e outros".
Verificação de termos (2026-12-29): o Maxroll é da Ziff
Davis; os termos proíbem coleta automatizada e uso para
IA/dataset sem permissão escrita, e o robots.txt bloqueia
crawlers de IA. Mobalytics idem, sem permissão de coleta.
**Não coletamos desses sites.** O que já tínhamos cobre
boa parte: das 58 builds pobb.in baixadas pelo código
público de importação, 41 correspondem a guias também
publicados no Maxroll e 29 no Mobalytics (fontes citadas
no catálogo Lifeline MIT). poe2db.tw tem API pública
documentada de PoB, mas os links do catálogo são páginas
de skill, sem ID de build; poe.ninja segue fora (API de
builds fechada).
