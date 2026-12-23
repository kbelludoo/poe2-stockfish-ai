# poe2-stockfish-ai

IA nativa em **Nim 2.4+** (`--mm:orc`, zero dependências externas, zero Python, 0% GPU, 0 chamadas GGG) para Path of Exile 2: **estuda builds existentes** via ablação causal real no **Path of Building Community (PoE2) `1.0` headless**, **treina a NNUE `P2NN v2`** (`281.096` bytes), **descobre combos multi-peça automaticamente** via grafo de sinergias (`src/synergy_graph.nim`), monta o **loadout completo v5** (`src/endgame_loadout.nim`: multi-skill + **Weapon Set 2 `16/16`**, jewels, **anoint PoB2-medido em raros e únicos**, **`{rune}` em todos os tiers**, flasks/charms, 6-mod gear), aplica **overlay de únicos Patch `1.0` do `corpus/`** (`Fellflight`, `Gloomform`, `Legionstride`) com **economia `poe.ninja` ao vivo em 12 endpoints** (`2.096` entradas, `754` únicos!) e **recria 5 builds campeãs distintas, `5/5` suportes ativos e auditáveis**.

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
   - **Economia pública `poe.ninja` ao vivo (12 endpoints, `0` chamadas GGG):** 7 endpoints Exchange (`Currency`, `Delirium`, `Runes`, `SoulCores`, `Essences`, `Fragments`, `UncutGems`) + **5 endpoints plurais de Uniques** (`UniqueWeapons`, `UniqueArmours`, `UniqueAccessories`, `UniqueFlasks`, `UniqueJewels`) — **`2.096` entradas** (`754` únicos, `ex_per_div=308,26`), convertidas de Divine → Exalted com **`10/10` únicos equipados** e **`5/5` anoints** precificados ao vivo (`poe.ninja`), sem teto artificial em óleos raros.
   - **Overlay de únicos Patch `1.0` (`mergeCorpusUniques`):** importa/atualiza automaticamente únicos mais recentes de `corpus/*.xml` (ex.: `Fellflight`, `Gloomform 1.0`, `Legionstride 1.0`), elevando o catálogo para `405` únicos e `3` pacotes atômicos descobertos automaticamente.
   - **Zero `<ConfigSet>` inerte:** flags sem impacto mensurável em DPS nem EHP são removidas automaticamente após reavaliação independente `noCfg`.
   - **Modo `--deep`**: busca ampliada (`iters >= 60`, sementes extras de árvore, até `10` candidatos de anoint e até `16` pts de troca Weapon Set 2 `16/16` em todos os 5 campeões).

## Estrutura

- `src/`: `build_study.nim`, `train_poe2_nnue.nim`, `stockfish_builder.nim`, `synergy_graph.nim`, `endgame_loadout.nim`, `poe2_ai_advisor.nim`, `pob_lua_host.nim`, `pob_build_xml.nim`, `inflate_pure.nim`, `win32.nim`
- `lua/`: `pob_headless_wrapper.lua`, `pob_simplegraphic.def.lua`, `stockfish_pob_bridge.lua`
- `corpus/`: 12 builds PoE 2 `1.0` (`.xml` + `.pob.txt`)
- `data/`: `poe2_full_game_db.json`, `build_study.json`, `poe2_nnue.poe2nn` (`281.096 B`), `poe2_kb.json`, `nnue_stats.json`, `anoints.json`, `augments.json`
- `builds/`: `ESTUDO_BUILDS.md`, `EXPLICACAO_BUILDS.md`, `ANALISE_GLOOMSWARM_RITUALIST.md`, `champions_report.json` e os 5 pares `.xml` / `.pob.txt`
- `tests/`: `test_all.nim` (6 testes automatizados)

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

# 3. Descobrir combos e recriar os 5 campeões (PoB2 real + poe.ninja multi-categoria, --deep, 0 GGG)
.\stockfish_builder.exe --repo-root . --study data/build_study.json --out builds --deep

# 4. Atualizar KB com os campeões recriados
.\train_poe2_nnue.exe --repo-root . --out data

# 5. Suíte standalone (7 testes)
nim c -r --mm:orc tests/test_all.nim
```

## 5 Campeões Distintos Descobertos (v5 `--deep`, PoE2 `1.0`)

| Categoria | Classe / Ascendência | Skill | Sup | DPS (`noCfg` / Δ%) | EHP (ΔEHP) / MHP Fís | Res (F/C/L/Ch) | WS1/WS2 (`pobEff`) | `{rune}` | Anoint (`poe.ninja`) | Únicos ao vivo | Custo (Ex) |
| :--- | :--- | :--- | :---: | :---: | :---: | :---: | :---: | :---: | :--- | :---: | ---: |
| `best_damage` | Huntress / Ritualist | `Shadow Illusion#3` | **5/5** | **`252.336`** (`199.198` / **`+26,68%`**) | `10.488` (`+6,14%`) / `2.359` | **75/75/75/75** | **`16/16`** (`95`) | `2` | `Chakra of Elements` (`589,80 Ex`) | `5/5` | `3.967,8` |
| `best_defense` | Witch / Lich | `Essence Drain#1` | **5/5** | `6.703` (`6.703` / `cfg=[]`) | `19.055` / **`8.919`** | **75/75/75/75** | **`16/16`** (`95`) | `4` | `Fleshcrafting` (`2.111,98 Ex`) | `0/0` | `2.430,7` |
| `easiest_play` | Witch / Infernalist | `Skeletal Arsonist#1` (`mid`) | **5/5** | `3.361`* (`Ease 100,0`) | `20.965` (**`+27,78%`**) / `5.078` | **75/75/75/75** | **`16/16`** (`95`) | `4` | `Immaterial` (`26,75 Ex`) | `2/2` | `215,4` |
| `best_budget` | Monk / Invoker | `Ice Strike#1` (`budget`) | **5/5** | **`11.075`** (`8.795` / **`+25,93%`**) | `8.584` / `2.370` | `75/75/76/57` | **`16/16`** (`95`) | `4` | `Insulated Treads` (`1,60 Ex`) | `0/0` | **`15,6`** |
| `best_overall` | Warrior / Titan | `Sunder#1` | **5/5** | **`43.953`** (`43.953` / `cfg=[]`) | **`30.489`** / `3.701` | **75/75/75/75** | **`16/16`** (`95`) | `4` | `Spiked Shield` (`989,27 Ex`) | `3/3` | `4.385,8` |

- `P2NN v2`: `NNUE_BYTES=281.096`, `KB_ENTRIES=1.139`, `KB_BYTES=410.046`, `ITEM=95,62% / MAE=6,47`, `PRICE=86,14% / MAE_LOG=0,681`, `INTENT=96,32%` (`904` amostras, `7,452 s` CPU).
- Economia `poe.ninja` ao vivo: `Conquerors of Wraeclast` (`2.096` entradas em 12 endpoints, `754` únicos, `ex_per_div=308,26`, `gggEgress=0`). **10/10 únicos equipados** e **5/5 anoints** com preço real ao vivo (`poe.ninja`): `The Vertex` (`3.082,6 Ex`), `Chernobog's Pillar` (`78,5 Ex`), `Fellflight` (`11,2 Ex`), `Legionstride` (`2,1 Ex`), `Gloomform` (`1,0 Ex`).
- `\*` `Skeletal Arsonist#1` reporta DPS de minion (`dpsSource="minion"`, `playerDps=0`). Todos os 5 campeões têm `valid=true`, `treeConnected=true`, `pobEffectivePassivePoints=95`, `ws=16/16`, `appliedAnoint == recommendedAnoint.notable`, `runesCount >= 2`, `spiritUnreserved >= 27` e zero `<ConfigSet>` inerte.
- Salto v4 → v5 `--deep` (PoB2 `1.0`): `best_damage` `228.130 → 252.336 DPS` (`+10,6%`, `+280%` vs Mobalytics `66.316`), `best_overall` `38.593 → 43.953 DPS` (`+13,9%`), `easiest_play` `EHP 13.674 → 20.965` (`Ease 99,2 → 100,0`), `best_budget` `Chaos Res 35% → 57%` (`15,6 Ex`).
- **Nota sobre dados raros:** equipamentos **raros** (não-únicos) continuam estimados por `P2NN-v2` (a `poe.ninja` não publica preço de itens raros aleatórios); todos os únicos, moedas, runas, soul cores e óleos de anoint são cotados ao vivo (`0` chamadas GGG).

## Licença

MIT — veja [LICENSE](LICENSE).
