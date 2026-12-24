# poe2-stockfish-ai

IA nativa em **Nim 2.4+** (`--mm:orc`, zero dependências externas, zero Python, 0% GPU, `0` chamadas GGG por padrão) para Path of Exile 2: **lê 100% do catálogo real do Path of Building Community (PoE2) `v0.27.0` (`1.0`) headless** (`5.443` nós, `587` skills — **`307` skills de dano usáveis**, `657` suportes, `1.609` bases, **`519` únicos incl. `16` Unique Jewels e `19` Unique Flasks/Charms — cobertura `507/507` (`100%`) dos únicos negociados na `poe.ninja` + `12` `pobOnlyUniques`**, **`10.906` mods em 12 categorias exatas** incl. `68` `Bloodmarked`, `323` `Prospero's Coin` e `otherMods=0`, `82` essências, `26` emoções, `22` bosses), **estuda qualquer build PoB2 XML** via ablação causal real (`<ItemSet>` + 7 endpoints únicos), **treina a NNUE `P2NN v2`** (`281.096 B`, `MAE_LOG` em base `ln`, split `80/20 holdout`), **descobre 19 pacotes de sinergia automaticamente** (`src/synergy_graph.nim`, incl. `Smith of Kitava Max-Res + Hammer`, `Warbringer 75% Block + Sunder/Hammer`, `Varashta CI 60% ES->Armour`, `Chayula CI`, `Stormweaver CI`, `Blood Mage + Rathpith + Mageblood`, `Deadeye Crit Bow`), **detecta `ChaosInoculation` real do PoB2 (`Life=1`, `ChaosRes=100%`)**, **oferece precificação opcional de raros ao vivo no Trade2 (`--price-rares-trade`)** e **varredura de 100% das `307` skills de dano (`--scan-all-skills`)**, **cota `14/14` únicos + `6/6` anoints ao vivo na `poe.ninja` (22 endpoints)** e **gera 6 campeões distintos (`5/5` suportes ativos, `16/16` WS2)** — incluindo **`best_damage` (`298.003 DPS`, `Res=75/79/79/75`)**, **`best_defense` (`56.407 EHP`, `12.780 MHP`, CI `Life=1`, `ChaosRes=100%`)**, **`best_budget` (`40,6 Ex`)** e **`immortal_dps` (`44.669 DPS`, `Block=75%`)** em [builds/BUILD_INVULNERAVEL_DANO_MAXIMO.md](builds/BUILD_INVULNERAVEL_DANO_MAXIMO.md).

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
   - **19 pacotes de sinergia automáticos (`synergy_graph.nim`):** inclui `Warbringer 75% Block (Sunder / Hammer / Shadow)`, `Smith of Kitava Max-Res + Crit/Ailment Immune (Hammer / Sunder / Shadow)`, `Acolyte of Chayula CI (Ice Strike / Shadow)`, `Disciple of Varashta CI (Spark / Shadow)`, `Stormweaver CI Pure ES`, **`Blood Mage + Rathpith Globe`**, **`Blood Mage + Rathpith + Mageblood`** e **`Deadeye Crit Bow`**.
   - **Invariante CI real (`lua/stockfish_pob_bridge.lua` + `stockfish_builder.nim`):** detecta `out.ChaosInoculation == true` no PoB2 `v0.27.0` (`Life=1`, `chaosRes=100%`); qualquer build marcada `ci_es` sem CI real é normalizada automaticamente para `pure_es`.
   - **Precificação opcional de raros ao vivo (`--price-rares-trade`):** consulta `pathofexile2.com/api/trade/search/poe2/<liga>` + `/fetch/` com RateGate GGG estrito (`>= 2,2 s` entre chamadas, cache por `(categoria, base, tier)`, mediana anti price-fixer, fallback automático em HTTP `429`). Smoke test real: `8/8` raros cotados ao vivo (`ggg_egress=15`, `0` erros 429). Padrão (`--deep`) mantém **`gggEgress=0`**.
   - **Varredura de skills (`--deep` e `--scan-all-skills`):** `--deep` simula `42` skills distintas em `299,7 s` (`504` evals, média `451,1 ms`, `28` extras de alto multiplicador + arquétipos/sinergias); `--scan-all-skills` mira **100% das `307` skills de dano usáveis** (modo pesado/experimental: ~`6–7 min` e ~`1 GB` RAM em PoB2 LuaJIT single-thread; no smoke test foi interrompido aos `360 s`, `381,8 s` CPU ativa, `1,04 GB` RAM, sem crash).
   - **Economia pública `poe.ninja` ao vivo (22 endpoints, `0` chamadas GGG):** 15 Exchange + 7 Unique Stash — **`2.686` entradas** (`792` de únicos / **`507` nomes únicos distintos, `507/507` cobertos**, `ex_per_div=291,0`), **`14/14` únicos equipados** e **`6/6` anoints** cotados ao vivo (`poe.ninja`).
   - **Modo `--deep`**: busca ampliada (`iters >= 60`, sementes extras de árvore, até `10` candidatos de anoint e até `16` pts de troca Weapon Set 2 `16/16` em todos os 5 campeões).

## Estrutura

- `src/`: `build_study.nim`, `train_poe2_nnue.nim`, `stockfish_builder.nim`, `synergy_graph.nim`, `endgame_loadout.nim`, `poe2_ai_advisor.nim`, `pob_lua_host.nim`, `pob_build_xml.nim`, `inflate_pure.nim`, `win32.nim`
- `lua/`: `pob_headless_wrapper.lua`, `pob_simplegraphic.def.lua`, `stockfish_pob_bridge.lua`
- `corpus/`: 12 builds PoE 2 `1.0` (`.xml` + `.pob.txt`)
- `data/`: `poe2_full_game_db.json`, `build_study.json`, `ninja_uniques_overlay.json`, `poe2_nnue.poe2nn` (`281.096 B`), `poe2_kb.json`, `nnue_stats.json`, `anoints.json`, `augments.json`
- `builds/`: `ESTUDO_BUILDS.md`, `EXPLICACAO_BUILDS.md`, `BUILD_INVULNERAVEL_DANO_MAXIMO.md`, `ANALISE_GLOOMSWARM_RITUALIST.md`, `champions_report.json` e os 6 pares `.xml` / `.pob.txt`
- `tests/`: `test_all.nim` (11 testes automatizados)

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

# 3c. Flags opcionais (precificação ao vivo de raros no Trade2 e varredura 100% das 307 skills de dano)
.\stockfish_builder.exe --repo-root . --out builds_custom --class Witch --asc "Blood Mage" --skill Exsanguinate --goal overall --price-rares-trade
.\stockfish_builder.exe --repo-root . --out builds_scan --offline --scan-all-skills

# 4. Atualizar KB com os campeões recriados
.\train_poe2_nnue.exe --repo-root . --out data

# 5. Suíte standalone (11 testes)
nim c -r --mm:orc tests/test_all.nim
```

## 6 Campeões Distintos Descobertos (v8.0 `--deep`, PoB2 `v0.27.0`)

| Categoria | Classe / Ascendência | Skill (`mode`) | Sup | DPS (`noCfg` / Δ%) | EHP / MHP Fís | Blk / ES (Life) | Res (F/C/L/Ch) | WS (`pobEff`) | Anoint (`poe.ninja`) | Únicos | Total (Ex) |
| :--- | :--- | :--- | :---: | :---: | :---: | :---: | :---: | :---: | :--- | :---: | ---: |
| **`best_damage`** | **Warrior / Smith of Kitava** | **`Hammer of the Gods#1` (`smith_normal_body`)** | **5/5** | **`298.003`** (`289.307` / **`+3,01%`**) | `12.158` / `2.563` | `50%` / `93` (`1.733`) | **75/79/79/75** | `16/16` (`95`) | `Heavy Weaponry` (`43,27 Ex`) | **`4/4`** | `3.093,3` |
| **`best_defense`** | **Sorceress / Disciple of Varashta** | **`Spark#1` (`ci_es`)** | **5/5** | `2.946` (`cfg=[]`) | **`56.407`** / **`12.780`** | `29%` / **`12.049`** (**`1`**) | **75/75/75/100** | `16/16` (`95`) | `Enhanced Barrier` (`4.955,06 Ex`) | `2/2` | `8.039,8` |
| `easiest_play` | Witch / Infernalist | `Skeletal Arsonist#1` (`mid`) | **5/5** | `2.962`* (`Ease 100,0`) | `10.880` / `5.205` | `0%` / `3.300` (`2.007`) | **75/75/75/75** | `16/16` (`95`) | `Immaterial` (`34,91 Ex`) | `1/1` | `212,7` |
| **`best_budget`** | **Monk / Invoker** | **`Ice Strike#1` (`budget`)** | **5/5** | **`11.075`** (`8.795` / **`+25,93%`**) | `8.233` / `2.288` | `0%` / `29` (`1.839`) | `75/75/76/57` | **`16/16`** (`95`) | `Insulated Treads` (`1,59 Ex`) | `0/0` | **`40,6`** |
| `best_overall` | Warrior / Titan | `Sunder#1` | **5/5** | **`43.953`** (`cfg=[]`) | **`28.445`** / `3.531` | `52%` / `68` (`2.398`) | **75/75/75/75** | `16/16` (`95`) | `Spiked Shield` (`1.254,06 Ex`) | `3/3` | `4.325,4` |
| **`immortal_dps`** | **Warrior / Warbringer** | **`Sunder#1` (`max_block`)** | **5/5** | **`44.669`** (`cfg=[]`) | **`25.524`** / `2.781` | **`75%`** / `93` (`1.950`) | **77/75/75/75** | `16/16` (`95`) | `Spiked Shield` (`1.254,06 Ex`) | **`4/4`** | `4.317,7` |

- Guia dedicado: [builds/BUILD_INVULNERAVEL_DANO_MAXIMO.md](builds/BUILD_INVULNERAVEL_DANO_MAXIMO.md) (`immortal_dps`: `Turtle Charm` `75% Max Block` + `Renly's Training` `35% Base Block` + `Chernobog's Pillar` + `The Vertex` + `Legionstride` + `Nighthowl` + **`44.669 DPS`** com `cfg=[]`).
- `P2NN v2`: `NNUE_BYTES=281.096`, `KB_ENTRIES=1.140`, `KB_BYTES=414.394`, `ITEM=95,05% / MAE=8,11`, `PRICE=86,29% / MAE_LOG=0,841` (base `ln`, split `80/20 holdout`), `INTENT=94,85%` (`906` amostras, `6,641 s` CPU).
- Economia `poe.ninja` ao vivo: `Conquerors of Wraeclast` (`2.686` entradas em 22 endpoints, `792` linhas de únicos / **`507` nomes únicos distintos, `507/507` cobertos + `12` `pobOnlyUniques`**, `ex_per_div=291,0`, `gggEgress=0`). **`14/14` únicos equipados** e **`6/6` anoints** cotados ao vivo (`poe.ninja`).
- `\*` `Skeletal Arsonist#1` reporta DPS de minion (`dpsSource="minion"`, `playerDps=0`). Todos os 6 campeões fecham **`sup=5/5`**, **`ws=16/16` (`pobEff=95`)**, **`anoint XML==app==rec`**, **`rt=True`** e **`spiritUnreserved >= 0,0`** (5/6 com folga `>= 19,0`). Equipamentos **raros** usam `P2NN-v2` por padrão (`gggEgress=0`) ou cotação ao vivo via `--price-rares-trade` (`trade2-live`).

## Licença

MIT — veja [LICENSE](LICENSE).
