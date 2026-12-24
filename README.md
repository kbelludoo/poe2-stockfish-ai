# poe2-stockfish-ai

IA nativa em **Nim 2.4+** (`--mm:orc`, zero dependências externas, zero Python, 0% GPU, 0 chamadas GGG) para Path of Exile 2: **lê 100% do catálogo real do Path of Building Community (PoE2) `v0.27.0` (`1.0`) headless** (`5.443` nós, `587` skills, `657` suportes, `1.609` bases, **`516` únicos incl. `16` Unique Jewels e `19` Unique Flasks/Charms — cobertura `504/504` (`100%`) dos únicos negociados na `poe.ninja`**, **`10.906` mods em 12 categorias exatas** incl. `68` `Bloodmarked`, `323` `Prospero's Coin` e `otherMods=0`, `82` essências, `26` emoções, `22` bosses), **estuda builds existentes** via ablação causal real, **treina a NNUE `P2NN v2`** (`281.096 B`), **descobre 10 pacotes de sinergia automaticamente** (`src/synergy_graph.nim`), monta o **loadout completo v6.1** (`src/endgame_loadout.nim`: multi-skill + **Weapon Set 2 `16/16`**, jewels, **anoint PoB2-medido em raros e únicos**, **`{rune}` em todos os tiers**, flasks/charms, 6-mod/Pure-ES/Normal-Masterwork gear), **auto-sincroniza únicos faltantes via `poe.ninja`** (`mergeNinjaUniques` + `data/ninja_uniques_overlay.json`), **cota `10/10` únicos + `6/6` anoints ao vivo na `poe.ninja` (22 endpoints)** e **gera 6 campeões distintos (`5/5` suportes ativos)** — incluindo a build dedicada **`immortal_dps` (Invulnerável + Dano Máximo)** em [builds/BUILD_INVULNERAVEL_DANO_MAXIMO.md](builds/BUILD_INVULNERAVEL_DANO_MAXIMO.md), que já equipa o único novo **`Nighthowl, Lunar Amulet`** do `v0.27.0`.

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
   - **Catálogo 100% desbloqueado do PoB2 `v0.27.0` (`0,98 s`):** todas as `1.609` bases, **`516` únicos** (`16` Unique Jewels + `19` Unique Flasks/Charms + `u_skipped=0` + overlay `corpus/` `1` + **auto-sync `poe.ninja` cobrindo `504/504` (`100%`) dos únicos negociados na liga**), **`10.906` mods** em 12 categorias exatas (`bloodmarked=68`, `coin=323`, `otherMods=0`, `580` grupos top-tier exportados), `82` essências, `26` emoções e `22` bosses, mais varredura ampla automática sobre as `587` active skills em `--deep`.
   - **5 arquiteturas imortais descobertas automaticamente (`synergy_graph.nim`):** `Warbringer 75% Max Block` (`Turtle Charm` + `Renly's Training`), `Smith of Kitava` (`Smith's Masterwork` + `Normal Body Armour` + `Crit Immune` + `Max Fire->All`), `Acolyte of Chayula` (`Chayula's Gift` `85% Chaos Res` + `20% Phys->Chaos` + Pure ES `ci_es`), e `Disciple of Varashta` (`Sacred Rituals` `60% ES->Armour` + `ci_es`).
   - **Poda individual de flags inertes + ablação por flag:** cada flag em `<ConfigSet>` é testada individualmente (`earnedConfigsAblation`); flags `0,0%/0,0%` são removidas automaticamente.
   - **Economia pública `poe.ninja` ao vivo (22 endpoints, `0` chamadas GGG):** 15 endpoints Exchange (`Currency`, `Delirium`, `Runes`, `SoulCores`, `Essences`, `Fragments`, `UncutGems`, `Ritual`, `Expedition`, `Breach`, `Abyss`, `Idols`, `LineageSupportGems`, `Verisium`, `Forgemarks`) + 7 endpoints plurais de Uniques (`Weapons`, `Armours`, `Accessories`, `Flasks`, `Jewels`, `Charms`, `Tablets`) — **`2.663` entradas** (`780` de únicos / `504` nomes únicos distintos, `504/504` cobertos, `ex_per_div=292,06`), **`10/10` únicos equipados** e **`6/6` anoints** cotados ao vivo (`poe.ninja`).
   - **Modo `--deep`**: busca ampliada (`iters >= 60`, sementes extras de árvore, até `10` candidatos de anoint e até `16` pts de troca Weapon Set 2 `16/16` em todos os 5 campeões).

## Estrutura

- `src/`: `build_study.nim`, `train_poe2_nnue.nim`, `stockfish_builder.nim`, `synergy_graph.nim`, `endgame_loadout.nim`, `poe2_ai_advisor.nim`, `pob_lua_host.nim`, `pob_build_xml.nim`, `inflate_pure.nim`, `win32.nim`
- `lua/`: `pob_headless_wrapper.lua`, `pob_simplegraphic.def.lua`, `stockfish_pob_bridge.lua`
- `corpus/`: 12 builds PoE 2 `1.0` (`.xml` + `.pob.txt`)
- `data/`: `poe2_full_game_db.json`, `build_study.json`, `ninja_uniques_overlay.json`, `poe2_nnue.poe2nn` (`281.096 B`), `poe2_kb.json`, `nnue_stats.json`, `anoints.json`, `augments.json`
- `builds/`: `ESTUDO_BUILDS.md`, `EXPLICACAO_BUILDS.md`, `BUILD_INVULNERAVEL_DANO_MAXIMO.md`, `ANALISE_GLOOMSWARM_RITUALIST.md`, `champions_report.json` e os 6 pares `.xml` / `.pob.txt`
- `tests/`: `test_all.nim` (8 testes automatizados)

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

# 5. Suíte standalone (8 testes)
nim c -r --mm:orc tests/test_all.nim
```

## 6 Campeões Distintos Descobertos (v6.1 `--deep`, PoB2 `v0.27.0`)

| Categoria | Classe / Ascendência | Skill (`mode`) | Sup | DPS (`noCfg` / Δ%) | EHP / MHP Fís | Blk / ES | Res (F/C/L/Ch) | WS (`pobEff`) | Anoint (`poe.ninja`) | Únicos | Total (Ex) |
| :--- | :--- | :--- | :---: | :---: | :---: | :---: | :---: | :---: | :--- | :---: | ---: |
| `best_damage` | Warrior / Titan | `Hammer of the Gods#1` | **5/5** | **`276.006`** (`220.586` / **`+25,12%`**) | `7.190` / `3.072` | `0%` / `68` | **75/75/75/75** | `16/16` (`95`) | `Left Hand of Darkness` (`3.205,72 Ex`) | `1/1` | `6.269,3` |
| `best_defense` | Witch / Lich | `Essence Drain#1` | **5/5** | `6.703` (`cfg=[]`) | `18.734` / **`8.776`** | `0%` / `5.359` | **75/75/75/75** | `16/16` (`95`) | `Fleshcrafting` (`2.701,44 Ex`) | `0/0` | `3.122,3` |
| `easiest_play` | Witch / Infernalist | `Skeletal Arsonist#1` (`mid`) | **5/5** | `2.962`* (`Ease 100,0`) | `20.563` / `4.984` | `50%` / `3.022` | **75/75/75/75** | `16/16` (`95`) | `Immaterial` (`35,44 Ex`) | `1/1` | `213,2` |
| `best_budget` | Monk / Invoker | `Ice Strike#1` (`mid`†) | **5/5** | **`9.626`** (`6.223` / **`+54,68%`**) | `7.997` / `2.033` | `0%` / `29` | **75/75/75/75** | `0/0` (`95`) | `Mass Rejuvenation` (`11,84 Ex`) | `1/1` | `161,8` |
| `best_overall` | Warrior / Titan | `Sunder#1` | **5/5** | **`43.953`** (`cfg=[]`) | **`28.445`** / `3.531` | `52%` / `68` | **75/75/75/75** | `16/16` (`95`) | `Spiked Shield` (`1.253,86 Ex`) | `3/3` | `4.335,9` |
| **`immortal_dps`** | **Warrior / Warbringer** | **`Sunder#1` (`max_block`)** | **5/5** | **`44.668`** (`cfg=[]`) | **`25.524`** / `2.781` | **`75%`** / `93` | **77/75/75/75** | `16/16` (`95`) | `Spiked Shield` (`1.253,86 Ex`) | `4/4` | `4.328,2` |

- Guia dedicado: [builds/BUILD_INVULNERAVEL_DANO_MAXIMO.md](builds/BUILD_INVULNERAVEL_DANO_MAXIMO.md) (`immortal_dps`: `Turtle Charm` `75% Max Block` + `Renly's Training` `35% Base Block` + `Chernobog's Pillar` + `The Vertex` + `Legionstride` + **`Nighthowl` (novo no `v0.27.0`!)** + `44.668 DPS` com `cfg=[]`).
- `P2NN v2`: `NNUE_BYTES=281.096`, `KB_ENTRIES=1.140`, `KB_BYTES=414.080`, `ITEM=95,05% / MAE=8,11`, `PRICE=86,29% / MAE_LOG=0,841`, `INTENT=95,59%` (`906` amostras, `6,240 s` CPU).
- Economia `poe.ninja` ao vivo: `Conquerors of Wraeclast` (`2.663` entradas em 22 endpoints, `780` de únicos / **`504` nomes únicos distintos, `504/504` cobertos**, `ex_per_div=292,06`, `gggEgress=0`). **10/10 únicos equipados** e **6/6 anoints** cotados ao vivo (`poe.ninja`).
- `\*` `Skeletal Arsonist#1` reporta DPS de minion (`dpsSource="minion"`, `playerDps=0`). `†` No `--deep` ao vivo, nenhum candidato `tier=budget` fechou custo `<= 50 Ex` com todas as resistências em `75%`; o seletor caiu honestamente para o menor custo válido (`161,8 Ex`, `ws=0/0` por `WS2_SKIP` ao ultrapassar o teto).
- **Mudança real capturada pelo PoB2 `v0.27.0`:** a sub-skill `Shadow Illusion#3` foi corrigida no upstream (`v0.27.0`), cedendo `best_damage` para **`Hammer of the Gods#1` (`276.006 DPS`)** e `best_overall` para **`Sunder#1` (`43.953 DPS` / `28.445 EHP`, `cfg=[]`)**.
- **Nota sobre `best_defense` vs `best_overall` vs `immortal_dps`:** `best_defense` prioriza `MaxHitPhys` (anti-one-shot: **`8.776`**), `best_overall` equilibra DPS (`43.953`), EHP (`28.445`) e `MHP` (`3.531`), enquanto `immortal_dps` trava **`75%` Block** + **`77/75/75/75`** + **`44.668 DPS`** sem depender de nenhum flag de `<ConfigSet>`. Equipamentos **raros** continuam estimados por `P2NN-v2` (a `poe.ninja` não publica preço de itens raros aleatórios).

## Licença

MIT — veja [LICENSE](LICENSE).
