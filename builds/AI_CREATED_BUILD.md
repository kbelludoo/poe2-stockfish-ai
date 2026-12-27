# Build Criada do Zero pela IA — Gameplay Real (PoE 2 `1_0`)

Gerada **100% do zero** por `stockfish_builder.exe --goal gameplay_real --deep` (Nim 2.4+ `--mm:orc`, zero deps externas, `0` chamadas GGG, **zero leitura de XML pronto de `builds/` ou `corpus/`**) acoplado ao **PoB2 v0.27.0 headless** e ao **Simulador T15/T4 (`gameplay_sim.nim`)**.

## Campeã Inédita Criada do Zero

- **Classe / Ascendência:** `Witch / Infernalist`
- **Skill Principal:** **`Skeletal Sniper`** (`ci_es`)
- **Suportes Ativos (5/5 validados no PoB2):** `Feeding Frenzy II`, `Hulking Minions`, `Minion Mastery`, `Crazed Minions`, `Minion Instability`
- **Skills Auxiliares:** `Demon Magus`, `Elemental Weakness`, `Pain Offering`, `Pyromantic Pact`, `Skeletal Sniper`, `Summon Infernal Hound`
- **Anoint acessível:** **`First Teachings of the Keeper`** (`82.4 Ex` · fonte: `poe.ninja`)
- **Custo Total Estimado:** **`329.0 Ex`** · **Liga:** `Conquerors of Wraeclast`
- **Árvore Conectada:** `119` nós (`WS1: 16` · `WS2: 16`) · **Novidade (Jaccard máx vs corpus/builds):** **`0.874`** (mais próxima: `builds/immortal_dps`)
- **Veredito Gameplay Real (`N=200`):** **`EXCELENTE NA GAMEPLAY REAL`**

| Métrica | Valor Real (PoB2 + Simulador T15/T4) |
| :--- | ---: |
| PoB2 DPS → Boss Real DPS | `33654.` → **`33052.`** (`98.2%` fidelidade) |
| Vida / Energy Shield | **`1. / 14927.`** |
| Resistências (F/C/L/Ch) | **`75./75./75./100.`** |
| Max Hit Físico / Caos | **`14928.`** / `0.` |
| Spirit (total / livre) | **`329.`** / **`14.`** |
| One-Shot Pinnacle / OOM Boss | **`0.0%`** / **`0.0%`** |
| Sobrevivência Boss T4 / Clear Mapa T15 | **`100.0%`** / **`31.5 s`** |
| Facilidade / Score Real | **`80.5`** / **`90.0/100`** |
| Máx. mods explícitos em raros | **`6 / 6`** |

## Finalistas Refinados (`GP-REF`)

| Ascendência / Skill | Modo | Count | ActMin | PoB DPS | Boss Real | MHP Fís | 1Shot | OOM | Sobrev. | Ease | Score | Custo (Ex) | MaxExp |
| :--- | :--- | :---: | :---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | :---: |
| Infernalist (`Skeletal Sniper`) | `ci_es` | 9 | 9 | 33654 | 33052 | 14928 | 0.0% | 0.0% | 100.0% | 80.5 | **90.0** | 329.0 | 6 |
| Lich (`Skeletal Arsonist`) | `ci_es` | 7 | 7 | 21612 | 21117 | 16188 | 0.0% | 0.0% | 100.0% | 80.5 | **88.6** | 329.0 | 6 |
| Infernalist (`Skeletal Arsonist`) | `ci_es` | 7 | 7 | 17009 | 16550 | 14662 | 0.0% | 0.0% | 100.0% | 80.5 | **87.9** | 320.5 | 6 |
| Infernalist (`Skeletal Frost Mage`) | `pure_es` | 6 | 6 | 21174 | 20704 | 3421 | 2.5% | 0.0% | 92.5% | 64.8 | **82.2** | 359.2 | 6 |

## Detalhamento de Custo dos Itens (Campeã)

| Slot | Base | Mods explícitos | Custo (Ex) |
| :--- | :--- | :---: | ---: |
| Weapon 1 | Hallowed Sceptre | 3 | 45.7 |
| Weapon 2 | Tasalian Focus | 4 | 39.4 |
| Helmet | Ancestral Tiara | 6 | 14.4 |
| Body Armour | Feathered Raiment | 6 | 24.1 |
| Gloves | Sirenscale Gloves | 5 | 11.6 |
| Boots | Sekhema Sandals | 6 | 22.2 |
| Amulet | Absent Amulet | 5 | 45.7 |
| Ring 1 | Biostatic Ring | 5 | 6.7 |
| Ring 2 | Biostatic Ring | 5 | 6.7 |
| Belt | Fine Belt | 5 | 6.6 |

## Top 10 Candidatos Explorados do Zero

| Ascendência / Skill | Modo | Sup | PoB DPS | Boss Real | MHP Fís | 1Shot | OOM | Sobrev. | Ease | Score | Custo (Ex) |
| :--- | :--- | :---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Infernalist (`Skeletal Sniper`) | `ci_es` | 5 | 3392 | 3295 | 14928 | 0.0% | 0.0% | 100.0% | 83.5 | **83.8** | 317.0 |
| Lich (`Skeletal Arsonist`) | `ci_es` | 5 | 2680 | 2604 | 16188 | 0.0% | 0.0% | 100.0% | 83.5 | **83.1** | 317.0 |
| Infernalist (`Skeletal Arsonist`) | `ci_es` | 5 | 2021 | 1963 | 14662 | 0.0% | 0.0% | 100.0% | 83.5 | **82.2** | 308.5 |
| Infernalist (`Skeletal Arsonist`) | `pure_es` | 5 | 2444 | 2378 | 5889 | 0.0% | 0.0% | 7.5% | 64.5 | **52.7** | 392.7 |
| Infernalist (`Skeletal Frost Mage`) | `pure_es` | 4 | 3120 | 3037 | 6037 | 0.0% | 0.0% | 12.5% | 64.5 | **54.9** | 398.7 |
| Infernalist (`Skeletal Frost Mage`) | `ci_es` | 4 | 2455 | 2385 | 14928 | 0.0% | 0.0% | 100.0% | 83.5 | **82.8** | 317.0 |
| Infernalist (`Skeletal Sniper`) | `pure_es` | 5 | 3929 | 3828 | 6037 | 0.0% | 0.0% | 5.0% | 64.5 | **53.5** | 398.7 |
| Infernalist (`Skeletal Storm Mage`) | `pure_es` | 4 | 3571 | 3476 | 6037 | 0.0% | 0.0% | 12.5% | 64.5 | **55.3** | 398.7 |
| Infernalist (`Skeletal Storm Mage`) | `ci_es` | 4 | 2809 | 2729 | 14380 | 0.0% | 0.0% | 100.0% | 83.5 | **83.2** | 317.0 |
| Infernalist (`Skeletal Reaver`) | `pure_es` | 4 | 1630 | 1586 | 5889 | 0.0% | 0.0% | 12.5% | 64.5 | **53.0** | 392.7 |

## Como importar agora

1. Abra o **Path of Building 2** → **Import/Export Build** → cole `builds/ai_created_gameplay_build.pob.txt` (ou abra `builds/ai_created_gameplay_build.xml`).
2. No **Guia do Exilado**, importe o mesmo arquivo em **Seguir Build** (`Alt+Shift+F` atualiza o filtro dinâmico).

## Telemetria da Criação

- Candidatos explorados: **`27`** · Finalistas refinados: **`4`** · Avaliações PoB2+Sim: **`288`**
- Tempo total: **`223.24 s`** (`catalog=1.57s`, `explore=43.74s`, `refine=171.80s`)
- Latência por avaliação: média **`657.2 ms`** · P99 **`1415.3 ms`** · máx **`1535.3 ms`**
- Chamadas GGG: **`0`** · GPU: **`0%`** · Python: **`0`**
