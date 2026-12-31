# Regra simples por tipo de dano — a julgadora bate a regra boba? (2026-12-31)

Branch `muse/regra-simples-elemental`, sem merge e sem release.
Programa em Nim puro: `montadora/regra_simples/regra_simples_tipo_dano.nim`
(comando no README da pasta), teste 26/26 com exit 0. Evidência
bruta: `regra-simples-tipo-dano-evidencia.tsv`, 1.584 linhas,
1 por build.

## Resposta curta

**Bate, e com folga, em todo tipo com build suficiente.** A regra
de "pegar o máximo do dano do tipo da build na árvore" acerta o
ranking de DPS pouco acima da moeda dentro de cada tipo
(53–62% dos pares no conjunto principal). A julgadora acerta
91–94%. Ou seja: ela aprendeu bem além de contar percentual do
tipo na árvore — que era exatamente a pergunta.

## De onde veio a regra

Heurística do vídeo twink do gzao1 indicado pelo usuário
(capítulo de passivas e joias): buscar o dano na árvore e pegar
tudo que estiver no caminho. Correção do usuário na mesma
conversa: não é só dano elemental — é o dano **do tipo da build**,
pode ser minion, chaos, físico. Elemental era o exemplo do vídeo.

## Como a regra pontua (escrito antes de medir)

- Tipo da build pela skill principal no catálogo de gemas do PoB2
  local (`Data/Gems.lua`), nesta prioridade: tag Minion → minion;
  Fire/Cold/Lightning → elemental; Chaos → chaos; Physical ou
  ataque de arma sem tag de dano → físico (Oil Barrage, Hammer of
  the Gods e Sunder não trazem tag de dano e têm base física);
  resto → sem_tipo, fora da comparação principal.
- Pontuação = soma dos percentuais dos nós alocados que nomeiam
  o tipo (catálogo `TreeData/1_0/tree.json`, campo stats):
  elemental soma Elemental/Fire/Cold/Lightning Damage; chaos soma
  Chaos Damage; físico soma Physical Damage; minion soma
  "Minions deal N% increased Damage" e "N% increased Minion
  Damage". Sufixos e condicionais entram contando cheio.
- Não entram dano genérico, Attack/Spell/Projectile/Melee/
  Critical Damage, armadura que aplica a dano, ganho como extra
  nem resistência. Joia não entra: o catálogo de nós não expõe o
  mod da joia alocada de forma confiável. Declarado.
- Comparação principal **dentro de cada tipo** (percentual de
  tipos diferentes não é comparável); conjunto todo é leitura
  secundária. Critério prévio: diferença julgadora − regra > 0 =
  aprendizado além da contagem do tipo; ≤ 0 = não provado.
  Tipo com n < 30 é declarado sem conclusão.

## Conjuntos e julgadora

- **Principal: holdout da etapa 22, 1.296 builds** com DPS
  padronizado > 0 (régua honesta: Pinnacle, resistência −60, sem
  buff manual), de 1.304 no holdout. Previsão gerada nesta rodada
  com o ensemble A (`pesos-holdout.bin`), que **não treinou**
  nessas builds. Conferência: erro mediano 7,2% e Spearman 0,963
  no conjunto todo, idênticos ao registrado na etapa 22 — a
  geração de previsão reproduz a julgadora.
- **Secundário: campeãs da etapa 22, 288 builds** com DPS
  padronizado > 0 (de 310 campeãs; 22 com DPS zero fora), previsão
  registrada na evolução pelo ensemble B em uso
  (`pesos-tudo.bin`, antes da medição) e DPS medido depois.
  O ensemble B treinou também nas builds do holdout, por isso não
  é usado no conjunto principal: inflaria a julgadora.
- Catálogo: 5.459 nós; com dano do tipo: elemental 244, chaos 45,
  físico 94, minion 64. Nós alocados fora do catálogo 1_0:
  1.143 de 169.207 (0,7%, em 212 builds) — nós de builds antigas
  que não existem mais na árvore 1_0; somam 0 na regra, declarado.

## Resultado por tipo — holdout etapa 22 (principal)

| Tipo | n | Pares | Regra Spearman | Regra pares | Julgadora Spearman | Julgadora pares | Diferença Spearman | Diferença pares | Erro mediano julgadora |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| elemental | 160 | 12.709 | 0,347 | 61,0% | 0,947 | 92,9% | +0,600 | +31,9 pp | 11,9% |
| chaos | 12 | 66 | 0,672 | 71,2% | 0,839 | 84,8% | +0,167 | +13,6 pp | 23,6% |
| fisico | 923 | 425.462 | 0,476 | 62,0% | 0,967 | 94,0% | +0,491 | +32,0 pp | 6,3% |
| minion | 177 | 15.421 | 0,097 | 53,4% | 0,950 | 91,3% | +0,852 | +37,9 pp | 9,0% |
| sem_tipo | 24 | 276 | indefinido | 50,0% | 0,648 | 77,2% | indefinido | +27,2 pp | 25,0% |
| todo (secundário) | 1.296 | 838.953 | 0,238 | 56,8% | 0,963 | 93,7% | +0,725 | +36,9 pp | 7,2% |

Chaos (n=12) e sem_tipo (n=24) sem conclusão pelo critério
n < 30. Nos três tipos com build suficiente — elemental, físico
e minion — a diferença é positiva e grande.

## Resultado por tipo — campeãs etapa 22 (secundário)

| Tipo | n | Pares | Regra Spearman | Regra pares | Julgadora Spearman | Julgadora pares | Diferença Spearman | Diferença pares | Erro mediano julgadora |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| elemental | 103 | 5.248 | 0,516 | 67,0% | 0,912 | 88,2% | +0,396 | +21,2 pp | 23,1% |
| chaos | 12 | 66 | −0,306 | 44,7% | 0,196 | 57,6% | +0,502 | +12,9 pp | 36,4% |
| fisico | 149 | 11.020 | 0,553 | 62,1% | 0,946 | 90,6% | +0,392 | +28,6 pp | 13,1% |
| minion | 24 | 265 | −0,023 | 50,0% | 0,643 | 74,7% | +0,666 | +24,7 pp | 22,3% |
| todo (secundário) | 288 | 41.306 | 0,352 | 60,9% | 0,940 | 90,1% | +0,588 | +29,2 pp | 18,6% |

Chaos (n=12) e minion (n=24) sem conclusão aqui. Entre campeãs —
builds já selecionadas por previsão alta, faixa estreita — a
regra vai um pouco melhor que no holdout e a julgadora um pouco
pior, mas a diferença segue positiva e grande nos tipos com
build suficiente.

## Leitura leiga do que a regra mostra

- **Minion é onde a regra mais engana**: soma média de 443,9 no
  holdout (build de minion pega nó de minion em tudo), mas o
  ranking dela é quase moeda (Spearman 0,097). Pegar tudo de
  minion não distingue build boa de ruim.
- **Físico é onde a regra menos enxerga**: 702 das 923 builds
  físicas do holdout têm soma 0 — elas escalam sem pegar nó de
  Physical Damage (Oil Barrage e afins). Mesmo assim o ranking
  dela fica em 0,476, porque quem pega nó físico tende a ser
  build de dano físico de verdade.
- **Elemental é o melhor caso da regra** no holdout (0,347) e
  ainda assim fica 0,600 atrás da julgadora em Spearman.
- A regra continua útil como régua de sanidade barata: qualquer
  julgadora futura que não bater esses números por tipo não
  aprendeu além da contagem.

## Conferência manual (3 builds, soma do TSV contra o catálogo)

- Elemental, campeã Witch/Blood Mage Plasma Blast
  (`celula-witch-blood-mage-tank-faixa3.xml`): 8 nós somando
  250,0 — 5×12 de Elemental Damage with Attacks, Catalysis 20,
  Crystal Elixir 50 e Coming Calamity 3×40 (fogo/gelo/raio
  condicionais a Herald, contados cheios). Bate com o TSV.
- Físico, campeã Warrior/Warbringer Oil Barrage
  (`celula-warrior-warbringer-tank-faixa2.xml`): 7 nós somando
  74,0 — 6 + 4×12 + 15 + 5. Bate com o TSV.
- Minion, holdout Witch/Infernalist Unearth
  (`conjunto-witch-infernalist.xml`): 34 nós somando 530,0,
  incluindo Mentorship 100 de dano com Command Skills. Bate com
  o TSV. Conferência 3/3, 100%.

## Limites honestos

- Mod condicional conta cheio (Herald, flask, Command Skills):
  a regra não sabe se a condição está ativa na build. É a regra
  boba como o vídeo ensina, declarada.
- Tipo vem da tag da skill, não da composição real do dano:
  skill híbrida (ex.: Detonate Dead, físico+fogo) cai em um tipo
  só pela prioridade escrita.
- Holdout é dominado por poucas skills (Oil Barrage 642, Hammer
  of the Gods 198, Unearth 177 das 1.296): o resultado por tipo
  vale para esse material, não é censo do jogo.
- Chaos tem pouca build nos dois conjuntos (n=12 e n=12): sem
  conclusão para chaos até entrar mais build chaos medida.
- Nada aqui treina julgadora, roda evolução ou muda a régua:
  só mede a regra contra a julgadora que já existe.
