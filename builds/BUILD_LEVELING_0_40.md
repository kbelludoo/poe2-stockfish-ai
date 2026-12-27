# Build de Leveling 0 → 40 (Zero Respec, SSF) — PoE 2 `1_0`

Gerada **100% do zero** por `stockfish_builder.exe --goal leveling` (Nim 2.4+ `--mm:orc`, zero deps externas, `0` chamadas GGG, **zero XML pronto carregado**) e validada em 4 checkpoints reais da campanha no **PoB2 v0.27.0 headless** + simulador de campanha (`N=100` lutas por chefe de ato).

> **Nota sobre resistências no PoB2:** ao importar os XMLs, o PoB2 exibe a penalidade padrão de **endgame (`-60%` elemental)**; `Res Campanha` abaixo aplica a penalidade real de cada ato (Ato 1: `0%`, Ato 2: `-10%`, Ato 3: `-20%`). **`Max Hit Físico`** independe dessa penalidade elemental.

## Campeã de Leveling 0 → 40

- **Classe / Ascendência / Skill:** **`Witch / Lich` — `Essence Drain`**
- **Score médio (4 atos):** **`78.5/100`** · **Hard Gates (`Surv>=95%`, `1Shot<=5%`, `OOM<=10%`, `TTK<=45s`, `Mono`):** **`true`** · **Conforto (`Ease>=75`, informativo):** **`70.1`** (`false`)
- **Zero Respec (`Nv10 ⊂ Nv20 ⊂ Nv30 ⊂ Nv40`):** **`true`** · **Custo:** **`0 Ex` (SSF / itens de campanha)**

## Progressão Validada (Atos 1 → 3)

| Checkpoint | Chefe | Pts (Asc) | Gema (Q0) | Suportes Ativos (req<=Nv) | Métrica DPS | PoB → Real DPS | TTK | Vida / ES | Max Hit Físico | Res Campanha (F/C/L) | Res PoB2 -60% (F/C/L) | Sobrev. / 1Shot / OOM | Score | Veredito |
| :--- | :--- | :---: | :---: | :--- | :---: | :---: | ---: | :---: | ---: | :---: | :---: | :---: | ---: | :--- |
| **Nv. 10** | Ato 1 — Carrascos / Ogham | `10 (0)` | `Nv.4` | Considered Casting, Controlled Destruction | `CombinedDPS` | `40 → 40` | `31.0s` | `370/272` | `654` | `36/60/24` | `-24/0/-36` | `100.0%/0.0%/0.0%` | **79.7** | APROVADA (CAMPANHA SOLIDA) |
| **Nv. 20** | Fim Ato 1 — Conde Geonor | `20 (0)` | `Nv.6` | Considered Casting, Controlled Destruction | `CombinedDPS` | `148 → 149` | `28.3s` | `640/549` | `1267` | `72/75/54` | `12/30/-6` | `100.0%/0.0%/0.0%` | **81.9** | APROVADA (CAMPANHA SOLIDA) |
| **Nv. 30** | Fim Ato 2 — Jamanra | `30 (2)` | `Nv.8` | Considered Casting, Controlled Destruction, Living Lightning II | `CombinedDPS` | `258 → 258` | `38.0s` | `949/713` | `1755` | `75/62/75` | `75/12/75` | `100.0%/0.0%/0.0%` | **76.2** | APROVADA (CAMPANHA SOLIDA) |
| **Nv. 40** | Fim Ato 3 — Doryani | `42 (4)` | `Nv.10` | Considered Casting, Controlled Destruction, Living Lightning II | `CombinedDPS` | `498 → 498` | `37.2s` | `1272/923` | `2405` | `75/70/75` | `75/30/75` | `100.0%/0.0%/0.0%` | **76.7** | APROVADA (CAMPANHA SOLIDA) |

## Ranking dos 10 Arquétipos Testados (Nv. 10 → 40)

| Classe / Ascendência | Skill | Avg Score | Zero Respec | Hard Gates | Ease (médio) | Lv10 DPS | Lv20 DPS | Lv30 DPS | Lv40 DPS | Lv40 TTK | Lv40 OOM |
| :--- | :--- | ---: | :---: | :---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Witch / Lich | `Essence Drain` | **78.5** | `true` | `true` | 70.1 | 40 | 149 | 258 | 498 | 37.2s | 0.0% |
| Witch / Infernalist | `Skeletal Sniper` | **67.7** | `true` | `false` | 77.0 | 8 | 41 | 188 | 415 | 44.6s | 0.0% |
| Witch / Infernalist | `Skeletal Arsonist` | **63.1** | `true` | `false` | 76.3 | 8 | 21 | 152 | 262 | 70.8s | 0.0% |
| Sorceress / Stormweaver | `Arc` | **56.3** | `true` | `false` | 60.2 | 25 | 77 | 140 | 238 | 78.1s | 0.0% |
| Witch / Blood Mage | `Bone Cage` | **50.0** | `true` | `false` | 53.5 | 16 | 47 | 83 | 246 | 75.3s | 0.0% |
| Sorceress / Stormweaver | `Spark` | **49.9** | `true` | `false` | 55.0 | 15 | 46 | 84 | 153 | 999.0s | 0.0% |
| Mercenary / Witchhunter | `Explosive Grenade` | **41.1** | `true` | `false` | 55.9 | 5 | 24 | 40 | 111 | 999.0s | 0.0% |
| Ranger / Deadeye | `Lightning Arrow` | **39.5** | `true` | `false` | 50.4 | 10 | 50 | 99 | 235 | 79.1s | 0.0% |
| Monk / Invoker | `Ice Strike` | **33.4** | `true` | `false` | 38.2 | 11 | 60 | 117 | 571 | 32.6s | 0.0% |
| Warrior / Titan | `Rolling Slam` | **31.4** | `true` | `false` | 28.7 | 4 | 17 | 49 | 396 | 47.0s | 0.0% |

## Como importar cada checkpoint no PoB2 e no Guia do Exilado

- **Nv. 10 (Ato 1 início):** `builds/leveling_0_40_lv10.xml` · `builds/leveling_0_40_lv10.pob.txt`
- **Nv. 20 (Fim Ato 1 / Geonor):** `builds/leveling_0_40_lv20.xml` · `builds/leveling_0_40_lv20.pob.txt`
- **Nv. 30 (Fim Ato 2 / Jamanra + 1ª Ascendência):** `builds/leveling_0_40_lv30.xml` · `builds/leveling_0_40_lv30.pob.txt`
- **Nv. 40 (Fim Ato 3 / Doryani + 2ª Ascendência):** `builds/leveling_0_40_lv40.xml` · `builds/leveling_0_40_lv40.pob.txt`

## Telemetria da Criação

- Arquétipos testados: **`10`** · Avaliações PoB2+Sim: **`135`** (`base=40`, `minionProbes=15`, `supportProbes=80`) · Tempo total: **`65.72 s`** · Chamadas GGG: **`0`**
