# poe2-stockfish-ai

IA nativa em **Nim 2.4+** (`--mm:orc`, zero dependências externas, zero Python, 0% GPU, 0 chamadas GGG) para Path of Exile 2: **estuda builds existentes** via ablação causal real no **Path of Building Community (PoE2) `1.0` headless**, **treina a NNUE `P2NN v2`** (`281.096` bytes), **descobre combos multi-peça automaticamente** via grafo de sinergias (`src/synergy_graph.nim`), monta o **loadout completo v4** (`src/endgame_loadout.nim`: multi-skill + **Weapon Set 2**, jewels, **anoint PoB2-medido**, **`{rune}` em todos os tiers**, flasks/charms, 6-mod gear) com **economia `poe.ninja` multi-categoria ao vivo** e **recria 5 builds campeãs distintas, `5/5` suportes ativos e auditáveis**.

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
   - **Economia pública `poe.ninja` multi-categoria** (`Currency`, `Delirium`, `Runes`, `SoulCores`, `Essences`, `Fragments`, `UncutGems` — `859` entradas convertidas de Divine → Exalted a `306,4 Ex/Div`, `0` chamadas GGG; `winhttp.dll` carregado dinamicamente em runtime, zero imports estáticos de rede no cabeçalho PE).
   - **Modo `--deep`**: busca ampliada (`iters >= 60`, sementes extras de árvore, até `10` candidatos de anoint e até `16` pts de troca Weapon Set 2).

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

## 5 Campeões Distintos Descobertos (v4 `--deep`, PoE2 `1.0`)

| Categoria | Classe / Ascendência | Skill | Sup | DPS (`noCfg` / Δ%) | EHP / MHP Fís | Res (F/C/L/Ch) | WS1/WS2 (`pobEff`) | `{rune}` | Anoint (unificado) | Custo (Ex) |
| :--- | :--- | :--- | :---: | :---: | :---: | :---: | :---: | :---: | :--- | ---: |
| `best_damage` | Huntress / Ritualist | `Shadow Illusion#3` | **5/5** | **`228.130`** (`183.221` / **`+24,5%`**) | `8.719` / `2.604` | **75/75/75/75** | `5/5` (`95`) | `2` | `Chakra of Elements` | `346,5` |
| `best_defense` | Witch / Lich | `Essence Drain#1` | **5/5** | `6.703` (`6.703` / `0,0%`) | `19.055` / **`8.919`** | **75/75/75/75** | `16/16` (`95`) | `4` | `Fleshcrafting` | `398,7` |
| `easiest_play` | Witch / Infernalist | `Skeletal Arsonist#1` (`mid`) | **5/5** | `3.986`* (`3.986` / `0,0%`) | `13.674` / `6.792` (`Ease 99,2`) | **75/75/75/75** | `16/16` (`95`) | `4` | `Among the Hordes` | `216,5` |
| `best_budget` | Monk / Invoker | `Ice Strike#1` (`budget`) | **5/5** | **`11.075`** (`8.795` / **`+25,9%`**) | `8.150` / `2.370` | `75/75/76/35` | `6/6` (`95`) | `4` | `Insulated Treads` (`1,66 Ex`) | **`15,7`** |
| `best_overall` | Warrior / Titan | `Sunder#1` | **5/5** | **`38.593`** (`38.593` / `0,0%`) | **`34.587`** / `3.902` (`Block 52%`) | **75/75/75/75** | `1/1` (`95`) | `4` | `Voll's Protection` | `367,6` |

- `P2NN v2`: `NNUE_BYTES=281.096`, `KB_ENTRIES=1.139`, `KB_BYTES=410.042`, `ITEM=95,62% / MAE=6,47`, `PRICE=86,14% / MAE_LOG=0,681`, `INTENT=96,32%` (`904` amostras, `7,401 s` CPU).
- Economia `poe.ninja` ao vivo: `Conquerors of Wraeclast` (`859` entradas em 7 categorias, `ex_per_div=306,37`, `gggEgress=0`).
- `\*` `Skeletal Arsonist#1` reporta DPS de minion (`dpsSource="minion"`, `playerDps=0`). Todos os 5 campeões têm `valid=true`, `treeConnected=true`, `pobEffectivePassivePoints=95`, `appliedAnoint == recommendedAnoint.notable`, `runesCount >= 2` e `spiritUnreserved >= 27`.
- Salto v3 → v4 `--deep` (PoB2 `1.0`): `best_damage` `180.516 → 228.130 DPS (+26,4%)`, `easiest_play` `2.690 → 3.986 DPS (+48,2%, Ease 97,9 → 99,2)`, `best_defense` `MHP 8.515 → 8.919`, `best_budget` `10.886 → 11.075 DPS` (`15,7 Ex` com runas + anoint + swap!), `best_overall` `36.101 → 38.593 DPS` (`EHP 32.829 → 34.587`).
- **Limites conhecidos (externos / fonte de dados):** `Fellflight` ausente no `Data/Uniques/` do PoB2 `1.0` local e `Gloomform` com texto pré-1.0; `poe.ninja` PoE2 não serve endpoint de `stash/Unique*` (únicos e raros usam `P2NN-v2`/fallback; óleos raros de anoint batem no teto conservador `80,0 Ex` sob `306,4 Ex/Div`).

## Licença

MIT — veja [LICENSE](LICENSE).
