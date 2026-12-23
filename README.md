# poe2-stockfish-ai

IA nativa em **Nim 2.4+** (`--mm:orc`, zero dependências externas, zero Python, 0% GPU, 0 chamadas GGG) para Path of Exile 2: **lê 100% do catálogo real do Path of Building Community (PoE2) `1.0` headless** (`5.422` nós, `586` skills, `657` suportes, `1.609` bases, `444` únicos incl. **Unique Jewels/Flasks/Charms**, **`10.833` mods em 10 tabelas**, `82` essências, `26` emoções, `22` bosses), **estuda builds existentes** via ablação causal real, **treina a NNUE `P2NN v2`** (`281.096 B`), **descobre 10 pacotes de sinergia automaticamente** (`src/synergy_graph.nim`), monta o **loadout completo v6** (`src/endgame_loadout.nim`: multi-skill + **Weapon Set 2 `16/16`**, jewels, **anoint PoB2-medido em raros e únicos**, **`{rune}` em todos os tiers**, flasks/charms, 6-mod/Pure-ES/Normal-Masterwork gear), **cota `15/15` únicos + `6/6` anoints ao vivo na `poe.ninja` (12 endpoints)** e **gera 6 campeões distintos (`5/5` suportes ativos)** — incluindo a build dedicada **`immortal_dps` (Invulnerável + Dano Máximo)** em [builds/BUILD_INVULNERAVEL_DANO_MAXIMO.md](builds/BUILD_INVULNERAVEL_DANO_MAXIMO.md).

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
   - **Catálogo 100% desbloqueado do PoB2 `1.0` (`0,70 s`):** todas as `1.609` bases, `444` únicos (`15` Unique Jewels + `18` Unique Flasks/Charms + overlay `corpus/` com `Fellflight`, `Gloomform 1.0`, `Legionstride 1.0`), **`10.833` mods** nas 10 tabelas `data.itemMods` (`580` grupos top-tier exportados), `82` essências, `26` emoções e `22` bosses, mais varredura ampla automática sobre as `586` active skills em `--deep`.
   - **5 arquiteturas imortais descobertas automaticamente (`synergy_graph.nim`):** `Warbringer 75% Max Block` (`Turtle Charm` + `Renly's Training`), `Smith of Kitava` (`Smith's Masterwork` + `Normal Body Armour` + `Crit Immune` + `Max Fire->All`), `Acolyte of Chayula` (`Chayula's Gift` `85% Chaos Res` + `20% Phys->Chaos` + Pure ES `ci_es`), e `Disciple of Varashta` (`Sacred Rituals` `60% ES->Armour` + `ci_es`).
   - **Poda individual de flags inertes + ablação por flag:** cada flag em `<ConfigSet>` é testada individualmente (`earnedConfigsAblation`); flags `0,0%/0,0%` são removidas automaticamente.
   - **Economia pública `poe.ninja` ao vivo (12 endpoints, `0` chamadas GGG):** 7 endpoints Exchange + 5 endpoints plurais de Uniques — **`2.096` entradas** (`754` únicos, `ex_per_div=308,26`), **`15/15` únicos equipados** e **`6/6` anoints** cotados ao vivo (`poe.ninja`).
   - **Modo `--deep`**: busca ampliada (`iters >= 60`, sementes extras de árvore, até `10` candidatos de anoint e até `16` pts de troca Weapon Set 2 `16/16` em todos os 5 campeões).

## Estrutura

- `src/`: `build_study.nim`, `train_poe2_nnue.nim`, `stockfish_builder.nim`, `synergy_graph.nim`, `endgame_loadout.nim`, `poe2_ai_advisor.nim`, `pob_lua_host.nim`, `pob_build_xml.nim`, `inflate_pure.nim`, `win32.nim`
- `lua/`: `pob_headless_wrapper.lua`, `pob_simplegraphic.def.lua`, `stockfish_pob_bridge.lua`
- `corpus/`: 12 builds PoE 2 `1.0` (`.xml` + `.pob.txt`)
- `data/`: `poe2_full_game_db.json`, `build_study.json`, `poe2_nnue.poe2nn` (`281.096 B`), `poe2_kb.json`, `nnue_stats.json`, `anoints.json`, `augments.json`
- `builds/`: `ESTUDO_BUILDS.md`, `EXPLICACAO_BUILDS.md`, `BUILD_INVULNERAVEL_DANO_MAXIMO.md`, `ANALISE_GLOOMSWARM_RITUALIST.md`, `champions_report.json` e os 6 pares `.xml` / `.pob.txt`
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

## 6 Campeões Distintos Descobertos (v6 `--deep`, PoE2 `1.0`)

| Categoria | Classe / Ascendência | Skill (`mode`) | Sup | DPS (`noCfg` / Δ%) | EHP (ΔEHP) / MHP Fís | Blk / ES | Res (F/C/L/Ch) | WS (`pobEff`) | Anoint (`poe.ninja`) | Únicos | Total (Ex) |
| :--- | :--- | :--- | :---: | :---: | :---: | :---: | :---: | :---: | :--- | :---: | ---: |
| `best_damage` | Warrior / Warbringer | `Shadow Illusion#3` (`max_block`) | **5/5** | **`262.658`** (`195.494` / **`+34,36%`**) | `13.020` (`+28,8%`) / `2.081` | **`75%`** / `136` | **79/75/75/75** | `16/16` (`95`) | `Chakra of Elements` (`589,80 Ex`) | `5/5` | `3.937,0` |
| `best_defense` | Witch / Lich | `Essence Drain#1` | **5/5** | `6.703` (`cfg=[]`) | `19.055` / **`8.919`** | `0%` / `5.367` | **75/75/75/75** | `16/16` (`95`) | `Fleshcrafting` (`2.111,98 Ex`) | `0/0` | `2.430,7` |
| `easiest_play` | Witch / Infernalist | `Skeletal Arsonist#1` (`mid`) | **5/5** | `2.962`* (`Ease 100,0`) | `20.965` (`+27,78%`) / `5.078` | `50%` / `3.027` | **75/75/75/75** | `16/16` (`95`) | `Immaterial` (`26,75 Ex`) | `2/2` | `215,4` |
| `best_budget` | Monk / Invoker | `Ice Strike#1` (`budget`) | **5/5** | **`11.075`** (`8.795` / **`+25,93%`**) | `8.584` / `2.370` | `0%` / `29` | `75/75/76/57` | `16/16` (`95`) | `Insulated Treads` (`1,60 Ex`) | `0/0` | **`15,6`** |
| `best_overall` | Monk / Acolyte of Chayula | `Shadow Illusion#3` (`ci_es`) | **5/5** | **`100.880`** (`77.318` / **`+30,48%`**) | **`29.769`** (`+16,67%`) / **`6.429`** | `52%` / **`5.079`** | **75/75/75/85** | `16/16` (`95`) | `Vigilance` (`9,18 Ex`) | `4/4` | `3.257,9` |
| **`immortal_dps`** | **Warrior / Warbringer** | **`Sunder#1` (`max_block`)** | **5/5** | **`43.924`** (`35.007` / **`+25,47%`**) | **`25.031`** / `2.875` | **`75%`** / `68` | **77/75/75/75** | `16/16` (`95`) | `Spiked Shield` (`989,27 Ex`) | `4/4` | `4.384,0` |

- Guia dedicado: [builds/BUILD_INVULNERAVEL_DANO_MAXIMO.md](builds/BUILD_INVULNERAVEL_DANO_MAXIMO.md) (`immortal_dps`: `Turtle Charm` `75% Max Block` + `Renly's Training` `35% Base Block` + `Chernobog's Pillar` + `Lay Siege` + `43.924 DPS`).
- `P2NN v2`: `NNUE_BYTES=281.096`, `KB_ENTRIES=1.140`, `KB_BYTES=413.278`, `ITEM=95,05% / MAE=8,11`, `PRICE=86,29% / MAE_LOG=0,841`, `INTENT=94,85%` (`906` amostras, `6,129 s` CPU).
- Economia `poe.ninja` ao vivo: `Conquerors of Wraeclast` (`2.096` entradas em 12 endpoints, `754` únicos, `ex_per_div=308,26`, `gggEgress=0`). **15/15 únicos equipados** e **6/6 anoints** cotados ao vivo (`poe.ninja`).
- `\*` `Skeletal Arsonist#1` reporta DPS de minion (`dpsSource="minion"`, `playerDps=0`). Todos os 6 campeões têm `valid=true`, `treeConnected=true`, `pobEffectivePassivePoints=95`, `ws=16/16`, `appliedAnoint == recommendedAnoint.notable`, `runesCount >= 2`, `spiritUnreserved >= 27` e zero flag inerte em `<ConfigSet>`.
- **Nota sobre `best_defense` vs `best_overall`:** `best_defense` prioriza `MaxHitPhys` (anti-one-shot: **`8.919`**), enquanto `best_overall` equilibra DPS (`100.880`), EHP (`29.769`), `MHP` (`6.429`), `ES` (`5.079`) e `85% Chaos Res`. Equipamentos **raros** continuam estimados por `P2NN-v2` (a `poe.ninja` não publica preço de itens raros aleatórios).

## Licença

MIT — veja [LICENSE](LICENSE).
