# Patch 1.0.1 na montadora — rodada conferida no PoB2 (2026-12-30)

Branch `muse/patch-1-0-1-montadora`, sem merge e sem release
(decisão do usuário). Régua honesta em tudo: boss Pinnacle,
resistência -60, sem buff manual (`medir_builds_reais.nim`,
PoB2 local 0.28.1, árvore 1_0 com o 1.0.1). Número só medido;
onde não chega, está declarado. Evidência bruta nesta pasta:
`medicao-rodada-patch101.tsv` (40 builds únicas, 40/40 ok nas
duas réguas, exit 0), `manifesto-rodada-patch101.tsv`,
`linhas-treino-megalomaniac.tsv`. Programa da rodada em Nim
puro: `montadora/patch101/rodada_patch101.nim`
(`gerar` + `megalomaniac`), teste 9/9.

## Busca nova sobre o catálogo 1.0.1

- A busca grande já estava rodando e **não foi interrompida**:
  evolução etapa 23, 40.000 conjuntos, julgadora etapa 22,
  manifesto/vocab v24, reconstruções semeadas, checkpoint ativo
  (retomada em 19.718 julgados, 312/324 células; processo vivo
  e checkpoint atualizando na conferência de 2026-12-30
  ~22h59 BRT). Ela não tem cota própria de
  crossbow/trap/Cyclone/Infernalist nem a etapa
  Megalomaniac+auxiliares — essas duas frentes rodaram nesta
  rodada em paralelo, sem tocar nos arquivos dela.
- Spirit of the Primate: 0 ocorrências no manifesto v24 e fora
  da busca pelo catálogo (`disponivelNaBusca` falso).
- Foco do patch medido no PoB2 (doadora rotulada de maior DPS
  por skill no v24; sem doadora = buraco declarado):
  - Fragmentation Rounds (crossbow): externa Mercenary/Tactician
    57.017 DPS / 2.189 EHP; campeãs Tactician da etapa 22 com
    Megalomaniac fazem 200.224/17.052, 166.624/13.206 e
    110.798/24.140 — crossbow é o foco do patch com build real.
  - Galvanic Rounds, Rapid Shot, Ice Shards, Shockburst Shards,
    Armour Piercing Rounds, Fire Trap e Poison Trap: **sem
    doadora rotulada no v24** — a busca não tem semente dessas
    skills; plantar semente é o próximo passo, não inventar.
  - Cyclone: a única doadora (Mercenary/Gemling) tem Shield
    Wall como main medido, 670.943/469.784; Cyclone em si não
    foi o grupo medido — declarado, não é número de Cyclone.
  - Infernalist: Witch/Infernalist Unearth 330.482/4.987
    (EHP baixo declarado).
  - Explosive Grenade: Monk/Acolyte of Chayula 17.756/7.985.

## Ranking atualizado (campeãs conferidas, régua honesta)

Remedição independente das campeãs etapa 22 nesta rodada
bateu exatamente com o registrado (ex.: topo 2.720.737,3).
Antes (relatório anterior, etapa 17/18): nosso topo honesto
460.840 (Titan Oil Barrage), externa topo 2.007.028 (Deadeye
Snipe). Agora o topo é nosso e passou da externa:

| # | Classe/Ascendência | Skill | DPS pad | EHP pad |
|---|---|---|---:|---:|
| 1 | Ranger/Deadeye | Snipe | 2.720.737 | 21.835 |
| 2 | Ranger/Deadeye | Snipe | 2.034.206 | 15.766 |
| 3 | Ranger/Deadeye | Snipe | 1.568.238 | 15.771 |
| 4 | Witch/Blood Mage | Plasma Blast | 1.517.132 | 118.906 |
| 5 | Druid/Oracle | Grim Pillars | 1.460.982 | 10.971 |
| 6 | Ranger/Deadeye | Snipe | 1.395.806 | 20.535 |
| 7 | Ranger/Deadeye | Snipe | 1.308.545 | 22.209 |
| 8 | Druid/Oracle | Grim Pillars | 1.305.449 | 16.741 |
| 9 | Druid/Oracle | Grim Pillars | 1.303.644 | 11.304 |
| 10 | Witch/Blood Mage | Plasma Blast | 1.268.371 | 4.397 |

Ressalvas: EHP de vários topos é baixo (4,4–22 mil) ao lado do
DPS; sustentação de mana/vida não é medida por esta régua.
Erro das campeãs etapa 22: mediano DPS 18,7% (era 53,7% na
etapa 18 e 102,2% na 21), cobertura 310/324, 22 DPS zero —
a etapa 23 ataca esses três pontos.

## As 10 reconstruções, uma a uma (PoB2, régua honesta)

Autobomber, minions e 6 Zyraan já estavam montados de
doadoras declaradas (`reconstrucoes/` no colab) e foram
remedidos aqui; Rakin e Squire foram montados nesta rodada
(`rodada_patch101 gerar`). Build completa classe+ascendência
em todas; valor é semente de busca, não build pronta.

| Reconstrução | Classe/Ascendência | DPS pad | EHP pad | Onde não chega |
|---|---|---:|---:|---|
| Autobomber Chayula (Elemental Discharge, Blueflame/Blackflame/Original Sin) | Monk/Acolyte of Chayula | 6.294 | 6.846 | golpe sem taxa de trigger; loop não medido |
| Minions aura de congelamento (dps) | Mercenary/Gemling | 1.062 | 9.408 | sem aura que congela no catálogo; aproximação Frost Mage+freeze |
| Minions aura de congelamento (tank) | Monk/Invoker | 695 | 11.807 | idem |
| Minions aura de congelamento (fácil) | Shadow/Infiltrator | 743 | 4.078 | idem |
| Zyraan Skeletal Reavers | Sorceress/Disciple of Varashta | 24.768 | 13.039 | main medido é Ruzhan, não o Reaver |
| Zyraan Thunderous Impact | Monk/Acolyte of Chayula | 81.484 | 6.217 | EHP baixo |
| Zyraan Eviscerate vida | Warrior/Smith of Kitava | 8.639 | 41.958 | DPS baixo, vida alta como o conceito pede |
| Zyraan Behemoth Sunder+Earthshatter | Warrior/Titan | 169.633 | 7.871 | Behemoth não existe no catálogo local; Earthshatter é secundário |
| Zyraan Oil Grenade | Mercenary/Tactician | 0 | 11.190 | main caiu em Berserk; Oil Grenade secundário, doadora rica |
| Zyraan Squire | Duelist/Knight | 0 | 8.562 | Summon Squire montado da gema local; item Squire ausente, DPS 0 |
| Rakin Despair+Doedre's Undoing Witchtoads/Cursed Ground/Windscream/CI | Witch/Lich | 0 | 33.724 | main medido Dark Consequences com DPS 0 nesta régua; loop dos sapos não pontua |

Rakin montado assim, declarado: doadora campeã Witch/Lich
etapa 22 (já tinha Despair+Doedre's Undoing), grupo do Despair
como main, Cursed Ground no lugar de Withering Touch,
Windscream (texto do PoB local) nas botas, nó Chaos
Inoculation 56349 alocado (pode estar desconectado da árvore
da doadora; o PoB contou). Squire: doadora Duelist/Knight de
maior DPS + gema Summon Squire do catálogo local.

## Megalomaniac + auxiliares ligado ao loop

- 60/310 campeãs etapa 22 já carregam Megalomaniac. Nesta
  rodada, 18 combos Megalomaniac+auxiliar (um por
  grupo/perfil) foram medidos no PoB2; 16 linhas únicas
  classificadas pela etapa (`rodada_patch101 megalomaniac`,
  piso DPS 100 mil / EHP 8 mil): **9 sucessos e 7 fracassos
  rotulados** em `linhas-treino-megalomaniac.tsv`, prontos
  para alimentar a julgadora na próxima rodada de treino.
  Fracassos são de verdade: Blood Mage Plasma Blast
  1.180.290 DPS com EHP 3.761 (EHP baixo), Ritualist Primal
  Strikes abaixo do piso, Invoker Comet 93.783 abaixo do
  piso — sem os fracassos a julgadora só vê o bairro bom.
- Ligação sem interromper o treino contínuo: a etapa roda
  como passo pós-medição de cada rodada
  (`gerar` → `medir_builds_reais` → `megalomaniac`), com
  validação dura (rodada sem combo ou sem fracasso rotulado
  é erro, exit 2). **Não** foi inserida no binário da etapa
  23 em execução — isso exigiria reiniciar a evolução.
  Entra no comando da próxima etapa junto com o dataset novo.
- Sustentação mana/vida continua não medida pela régua:
  sucesso aqui exige DPS>0 e EHP acima do piso, e a linha
  declara EHP ao lado do DPS. Ternário nasce ternário;
  julgadora H_qat_percol_600 usada como está, sem comparativo
  refeito.

## Pendente / bloqueado, com motivo exato

1. Etapa 23 (40.000 conjuntos) ainda rodando com checkpoint;
   ranking final dela só depois de terminar e medir as
   campeãs no PoB2. Não interrompida por esta rodada.
2. Skills do patch sem semente no v24 (5 crossbow, Fire/Poison
   Trap): plantar doadora do catálogo antes de buscar nelas.
3. Cyclone como main, Oil Grenade como main, Reaver como main,
   loop do autobomber e dos Witchtoads: a régua atual mede o
   grupo principal e esses conceitos não pontuam nela —
   precisam de doadora com a skill como main ou de régua de
   loop declarada.
4. Sustentação mana/vida das campeãs de EHP baixo: não medida.
5. Merge desta branch e qualquer release: decisão do usuário.
