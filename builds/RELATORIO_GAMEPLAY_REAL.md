# Auditoria PoB2 vs Gameplay Real — PoE 2 (`1_0`)

Gerado por **`gameplay_sim.exe`** (Nim 2.4+ `--mm:orc`, zero deps externas, 0% GPU, `0` chamadas GGG) acoplado ao **PoB2 v0.27.0 headless**, simulando tick-a-tick (`dt = 0,10 s`) **Mapa T15 Juiced** e **Boss Pinnacle T4** (`N = 200` lutas Monte Carlo determinísticas por build).

## Por que o PoB2 (“papel”) difere da Gameplay Real

1. **EHP vs One-Shot (Armadilha do Block):** o PoB2 mistura chance de Block/Evasion no EHP médio, mas se 1 slam físico de Pinnacle (`4.800`) passar pelos golpes não bloqueados com `MaxHitPhys < 4.800`, é morte instantânea (`ONE_SHOT_PHYS` / `PAPER_EHP_BLOCK_TRAP`).
2. **Cooldown / Glory ignorados no DPS médio:** skills como `Hammer of the Gods` exibem um hit gigante no PoB2, mas na gameplay real têm cooldown/restrição efetiva (`COOLDOWN_DPS_MIRAGE`).
3. **Sustento de Mana (`OOM_RISK`):** o PoB2 não corta o DPS quando o custo de mana por segundo supera a regeneração + leech + frasco.
4. **Cast-lock & Dodge Roll (`CAST_LOCK_RISK`):** builds melee/slam lentas param de bater durante o dodge roll e travam em animação; **minions, DoT e totens mantêm 100% do DPS** enquanto você desvia.
5. **Cadáveres em arena limpa (`CORPSE_ARENA_STARVATION`):** `Unearth` sem gerador de cadáver (`Sacrifice`/`Desecrate`/`Profane Ritual`) perde ramp-up inicial e uptime em boss.
6. **Delay de ES Recharge (`SLOW_RECOVERY`):** qualquer hit reinicia o delay do Energy Shield; sem regen/leech/Grim Feast/Ghost Dance, a recuperação real cai.

## Tabela Completa — PoB2 vs Gameplay Real (`18` builds)

| Build | Classe / Skill | PoB DPS | Boss Real DPS | Fidelidade | MHP Fís | One-Shot | OOM Boss | Sobrev. Boss | Mapa (s) | Facilidade | Score Real | Gaps |
| :--- | :--- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | :--- |
| `best_overall` | Infernalist (`Unearth`) | 151899 | 50127 | 33.0% | 4180 | 0.0% | 0.0% | 100.0% | 6.8 | 67.3 | **79.2** | ONE_SHOT_PHYS, CORPSE_ARENA_STARVATION, SLOW_RECOVERY |
| `best_defense` | Lich (`Essence Drain`) | 6703 | 6520 | 97.3% | 8630 | 0.0% | 3.0% | 63.0% | 180.1 | 54.9 | **68.4** | SLOW_RECOVERY, LOW_MAP_CLEAR |
| `04_chaos_lich_essencedrain` | Lich (`Essence Drain`) | 6842 | 6842 | 100.0% | 5983 | 0.0% | 0.0% | 8.5% | 78.0 | 53.5 | **54.1** | SLOW_RECOVERY |
| `easiest_play` | Infernalist (`Skeletal Arsonist Minion`) | 3986 | 3986 | 100.0% | 6697 | 0.0% | 0.0% | 1.0% | 163.0 | 64.1 | **52.7** | SLOW_RECOVERY, LOW_MAP_CLEAR |
| `05_bow_deadeye_lightningarrow` | Deadeye (`Lightning Arrow`) | 7295 | 6843 | 93.8% | 2397 | 7.0% | 0.5% | 0.0% | 120.7 | 46.1 | **46.6** | ONE_SHOT_PHYS, SLOW_RECOVERY, LOW_ELEM_MAXHIT, LOW_MAP_CLEAR |
| `immortal_dps` | Stormweaver (`Spark`) | 6496 | 1941 | 29.9% | 11029 | 0.0% | 68.6% | 100.0% | 180.1 | 41.5 | **46.4** | OOM_RISK, SLOW_RECOVERY, LOW_MAP_CLEAR |
| `01_minion_infernalist_arsonist` | Infernalist (`Skeletal Arsonist Minion`) | 1239 | 1239 | 100.0% | 3694 | 4.0% | 0.0% | 0.0% | 71.8 | 58.7 | **46.4** | ONE_SHOT_PHYS, SLOW_RECOVERY, LOW_ELEM_MAXHIT |
| `11_spear_amazon_lightningspear` | Amazon (`Lightning Spear`) | 4124 | 3908 | 94.8% | 2097 | 3.0% | 0.0% | 0.0% | 103.6 | 40.8 | **45.5** | ONE_SHOT_PHYS, SLOW_RECOVERY, LOW_ELEM_MAXHIT, LOW_MAP_CLEAR |
| `02_minion_spiritwalker_frostmage` | Spirit Walker (`Skeletal Frost Mage Minion`) | 900 | 900 | 100.0% | 3178 | 2.0% | 0.0% | 0.0% | 74.1 | 51.2 | **44.5** | ONE_SHOT_PHYS, SLOW_RECOVERY, LOW_ELEM_MAXHIT |
| `07_slam_titan_sunder` | Titan (`Sunder`) | 13631 | 13051 | 95.7% | 3708 | 3.5% | 0.0% | 0.0% | 67.0 | 18.5 | **44.1** | ONE_SHOT_PHYS, CAST_LOCK_RISK, SLOW_RECOVERY, LOW_ELEM_MAXHIT |
| `best_damage` | Smith of Kitava (`Hammer of the Gods`) | 383020 | 22751 | 5.9% | 2563 | 4.0% | 0.0% | 43.5% | 62.3 | 0.0 | **41.1** | ONE_SHOT_PHYS, COOLDOWN_DPS_MIRAGE, CAST_LOCK_RISK, SLOW_RECOVERY, LOW_ELEM_MAXHIT |
| `12_gloomswarm_ritualist` | Ritualist (`Punch`) | 3709 | 3515 | 94.8% | 2504 | 4.5% | 0.0% | 0.0% | 164.0 | 21.0 | **40.3** | ONE_SHOT_PHYS, SLOW_RECOVERY, LOW_ELEM_MAXHIT, LOW_MAP_CLEAR |
| `best_budget` | Invoker (`Ice Strike`) | 11075 | 7553 | 68.2% | 2288 | 0.0% | 29.9% | 0.0% | 40.9 | 19.6 | **32.6** | ONE_SHOT_PHYS, OOM_RISK, SLOW_RECOVERY, LOW_CHAOS_DEFENSE, LOW_ELEM_MAXHIT |
| `10_monk_invoker_icestrike` | Invoker (`Ice Strike`) | 4848 | 2724 | 56.2% | 2514 | 0.0% | 42.4% | 0.0% | 45.4 | 15.3 | **23.9** | ONE_SHOT_PHYS, OOM_RISK, SLOW_RECOVERY, LOW_ELEM_MAXHIT |
| `09_totem_warbringer_shockwave` | Warbringer (`Shockwave Slam`) | 1348 | 1306 | 96.9% | 3107 | 34.0% | 0.0% | 0.0% | 43.9 | 0.0 | **22.7** | ONE_SHOT_PHYS, CAST_LOCK_RISK, SLOW_RECOVERY, LOW_ELEM_MAXHIT |
| `03_spell_stormweaver_spark` | Stormweaver (`Spark`) | 3261 | 1572 | 48.2% | 4317 | 1.0% | 50.3% | 0.0% | 59.7 | 26.6 | **21.3** | ONE_SHOT_PHYS, OOM_RISK, SLOW_RECOVERY |
| `06_xbow_witchhunter_grenade` | Witchhunter (`Explosive Grenade`) | 14190 | 3364 | 23.7% | 4032 | 25.0% | 0.0% | 0.5% | 180.1 | 7.8 | **20.3** | ONE_SHOT_PHYS, COOLDOWN_DPS_MIRAGE, SLOW_RECOVERY, LOW_MAP_CLEAR |
| `08_tank_smith_shield_slam` | Smith of Kitava (`Rolling Slam`) | 0 | 0 | 0.0% | 3703 | 17.0% | 0.3% | 0.0% | 149.5 | 4.4 | **0.0** | PAPER_EHP_BLOCK_TRAP, CAST_LOCK_RISK, SLOW_RECOVERY, LOW_ELEM_MAXHIT, LOW_MAP_CLEAR |

## Campeã Otimizada na Gameplay Real (`builds/gameplay_real_champion`)

- **Base selecionada:** `best_overall` (`Witch / Infernalist`, skill **`Unearth`**)
- **Veredito:** **`EXCELENTE NA GAMEPLAY REAL`**
- **Anoint aplicado:** `Entropic Incarnation`
- **Arquivos gerados:** `builds/gameplay_real_champion.xml` e `builds/gameplay_real_champion.pob.txt` (round-trip verificado).

| Métrica | Antes (`best_overall`) | Depois (`gameplay_real_champion`) |
| :--- | ---: | ---: |
| PoB2 DPS | 151899 | **151899** |
| Boss Real DPS | 50127 | **151899** |
| Fidelidade PoB2→Gameplay | 33.0% | **100.0%** |
| Vida / ES | 2384 / 1345 | **2314 / 2342** |
| Max Hit Físico | 4180 | **5220** |
| One-Shot Pinnacle | 0.0% | **0.0%** |
| OOM Boss | 0.0% | **0.0%** |
| Sobrevivência Boss T4 | 100.0% | **100.0%** |
| Clear Mapa T15 (s) | 6.8 | **7.1** |
| Facilidade | 67.3 | **84.5** |
| Score Real | 79.2 | **95.6** |

### Mutações XML validadas no PoB2 + Simulador
- Skill WS2: +Sacrifice (remove dependencia de cadaveres em boss)
- Helmet: 100% increased Energy Shield
- Weapon 2: 110% increased Energy Shield
- Boots: 35% increased Movement Speed
- Ring 1: +90 to maximum Energy Shield
- Ring 2: +90 to maximum Energy Shield
- Amulet: +110 to maximum Energy Shield

### Como usar agora
1. Abra o Path of Building 2 → **Import/Export Build** → cole `builds/gameplay_real_champion.pob.txt` (ou abra `builds/gameplay_real_champion.xml`).
2. No **Guia do Exilado**, importe o mesmo arquivo em **Seguir Build**; o **Filtro Dinâmico por Build** (`Alt+Shift+F`) se ajusta automaticamente.

## Telemetria observacional (`Client.txt` local)

- Arquivo `Client.txt` local lido (somente leitura, últimos `2000000` bytes; **observacional — não altera os parâmetros T15/T4**).
- Zonas recentes: `290` · Mortes registradas: `27` · Tempo médio por zona: `219.2 s`.
- Últimas áreas: `Conquerors_Carver`, `Conquerors_Picts_Ritual`, `Conquerors_Picts_Village`, `Conquerors_GoblinCamp`, `Conquerors_Karui_Offence`, `Conquerors_LostMen_Ritual`, `Conquerors_QuarryCamp`, `Conquerors_Docks`.

## Telemetria da execução

- Tempo total: **`58.33 s`**
- Latência por build (PoB2 + 200 runs Monte Carlo): média **`619.3 ms`** · P99 **`1233.4 ms`** · máx **`1233.4 ms`**
- Chamadas GGG: **`0`** · GPU: **`0%`** · Python: **`0`**
