# Build de Leveling 0 → 40 — Todas as 10 Classes / 27 Ascendências (SSF, Zero Respec)

Gerada **100% do zero** por `stockfish_builder.exe --goal leveling` (`Nim 2.4+ --mm:orc`, zero deps externas, `0` chamadas GGG, **zero XML pronto carregado**) testando **`10/10` classes** e **`27/27` ascendências** no **PoB2 v0.27.0 headless** (`N=100` lutas por chefe de ato).

> **Nota sobre resistências no PoB2:** ao importar os XMLs, o PoB2 exibe a penalidade padrão de **endgame (`-60%` elemental)**; `Res Campanha` abaixo aplica a penalidade real de cada ato (Ato 1 / Nv. 10–20: `0%`, Ato 2 / Nv. 30: `-10%`, Ato 3 / Nv. 40: `-20%`). **`Max Hit Físico`** independe dessa penalidade elemental.

## Campeã Geral SSF (`0 Ex`)

- **Classe / Ascendência / Skill:** **`Witch / Infernalist` — `Essence Drain`**
- **Score médio (4 atos):** **`78.4/100`** · **Speedrun Score:** **`49.3/100`** · **Hard Gates:** **`true`** · **Zero Respec:** **`true`** · **Ease (info):** **`70.0`**

## Progressão Validada (Atos 1 → 3)

| Checkpoint | Ato / Chefe | Nós (Pts/Asc) | Gema (`req`) | MaxExp | Métrica | PoB → Real DPS | TTK | Clear Zona | Vida / ES | MHP Fís | Res Camp. (F/C/L) | Res PoB2 `-60%` | Sobrev./1Shot/OOM | Score |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | ---: | ---: | :---: | ---: | :---: | :---: | :---: | ---: |
| **Nv. 10** | Ato 1 — Carrascos / Ogham | `11 (10/0)` | `Nv.4 (req 10)` | `4` | `CombinedDPS` | `40 → 40` | `31.0s` | `90.1s` | `370/272` | `698` | `36/60/24` | `-24/0/-36` | `100.0%/0.0%/0.0%` | **79.7** |
| **Nv. 20** | Fim Ato 1 — Conde Geonor | `21 (20/0)` | `Nv.6 (req 18)` | `4` | `CombinedDPS` | `148 → 149` | `28.3s` | `68.7s` | `640/549` | `1227` | `72/75/54` | `12/30/-6` | `100.0%/0.0%/0.0%` | **81.9** |
| **Nv. 30** | Fim Ato 2 — Jamanra | `34 (30/2)` | `Nv.8 (req 26)` | `4` | `CombinedDPS` | `258 → 258` | `38.0s` | `83.3s` | `949/713` | `1920` | `75/62/75` | `75/12/75` | `100.0%/0.0%/0.0%` | **76.2** |
| **Nv. 40** | Fim Ato 3 — Doryani | `48 (42/4)` | `Nv.10 (req 36)` | `4` | `CombinedDPS` | `498 → 498` | `37.2s` | `85.7s` | `1272/923` | `2151` | `75/70/75` | `75/30/75` | `99.0%/0.0%/0.0%` | **76.3** |

## Melhor Ascendência de Cada uma das 10 Classes (SSF 0 → 40)

| Classe / Ascendência | Skill | Avg Score | Speedrun | Hard Gates | Zero Respec | Lv10 | Lv20 | Lv30 | Lv40 DPS | Lv40 TTK | Clear Nv40 | Ease |
| :--- | :--- | ---: | ---: | :---: | :---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| **Witch / Infernalist** | `Essence Drain` | **78.4** | 49.3 | `true` | `true` | 40 | 149 | 258 | 498 | 37.2s | 85.7s | 70.0 |
| **Sorceress / Stormweaver** | `Essence Drain` | **76.5** | 44.8 | `true` | `true` | 40 | 146 | 223 | 433 | 42.8s | 95.8s | 70.1 |
| **Shadow / Assassin** | `Essence Drain` | **72.2** | 38.8 | `false` | `true` | 40 | 110 | 197 | 349 | 53.0s | 113.6s | 70.7 |
| **Monk / Martial Artist** | `Storm Wave` | **51.9** | 28.9 | `false` | `true` | 11 | 59 | 115 | 584 | 31.8s | 62.4s | 55.1 |
| **Druid / Shaman** | `Volcano` | **47.3** | 19.8 | `false` | `true` | 17 | 42 | 77 | 132 | 999.0s | 240.0s | 53.5 |
| **Ranger / Deadeye** | `Poisonburst Arrow` | **46.6** | 18.6 | `false` | `true` | 6 | 32 | 67 | 238 | 77.7s | 157.1s | 56.3 |
| **Duelist / Master at Arms** | `Cyclone` | **45.9** | 18.9 | `false` | `true` | 4 | 15 | 32 | 53 | 999.0s | 240.0s | 51.3 |
| **Huntress / Amazon** | `Glacial Lance` | **44.2** | 18.3 | `false` | `true` | 12 | 48 | 90 | 354 | 52.2s | 141.5s | 51.3 |
| **Warrior / Warbringer** | `Sunder` | **42.7** | 28.3 | `false` | `true` | 9 | 43 | 178 | 1142 | 16.3s | 42.0s | 33.2 |
| **Mercenary / Witchhunter** | `Explosive Grenade` | **41.9** | 22.9 | `false` | `true` | 5 | 24 | 40 | 111 | 999.0s | 240.0s | 55.2 |

## Ranking Completo — Todas as 27 Ascendências

| # | Classe / Ascendência | Skill | Avg Score | Hard Gates | Lv40 DPS | Lv40 TTK | Clear Nv40 | Ease |
| ---: | :--- | :--- | ---: | :---: | ---: | ---: | ---: | ---: |
| 1 | Witch / Infernalist | `Essence Drain` | 78.4 | `true` | 498 | 37.2s | 85.7s | 70.0 |
| 2 | Sorceress / Stormweaver | `Essence Drain` | 76.5 | `true` | 433 | 42.8s | 95.8s | 70.1 |
| 3 | Shadow / Assassin | `Essence Drain` | 72.2 | `false` | 349 | 53.0s | 113.6s | 70.7 |
| 4 | Witch / Blood Mage | `Skeletal Sniper` | 68.2 | `false` | 415 | 44.6s | 87.4s | 77.8 |
| 5 | Witch / Lich | `Skeletal Arsonist` | 63.0 | `false` | 245 | 75.4s | 134.5s | 76.4 |
| 6 | Sorceress / Chronomancer | `Arc` | 57.0 | `false` | 249 | 74.6s | 194.9s | 59.8 |
| 7 | Sorceress / Disciple of Varashta | `Spark` | 55.2 | `false` | 153 | 999.0s | 186.9s | 58.7 |
| 8 | Monk / Martial Artist | `Storm Wave` | 51.9 | `false` | 584 | 31.8s | 62.4s | 55.1 |
| 9 | Druid / Shaman | `Volcano` | 47.3 | `false` | 132 | 999.0s | 240.0s | 53.5 |
| 10 | Ranger / Deadeye | `Poisonburst Arrow` | 46.6 | `false` | 238 | 77.7s | 157.1s | 56.3 |
| 11 | Duelist / Master at Arms | `Cyclone` | 45.9 | `false` | 53 | 999.0s | 240.0s | 51.3 |
| 12 | Duelist / Knight | `Charged Slash` | 45.9 | `false` | 117 | 999.0s | 240.0s | 51.3 |
| 13 | Witch / Abyssal Lich | `Bone Cage` | 44.4 | `false` | 246 | 75.3s | 123.6s | 51.1 |
| 14 | Huntress / Amazon | `Glacial Lance` | 44.2 | `false` | 354 | 52.2s | 141.5s | 51.3 |
| 15 | Warrior / Warbringer | `Sunder` | 42.7 | `false` | 1142 | 16.3s | 42.0s | 33.2 |
| 16 | Mercenary / Witchhunter | `Explosive Grenade` | 41.9 | `false` | 111 | 999.0s | 240.0s | 55.2 |
| 17 | Monk / Acolyte of Chayula | `Tempest Flurry` | 41.0 | `false` | 1140 | 16.3s | 72.6s | 42.4 |
| 18 | Ranger / Pathfinder | `Lightning Arrow` | 40.0 | `false` | 213 | 87.2s | 138.5s | 52.0 |
| 19 | Mercenary / Tactician | `Gas Grenade` | 39.2 | `false` | 21 | 999.0s | 240.0s | 52.3 |
| 20 | Mercenary / Gemling Legionnaire | `Flash Grenade` | 37.1 | `false` | 56 | 999.0s | 240.0s | 52.3 |
| 21 | Huntress / Spirit Walker | `Lightning Spear` | 37.0 | `false` | 281 | 65.9s | 109.0s | 50.6 |
| 22 | Shadow / Infiltrator | `Freezing Trap` | 36.6 | `false` | 89 | 999.0s | 240.0s | 49.2 |
| 23 | Monk / Invoker | `Ice Strike` | 35.6 | `false` | 570 | 32.6s | 126.9s | 38.6 |
| 24 | Druid / Oracle | `Tornado` | 34.2 | `false` | 143 | 999.0s | 218.3s | 44.9 |
| 25 | Huntress / Ritualist | `Explosive Spear` | 33.9 | `false` | 152 | 999.0s | 240.0s | 50.8 |
| 26 | Warrior / Titan | `Rolling Slam` | 27.7 | `false` | 396 | 47.0s | 84.4s | 28.7 |
| 27 | Warrior / Smith of Kitava | `Earthquake` | 20.7 | `false` | 168 | 999.0s | 173.4s | 28.7 |

## Telemetria SSF

- Classes: **`10/10`** · Ascendências: **`27/27`** · Evals: **`219`** (`screen=36`, `base=108`, `minion=15`, `support=60`) · Tempo: **`71.72 s`** · Chamadas GGG: **`0`**
