# Benchmark de Leveling 0 → 40: IA (10 Classes) vs Rakin Mobalytics (`Keelhaul / Geyser`)

Comparação direta no **PoB2 v0.27.0 headless** + simulador de campanha (`N=100` lutas/chefe, `0` chamadas GGG, `loadedReadyBuilds=false`).

> **Física do `Geyser` (PoB2 `act_int.lua`):** o PoB2 marca `base_skill_show_average_damage_instead_of_dps` (exibe `AverageDamage` de **1 pulso**). Como cada Geyser pulsa a cada `150 ms` (`6,67/s`), dura `6 s`, acumula até `15` e dispara andando (`can_perform_skill_while_moving`), o simulador aplica multiplicador conservador de **3 Geysers sobrepostos (`20,0 pulsos/s`)** — o `geyserPulseAvg` bruto de 1 pulso é reportado separado em JSON.

> **Limite conhecido (`Glowswarm` Guard e cap de `INT`):** o PoB2 `v0.27.0` não simula o efeito *"Using a Mana Flask grants Guard equal to 100% of Flask's recovery amount for 4 seconds"* dos dois anéis `Glowswarm` nem o *Unwavering Stance* de sprint do `Ezomyte Peak`; `ΔSurv=+80.0%` é sintético sem Guard. Além disso, o PoB2 aplica o cap real de **`INT` sobre o nível da gema `Geyser`** (com `INT=34`, `Ref. Rakin` fica limitado a `Geyser Lv.6`, explicando o platô `659→666→674 DPS` entre `Lv20/30/40`; com `INT=48`, `Stormweaver` desbloqueia nível maior de `Geyser` — exatamente como o guia do Rakin recomenda *"keep leveling INT"*).

## Placar Direto (Nv. 10 → 40)

| Build | Classe / Asc / Skill | Avg Score | Speedrun | Hard Gates | Lv10 DPS / Clear | Lv20 DPS / Clear | Lv30 DPS / Clear | Lv40 DPS / TTK / Clear / Surv | Custo (`offline (fallback/sem poe.ninja; taxa ref 100 Ex/Div)`) |
| :--- | :--- | ---: | ---: | :---: | :---: | :---: | :---: | :---: | ---: |
| **Ref. Rakin** (sem peito) | `Shadow/Infiltrator` (`Geyser`) | 81.7 | **69.4** | `false` | 169 / 38.6s | 659 / 31.0s | 666 / 50.3s | 674 / 27.5s / 84.4s / 20.0% | `36.0 Ex` |
| **IA Twink Campeã** (`keel_wand`) | **`Sorceress/Stormweaver` (`Geyser`)** | **95.2** | **93.7** | `true` | 678 / 22.1s | 1504 / 22.7s | 2421 / 26.0s | 2539 / 7.3s / 34.7s / 100.0% | `36.0 Ex` |
| **IA SSF Campeã** (`0 Ex`) | `Witch/Infernalist` (`Essence Drain`) | 78.4 | 49.3 | `true` | — | — | — | 498 / 37.2s / 85.7s / 100% | **`0 Ex`** |

- **Veredito IA Twink vs Ref. Rakin:** **`IA TWINK SUPEROU/OTIMIZOU A REF. RAKIN`** (`ΔSpeedrun=+24.3`, `ΔAvg=+13.5`, `ΔLv40DPS=+1865`, `ΔClear=-49.7s`, `ΔSurv=+80.0%`)

## Ranking Twink Speedrun — Todas as 10 Classes (14 candidatos)

| # | Classe / Ascendência | Skill (`tag`) | Speedrun | Avg Score | Hard Gates | Lv40 DPS | Lv40 TTK | Clear Nv40 | Surv Nv40 | Custo |
| ---: | :--- | :--- | ---: | ---: | :---: | ---: | ---: | ---: | ---: | ---: |
| 1 | Sorceress / Stormweaver | `Geyser` (`keel_wand`) | **93.7** | 95.2 | `true` | 2539 | 7.3s | 34.7s | 100.0% | 36.0 Ex |
| 2 | Witch / Abyssal Lich | `Geyser` (`keel_wand`) | **92.0** | 95.2 | `true` | 2099 | 8.9s | 38.5s | 100.0% | 36.0 Ex |
| 3 | Shadow / Assassin | `Geyser` (`keel_wand`) | **85.6** | 94.0 | `true` | 1158 | 16.0s | 56.0s | 99.0% | 36.0 Ex |
| 4 | Druid / Oracle | `Geyser` (`keel_body`) | **78.5** | 90.2 | `false` | 864 | 21.5s | 70.2s | 80.0% | 36.0 Ex |
| 5 | Mercenary / Gemling Legionnaire | `Geyser` (`keel_wand`) | **73.3** | 89.8 | `false` | 699 | 26.5s | 82.8s | 88.0% | 36.0 Ex |
| 6 | Monk / Acolyte of Chayula | `Geyser` (`keel_body`) | **73.2** | 87.4 | `false` | 706 | 26.3s | 81.8s | 69.0% | 36.0 Ex |
| 7 | Shadow / Infiltrator | `Geyser` (`keel_body`) | **72.2** | 86.5 | `false` | 674 | 27.5s | 84.9s | 63.0% | 36.0 Ex |
| 8 | Warrior / Titan | `Geyser` (`keel_body`) | **56.4** | 76.4 | `false` | 397 | 46.7s | 133.5s | 13.0% | 36.0 Ex |
| 9 | Huntress / Amazon | `Geyser` (`keel_body`) | **55.3** | 73.8 | `false` | 411 | 45.0s | 128.4s | 7.0% | 36.0 Ex |
| 10 | Duelist / Master at Arms | `Geyser` (`keel_body`) | **54.4** | 74.0 | `false` | 381 | 48.7s | 138.5s | 5.0% | 36.0 Ex |
| 11 | Witch / Lich | `Essence Drain` (`ed_twink`) | **46.0** | 75.7 | `false` | 352 | 52.6s | 110.6s | 94.0% | 12.0 Ex |
| 12 | Warrior / Titan | `Sunder` (`sunder_twink`) | **32.2** | 48.1 | `false` | 1142 | 16.3s | 39.2s | 100.0% | 6.0 Ex |
| 13 | Ranger / Pathfinder | `Lightning Arrow` (`la_twink`) | **18.3** | 45.1 | `false` | 67 | 999.0s | 240.0s | 32.0% | 12.0 Ex |
| 14 | Monk / Acolyte of Chayula | `Storm Wave` (`sw_twink`) | **12.6** | 35.9 | `false` | 78 | 999.0s | 240.0s | 11.0% | 12.0 Ex |

## Artefatos

- **IA Twink (PoB2 + Guia do Exilado):** `builds/leveling_twink_lv{10,20,30,40}.{xml,pob.txt}`
- **Ref. Rakin (PoB2):** `builds/leveling_rakin_ref_lv{10,20,30,40}.xml`
- **Telemetria Twink:** `10/10` classes · `132` evals (`base=60`, `sup=72`) · `41.88 s` · `ggg_egress=0`
