# poe2-stockfish-ai

IA nativa em **Nim 2.4+** (`--mm:orc`, zero dependências externas, zero Python, 0% GPU, `0` chamadas GGG por padrão) para Path of Exile 2: **lê 100% do catálogo real do Path of Building Community (PoE2) `v0.27.0` (`1.0`) headless** (`5.443` nós, `587` skills — **`297` skills de dano distintas**, `657` suportes, `1.609` bases, **`519` únicos incl. `16` Unique Jewels e `19` Unique Flasks/Charms — cobertura `507/507` (`100%`) dos únicos negociados na `poe.ninja` + `12` entradas PoB-only (`10` nomes distintos em `pobOnlyUniqueNames`)**, **`10.906` mods em 12 categorias exatas** incl. `68` `Bloodmarked`, `323` `Prospero's Coin` e `otherMods=0`, `82` essências, `26` emoções, `22` bosses), **varre `297/297` (`100,0%`) das skills de dano em paralelo com 4 workers** (`11` em Fase 1A/1B + `286` nos workers em `167,61 s`), **descobre 25 pacotes de sinergia** (incl. **4 combos multi-skill `includeInFullDPS="true"`** em `multiSkillComboStats`), **executa crafting genético de 3 gerações nos 4 pools reais** (`ItemMod=16/6`, `Corrupted=16/0`, `Desecrated=16/0`, `Bloodmarked=16/0`), **aplica guardrails de combate real** (bloqueia `Wardbound Minions` com `Ward=0` e remove `conditionSprinting` inflado — **`5/6` campeões com `cfg=[]`, `0%` inflação condicional!**), **treina a NNUE `P2NN v2`** (`281.096 B`, `MAE_LOG` base `ln`, split exato **`85/15 holdout`**, `price_samples=14.000`, `INTENT=95,59%`), **detecta `ChaosInoculation` real (`Life=1`, `ChaosRes=100%`)**, **oferece cotação opcional de raros ao vivo no Trade2 (`--price-rares-trade`)** e **gera 6 campeões distintos (`5/5` suportes ativos, `16/16` WS2)** — veja [builds/BUILD_INVULNERAVEL_DANO_MAXIMO.md](builds/BUILD_INVULNERAVEL_DANO_MAXIMO.md).

## Fluxo em 3 Estágios + Grafo de Sinergias + Loadout v4 (`--deep`)

1. **Estudo Causal (`src/build_study.nim` → `build_study.exe`)**:
   - Lê todas as builds `.xml` / `.pob.txt` de `corpus/` (`12` builds PoE 2 `1.0`, incluindo `12_gloomswarm_ritualist.xml`). Adicione suas próprias builds em `corpus/` e rode de novo!
   - Executa **ablação causal real** no `CalcOffence/CalcDefence` do PoB2: suportes (`enabled="false"`), slots de item (`Weapon 1`, `Weapon 2`, `Body Armour`, `Amulet`; ou todos os slots + Keystones/Ascendência em `--analyze`).
   - Gera `data/build_study.json`, [builds/ESTUDO_BUILDS.md](builds/ESTUDO_BUILDS.md) e (via `--analyze`) relatórios dedicados como [builds/ANALISE_GLOOMSWARM_RITUALIST.md](builds/ANALISE_GLOOMSWARM_RITUALIST.md).
2. **Treino NNUE `P2NN v2` (`src/train_poe2_nnue.nim` → `train_poe2_nnue.exe`)**:
   - Treina em CPU (3 threads nativas, ~7,4 s) `ItemScorer`, `PriceEstimator` e `Intent/KB` usando o catálogo PoE 2 `1.0` + itens/descobertas de `data/build_study.json`. **Não depende do PoB2** para rodar standalone.
3. **Recriação + Descoberta Algorítmica + Loadout v4 (`src/stockfish_builder.nim` + `src/synergy_graph.nim` + `src/endgame_loadout.nim`)**:
   - **Detecção automática de sub-skills (`mainActiveSkill=1..N`)** no `lua/stockfish_pob_bridge.lua` (`Shadow Illusion` → sub-skill `#3` `12,68x`; `Shockwave Totem` → sub-skill `#2`) + leitura direta de `build.spec:CountAllocNodes()`.
   - **Grafo de sinergias sem IDs fixos** (`synergy_graph.nim`): minera pares restrição↔solução (`Giant's Blood` ↔ `The Vertex`), escalamento de Block (`Chernobog's Pillar` + `Legionstride` + `Lay Siege`), conversão `Iron Reflexes` e **`Ring 3`** (`Unfurled Finger` + `Mystic Attunement`), filtrando por `weaponTypes` reais do PoB2.
   - **Loadout completo v4** (`endgame_loadout.nim`): grupos auxiliares de combate com binding `set1`/`set2` (Spirit Auras/Heralds nos dois sets, Curses/Marks/Warcries/Offerings no **Weapon Set 2**), legalizador automático `spiritUnreserved >= 0`, **Weapon Set 1/2 real** (`<WeaponSet1>`/`<WeaponSet2>` `<= 24` pts + `Weapon 1/2 Swap`), **Jewels raras 4-mod** encaixadas em Jewel Sockets conectados (`<Sockets>`), **Anoint real otimizado no PoB2** (unificado `appliedAnoint == recommendedAnoint.notable` nos 5 campeões!), **`{rune}` aplicado em todos os tiers** (inclusive `mid`/`budget` e fallback em botas/luvas quando arma+peito são Uniques), **Flasks & Charms** e **crafting raro 6-mod**.
   - **Configs condicionais estritamente ativas** (`multiplierRage`, `multiplierWitheredStackCount`, `conditionEnemyShocked`, `conditionEnemyBlinded`, `conditionSprinting`, `conditionBlockedRecently` somente com mecânica real presente) + **auditoria independente `staticDpsNoConfig` / `staticEhpNoConfig` com delta real medido** (`+24,5%` em `best_damage`, `+25,9%` em `best_budget`).
   - **Catálogo 100% desbloqueado do PoB2 `v0.27.0` (`0,95 s`):** todas as `1.609` bases, **`519` únicos** (`16` Unique Jewels + `19` Unique Flasks/Charms + `u_skipped=0` + overlay `corpus/` `1` + **auto-sync `poe.ninja` mesclando `12` únicos novos e cobrindo `507/507` (`100%`) dos únicos negociados + `12` `pobOnlyUniques`**), **`10.906` mods** em 12 categorias exatas (`item=2.672`, `jewel=398`, `flask=78`, `charm=51`, `rune=318`, `corruption=127`, `desecrated=443`, `exclusive=6.428`, `coin=323`, `incursionLimb=0`, `bloodmarked=68`, `otherMods=0`; `580` grupos top-tier exportados), `82` essências, `26` emoções e `22` bosses.
   - **25 pacotes de sinergia automáticos (`synergy_graph.nim`):** inclui **4 combos multi-skill `includeInFullDPS="true"`** (`CoC Varashta Spark+Comet`, `CoC Stormweaver Spark+Comet`, `Deadeye LA+Lightning Rod` **`73.643 DPS`, +212%**, `Invoker Ice Strike+Tempest Bell` **`24.808 DPS`**), **2 fortalezas anti-one-shot (`imm_warbringer_armour_fortress_sunder`, `imm_smith_armour_fortress_hammer`)**, além dos pacotes CI/Max-Res/Block/`Blood Mage + Rathpith + Mageblood`.
   - **Guardrails de combate real (v10.0):** bloqueia skills de custo `Ward` (`Wardbound Minions`) quando `out.Ward <= 0` no `lua/stockfish_pob_bridge.lua` e remove `conditionSprinting` de `collectEarnedConfigs` (sprint cancela ao atacar/castar). Resultado: **`5/6` campeões fecham com `cfg=[]` (`noCfg == DPS`)**.
   - **Crafting genético de 3 gerações + telemetria por pool:** evolui raros nos 4 pools reais (`ItemMod=16/6`, `Corrupted=16/0`, `Desecrated=16/0`, `Bloodmarked=16/0`, aceitando `+77% Phys` em `best_damage` e `+29% Cast Speed` em `immortal_dps`). Também testa até `10` Unique Jewels reais (incl. `Prism of Belief` dinâmica e joias de raio em múltiplos sockets).
   - **Invariante CI real (`lua/stockfish_pob_bridge.lua` + `stockfish_builder.nim`):** detecta `out.ChaosInoculation == true` no PoB2 `v0.27.0` (`Life=1`, `chaosRes=100%`); qualquer build marcada `ci_es` sem CI real é normalizada automaticamente para `pure_es`.
   - **Precificação opcional de raros ao vivo (`--price-rares-trade`):** consulta `pathofexile2.com/api/trade/search/poe2/<liga>` + `/fetch/` com RateGate GGG estrito (`>= 2,2 s` entre chamadas, cache por `(categoria, base, tier)`, mediana anti price-fixer, fallback automático em HTTP `429`). Smoke test real: `8/8` raros cotados ao vivo (`ggg_egress=15`, `0` erros 429). Padrão (`--deep`) mantém **`gggEgress=0`**.
   - **Varredura paralela multi-worker (`--workers N`, padrão `4`):** `SCAN_ALL_OK` fechou **`297/297` (`100,0%`)** skills de dano distintas (`11` em Fase 1A/1B + `286` em `4` workers paralelos em `167,61 s`, `top_promoted=8`, `collectgarbage` a cada `20` evals).
   - **Economia pública `poe.ninja` ao vivo (22 endpoints, `0` chamadas GGG):** 15 Exchange + 7 Unique Stash — **`2.684` entradas** (`792` de únicos / **`507` nomes únicos distintos, `507/507` cobertos**, `ex_per_div=291,29`), **`4/4` únicos equipados** e **`6/6` anoints** cotados ao vivo (`poe.ninja`).
   - **Modo `--deep`**: busca ampliada (`iters >= 60`, sementes extras de árvore, até `10` candidatos de anoint e até `16` pts de troca Weapon Set 2 `16/16` em todos os 5 campeões).

## Estrutura

- `src/`: `build_study.nim`, `train_poe2_nnue.nim`, `stockfish_builder.nim`, `synergy_graph.nim`, `endgame_loadout.nim`, `poe2_ai_advisor.nim`, `pob_lua_host.nim`, `pob_build_xml.nim`, `inflate_pure.nim`, `win32.nim`
- `lua/`: `pob_headless_wrapper.lua`, `pob_simplegraphic.def.lua`, `stockfish_pob_bridge.lua`
- `corpus/`: 12 builds PoE 2 `1.0` (`.xml` + `.pob.txt`)
- `data/`: `poe2_full_game_db.json`, `build_study.json`, `ninja_uniques_overlay.json`, `poe2_nnue.poe2nn` (`281.096 B`), `poe2_kb.json`, `nnue_stats.json`, `anoints.json`, `augments.json`
- `builds/`: `ESTUDO_BUILDS.md`, `EXPLICACAO_BUILDS.md`, `BUILD_INVULNERAVEL_DANO_MAXIMO.md`, `ANALISE_GLOOMSWARM_RITUALIST.md`, `champions_report.json` e os 6 pares `.xml` / `.pob.txt`
- `tests/`: `test_all.nim` (13 testes automatizados)

## Requisitos

- Windows 10/11 x64 + Nim 2.4+
- **Path of Building Community (PoE2) `1.0`** instalado localmente (necessário para `build_study.exe` e `stockfish_builder.exe`; `train_poe2_nnue.exe` funciona sem PoB2)

## Como compilar, rodar e testar (PowerShell)

```powershell
# Compilar binários release (0 warnings / 0 errors / 0 hints)
nim c -d:release --mm:orc -o:build_study.exe src/build_study.nim
nim c -d:release --opt:speed --mm:orc --passC:"-O3 -funroll-loops" -o:train_poe2_nnue.exe src/train_poe2_nnue.nim
nim c -d:release --mm:orc -o:stockfish_builder.exe src/stockfish_builder.nim

# 1. Estudar corpus/ (12 builds)
.\build_study.exe --repo-root .

# 1b. Análise causal profunda de uma build específica (suportes + todos os slots + keystones/ascendência)
.\build_study.exe --repo-root . --analyze corpus/12_gloomswarm_ritualist.xml --report-md builds/ANALISE_GLOOMSWARM_RITUALIST.md

# 2. Treinar NNUE P2NN v2 com itens/descobertas estudadas
.\train_poe2_nnue.exe --repo-root . --out data

# 3. Descobrir combos e recriar os 6 campeões (PoB2 real + poe.ninja multi-categoria, --deep, 0 GGG)
.\stockfish_builder.exe --repo-root . --study data/build_study.json --out builds --deep

# 3b. Gerar build sob demanda (classe / ascendência / skill / objetivo / orçamento)
.\stockfish_builder.exe --repo-root . --out builds_custom --class Witch --asc "Blood Mage" --skill Exsanguinate --goal overall --deep

# 3c. Flags opcionais (workers paralelos, cotação ao vivo de raros no Trade2)
.\stockfish_builder.exe --repo-root . --out builds --deep --workers 4
.\stockfish_builder.exe --repo-root . --out builds_custom --class Witch --asc "Blood Mage" --skill Exsanguinate --goal overall --price-rares-trade

# 4. Atualizar KB com os campeões recriados
.\train_poe2_nnue.exe --repo-root . --out data

# 5. Suíte standalone (13 testes) + Simulador de Gameplay Real / Leveling (9 testes)
nim c -r --mm:orc tests/test_all.nim
nim c -r --mm:orc tests/test_gameplay_sim.nim

# 6. Criar build INÉDITA do zero guiada por Gameplay Real (0 XML pronto carregado)
.\stockfish_builder.exe --repo-root . --study data/build_study.json --out builds --goal gameplay_real --deep

# 7. Criar build de LEVELING 0 -> 40 (10 classes / 27 ascendencias SSF + Twink vs Rakin Mobalytics)
.\stockfish_builder.exe --repo-root . --out builds --goal leveling --leveling-mode both --offline

# 7. Simulador de Gameplay Real (v11.0): audita PoB2 vs Gameplay T15/T4
nim c -d:release --mm:orc -o:gameplay_sim.exe src/gameplay_sim.nim
.\gameplay_sim.exe --repo-root . --audit-all --optimize --out builds
.\gameplay_sim.exe --repo-root . --build builds/best_overall.xml
.\gameplay_sim.exe --repo-root . --audit-all --calibrate-log path/to/Client.txt
```

## Build Criada do Zero pela IA (`--goal gameplay_real --deep`)

Sem carregar nenhum XML pronto de `builds/` ou `corpus/` (`loadedReadyBuilds=false`), o `stockfish_builder.exe` explorou **27 sementes / 17 arquétipos** (`288` avaliações PoB2 + Simulador T15/T4 em `223,24 s`, `gggEgress=0`, `poe.ninja` `22/22`) e descobriu uma skill inédita no corpus/campeãs:

- **Campeã inédita:** **`Witch / Infernalist` — `9× Skeletal Sniper` (`ci_es`)** ([builds/ai_created_gameplay_build.xml](builds/ai_created_gameplay_build.xml) · [.pob.txt](builds/ai_created_gameplay_build.pob.txt) · [AI_CREATED_BUILD.md](builds/AI_CREATED_BUILD.md)).
- **Métricas reais (`N=200`):** PoB2/Real DPS **`33.654` → `33.052` (`98,2%` fidelidade)** · Vida/ES **`1 / 14.927`** (CI real, `ChaosRes=100%`) · **`MaxHitPhys = 14.928`** (`3,1×` o slam Pinnacle) · **One-Shot `0,0%`** · **OOM `0,0%`** · **Sobrevivência `100,0%`** · Facilidade **`80,5`** · Score Real **`90,0/100`** (`EXCELENTE NA GAMEPLAY REAL`).
- **Custo acessível & Legalidade:** Anoint **`First Teachings of the Keeper` (`82,4 Ex`, `poe.ninja`)**, total **`329,0 Ex`**, `Spirit = 329` (`14` livres, `95,7%` aproveitado), todos os finalistas `MaxExp = 6`, `5/5` suportes ativos.

## Build de Leveling 0 → 40 (`--goal leveling --leveling-mode both --offline`, 10/10 Classes, 27/27 Ascendências)

Criada do zero testando **todas as `10/10` classes e `27/27` ascendências reais** do PoE 2 `1.0` (`Nv. 10, 20, 30, 40`, `0` GGG, `loadedReadyBuilds=false`, árvore estritamente monotônica `Nv10 ⊂ Nv20 ⊂ Nv30 ⊂ Nv40`, `gemQuality=0` exato em todas as gemas, `gemLevel <= 4/6/8/10`, `gemLevelReq = 10/18/26/36`, `ilvl <= nivel`):

- **Campeã SSF (`0 Ex`, `219` evals em `71,72 s`):** **`Witch / Infernalist` — `Essence Drain`** (`Avg=78,4/100`, `Spd=49,3`, `HardPass=true`, `Lv40: 498 DPS / TTK 37,2 s / Clear 85,7 s / Surv 99%`) — [builds/BUILD_LEVELING_0_40.md](builds/BUILD_LEVELING_0_40.md) (`lv10`, `lv20`, `lv30`, `lv40` `.xml`/`.pob.txt`).
  - Todas as `27/27` ascendências fecharam com `Lv40 DPS > 0` (maior DPS bruto SSF Nv. 40: `Warrior / Warbringer Sunder` `1.142 DPS` e `Monk / Acolyte of Chayula Tempest Flurry` `1.140 DPS`).
- **Benchmark Twink Speedrun (`<= 4 Div`) vs Rakin Mobalytics (`Keelhaul / Geyser`, `132` evals em `41,88 s`):** — [builds/BUILD_LEVELING_TWINK_VS_RAKIN.md](builds/BUILD_LEVELING_TWINK_VS_RAKIN.md) (`leveling_twink_lv*.{xml,pob.txt}`, `leveling_rakin_ref_lv*.xml`).
  - **Ref. Rakin (`Shadow / Infiltrator`, `Gelid Staff`, sem peito, `4/4` suportes):** `Speedrun=69,4`, `Avg=81,7`, `Hard=false`, `Lv10: 169 DPS / Clear 38,6 s` → `Lv40: 674 DPS (Pulse 33,7 × 20/s) / TTK 27,5 s / Clear 84,4 s / Surv 20,0%` *(PoB2 não simula Guard do `Glowswarm` nem Unwavering Stance de sprint do `Ezomyte Peak`)*.
  - **IA Twink Campeã (`Sorceress / Stormweaver`, `keel_wand` Wand+Focus + Peito raro):** **`Speedrun=93,7` (`+24,3`)**, **`Avg=95,2` (`+13,5`)**, **`Hard=true`**, `Lv10: 678 DPS / Clear 22,1 s` → **`Lv40: 2.539 DPS (Pulse 126,9 × 20/s, +277%) / TTK 7,3 s / Clear 34,7 s (-49,7 s) / Surv 100,0%`**.
  - *Nota PoB2:* `Res` nos XMLs segue `-60%` endgame; `Res Campanha` compensa Ato 1 (`0%`), Ato 2 (`-10%`), Ato 3 (`-20%`). **`Max Hit Físico`** independe dessa penalidade elemental.

## Simulador de Gameplay Real (`src/gameplay_sim.nim` → `gameplay_sim.exe`, v11.0)

Ferramenta nativa em Nim (`--mm:orc`, zero dependências externas, 0% GPU, `0` chamadas GGG) acoplada ao PoB2 `v0.27.0` headless para medir o abismo entre **“papel do PoB2”** e **combate real** (`dt = 0,10 s`, Mapa T15 Juiced + Boss Pinnacle T4, Monte Carlo determinístico `N = 200` runs por build).

- **Físicas modeladas:** cooldown efetivo (`Hammer of the Gods` `16 s` via regra PoE 2 `1.0`), economia real de mana (`OOM_RISK`), armadilha do Block com `MaxHitPhys < 4.800` (`PAPER_EHP_BLOCK_TRAP` / `ONE_SHOT_PHYS`), cast-lock e dodge roll (minions/DoT/totens mantêm `100%` DPS), fome de cadáveres em arena limpa (`CORPSE_ARENA_STARVATION`), interrupção de ES Recharge (`SLOW_RECOVERY`) e telemetria observacional somente-leitura via `Client.txt` (não altera os parâmetros T15/T4).
- **Achados reais nas 18 builds (`builds/` + `corpus/`):**
  - `best_damage` (`Hammer of the Gods`): PoB `383.020 DPS` → Real **`22.751 DPS`** (Fidelidade **`5,9%`**, `COOLDOWN_DPS_MIRAGE`).
  - `immortal_dps` (`Spark CI`): PoB `6.496 DPS` → Real **`1.941 DPS`** (**OOM `68,6%`**, Fidelidade **`29,9%`**).
  - `best_budget` (`Ice Strike`): PoB `11.075 DPS` → Real **`7.553 DPS`** (**OOM `29,9%`**, `MHP=2.288`).
  - `06_xbow_witchhunter_grenade` / `09_totem_warbringer_shockwave`: One-Shot Pinnacle **`25,0%`** / **`34,0%`**.
  - `best_overall` (`Unearth`): PoB `151.899 DPS` → Real **`50.127 DPS`** (Fidelidade **`33,0%`**, sem gerador de cadáveres, `MHP=4.180`).
- **Campeã otimizada ([builds/gameplay_real_champion.xml](builds/gameplay_real_champion.xml) / [.pob.txt](builds/gameplay_real_champion.pob.txt)):**
  - Base `best_overall` (`Witch / Infernalist`, `Unearth`) + `Sacrifice` no Weapon Set 2 (`Spirit=229`, `Unreserved=109`) + reforço de ES/MS (todos os raros `<= 6` mods explícitos) validado no PoB2: **`151.899` Boss Real DPS (`100,0%` fidelidade)**, Vida/ES **`2.314 / 2.342`**, Max Hit Físico **`5.220`** (`> 4.800`), **One-Shot `0,0%`**, **OOM `0,0%`**, **Sobrevivência `100,0%`**, Facilidade **`84,5`**, Score Real **`95,6/100`** (`EXCELENTE NA GAMEPLAY REAL`).
  - Relatório completo: [builds/RELATORIO_GAMEPLAY_REAL.md](builds/RELATORIO_GAMEPLAY_REAL.md) · Auditoria JSON: [builds/gameplay_audit.json](builds/gameplay_audit.json).
  - *Nota de custo:* o anoint `Entropic Incarnation` (~`1.510 Ex`) foi mantido por ser superior no score/DPS; troque por um anoint acessível (`Vile Mending` / `Immaterial`) se quiser orçamento reduzido.

## 6 Campeões Distintos Descobertos (v10.0 `--deep`, 4 workers, PoB2 `v0.27.0`)

| Categoria | Classe / Ascendência | Skill (`mode`) | Sup | DPS (`noCfg` / Δ%) | EHP / MHP Fís | Blk / ES (`Life`) | Res (F/C/L/Ch) | WS (`pobEff`) | Anoint (`poe.ninja`) | Únicos | Total (Ex) |
| :--- | :--- | :--- | :---: | :---: | :---: | :---: | :---: | :---: | :--- | :---: | ---: |
| **`best_damage`** | **Warrior / Smith of Kitava** | **`Hammer of the Gods#1`** (`smith_normal_body`)† | **5/5** | **`383.020`** (`cfg=[]`) | `11.035` / `2.563` | `45%` / `93` (`1.733`) | **75/79/79/75** | `16/16` (`95`) | `Heavy Weaponry` (`42,71 Ex`) | **`4/4`** | `3.097,0` |
| **`best_defense`** | **Witch / Lich** | **`Essence Drain#1`** | **5/5** | **`6.703`** (`cfg=[]`) | **`18.564`** / **`8.630`** | `0%` / `5.143` (`2.579`) | **75/75/75/75** | `16/16` (`95`) | `First Principle of the Hollow` (`114,69 Ex`) | `0/0` | **`535,6`** |
| `easiest_play` | Witch / Infernalist | `Skeletal Arsonist#1`* | **5/5** | **`3.986`** (`cfg=[]`, `Ease 97,9`) | `13.476` / `6.697` | `0%` / `4.546` (`2.132`) | **75/75/75/75** | `16/16` (`95`) | `Immaterial` (`34,33 Ex`) | `0/0` | `232,0` |
| **`best_budget`** | **Monk / Invoker** | **`Ice Strike#1`** | **5/5** | **`11.075`** (`8.795` / **`+25,93%`**) | `8.233` / `2.288` | `0%` / `29` (`1.839`) | `75/75/76/57` | **`16/16`** (`95`) | `Insulated Treads` (`1,63 Ex`) | `0/0` | **`40,6`** |
| **`best_overall`** | **Witch / Infernalist** | **`Unearth#1`** (minion) | **5/5** | **`151.899`** (`cfg=[]`, `Ease 100,0`) | `8.592` / `4.180` | `0%` / `1.345` (`2.384`) | **75/75/75/75** | `16/16` (`95`) | `Entropic Incarnation` (`1.510,11 Ex`) | `0/0` | `1.853,6` |
| **`immortal_dps`** | **Sorceress / Stormweaver** | **`Spark#1` (`ci_es`)**‡ | **5/5** | **`6.496`** (`cfg=[]`) | **`47.838`** / **`11.029`** | **`43%`** / **`10.966`** (**`1`**) | **75/75/75/100** | `16/16` (`95`) | `Voll's Protection` (`2.558,10 Ex`) | `2/2` | **`2.897,3`** |

- `†` **`best_damage`** aceitou mutação genética `g1`: `Weapon 1: 77% increased Physical Damage (ItemMod, g1)`.
- `‡` **`immortal_dps`** aceitou mutação genética `g1`: `Weapon 1: 29% increased Cast Speed (ItemMod, g1)` (`CI=True`, `Life=1`, `ChaosRes=100%`, `MHP=11.029 >= 5.000`, `45%` mais barato que a v9.0).
- `*` `Skeletal Arsonist#1` e `Unearth#1` reportam DPS agregado de minions (`dpsSource="minion"`, `playerDps=0`). Todos os 6 campeões fecham **`valid=True`**, **`treeConnected=True`**, **`sup=5/5`**, **`ws=16/16` (`pobEff=95`)**, **`anoint XML==app==rec`** e **`rt=True`**.
- `P2NN v2`: `NNUE_BYTES=281.096`, `KB_ENTRIES=1.140`, `KB_BYTES=413.602`, `ITEM=95,05% / MAE=8,11` (`14.000` amostras, `4-class`), `PRICE=86,29% / MAE_LOG=0,841` (`14.000` amostras, `4-class`, base `ln`, **`85/15 holdout`**), `INTENT=95,59%` (`906` amostras, `8-class`, `6,730 s` CPU).
- Economia `poe.ninja` ao vivo: `Conquerors of Wraeclast` (`2.684` entradas em 22 endpoints, `792` linhas de únicos / **`507/507` cobertos + `12` entradas PoB-only (`10` nomes distintos)**, `ex_per_div=291,29`, `gggEgress=0`). **`6/6` únicos equipados** e **`6/6` anoints** cotados ao vivo (`poe.ninja`).

## Licença

MIT — veja [LICENSE](LICENSE).

## Mini IA da montadora (ajusta a busca, não julga)

`src/mini_ia.nim`: mini IA especialista somente neste programa,
pesos ternários -1/0/+1 (1,58 bit, 5 por byte). Lê medidas
internas da busca (recorde de DPS completo, segundos por rodada,
rodadas sem melhora, candidatos vivos, núcleos) e ajusta o
orçamento da próxima rodada dentro de limite com número: workers
(1–8), iterações (20–120), candidatos promovidos (4–16) e
gerações genéticas (1–5), nos regimes econômica/padrão/profunda.
Não conversa e **não substitui a montadora nem a julgadora/PoB**:
build completa continua conferida do jeito de sempre. Aprende com
recorde novo via `aprender`. Teste: `tests/test_mini_ia.nim`.
**Log da mini IA:** cada aprendizado anexa uma linha legível em `mini_ia.log` (`ts= entradas= ajuste= resultado= pesos=<hex ternário>`), pra IA/programador ler depois; ao abrir com `miniIaComLog()` ela retoma os pesos da última linha válida e não perde o que coletou. Zerar: apagar o arquivo ou `zerarLog()`.
**Ligada no loop:** `src/mini_ia_loop.nim` conecta a mini IA ao ciclo de lotes da montadora etapa16 — cada lote aprende com sinal real do arquivo MAP-Elites (células+substituições subiram = `resultado=bom`, igual = estagnou/`ruim`) e grava `mini_ia.log` em produção. Limite: o ajuste sugerido ainda não muda lote/workers da busca (observa e aprende; aplicar é fatia separada). Teste: `tests/test_mini_ia_loop.nim`.
