# Análise Causal da Build — Huntress / Ritualist (`Shadow Illusion`)

Fonte analisada: `12_gloomswarm_ritualist.xml` · Motor: **PoB2 `1.0` headless (`CalcOffence/CalcDefence`) + NNUE `P2NN v2`** · Tempo: `9.88 s` · `gggEgress=0`.

## 1. Fatos Medidos Estaticamente no PoB2 `1.0` (sem bônus condicionais de Sprint/Set 2)

| Métrica | Valor Medido |
| :--- | :--- |
| Classe / Ascendência / Nível | **Huntress / Ritualist** (Lv `95`) |
| Skill Principal (Grupo 1) | `Shadow Illusion` (**5/5** suportes ativos) |
| **DPS Efetivo** (fonte: `player`) | **66316** (Hit médio `66316` · Vel `0.91/s` · Crítico `8.0%` / `230%`) |
| **Total EHP** | **7815** |
| Vida / ES | `2162` / `222` |
| Armour / Evasion / Block | `2647` (DR Fís. `21%`) / `0` / `36.0%` |
| Max Hit (Fís / Fogo / Gelo / Raio / Caos) | `2626 / 5298 / 5815 / 8514 / 9092` |
| Resistências (F / C / L / Ch) | `58% / 62% / 75% / 75%` |
| Spirit (total / livre) | `100` / `10` |
| Mana (total / livre) / Life Regen | `901` / `901` / `34.4/s` |
| Árvore Conectada | `144` nós (`35.%` dano / `16.%` defesa / `49.%` utilidade) |
| Custo Estimado (`P2NN v2` + `poe.ninja`) | **`75.4 Ex`** (`11` slots equipados) |

## 2. Ablação Causal de Suportes (PoB2 real)

| Suporte | Ativo no PoB2? | DPS sem ele | Ganho causal (%) | Papel |
| :--- | :---: | ---: | ---: | :--- |
| Vorana's Siege | Sim | 66316 | +0.00% | `utility_or_no_sheet_delta` |
| Embitter | Sim | 61029 | +7.97% | `measured_dps_gain` |
| Cold Attunement | Sim | 59092 | +10.89% | `measured_dps_gain` |
| Elemental Armament II | Sim | 62227 | +6.17% | `measured_dps_gain` |
| Brittle Armour | Sim | 66316 | +0.00% | `utility_or_no_sheet_delta` |

## 3. Ablação Causal de Todos os 11 Slots de Item (PoB2 real)

| Slot | Item | Perda DPS | Perda EHP | Perda MaxHit Fís | Δ Armour | Δ Block | Menor Res Elem após |
| :--- | :--- | ---: | ---: | ---: | ---: | ---: | ---: |
| Weapon 1 | Gloomswarm Greathammer | +95.0% | +0.0% | +0.0% | +0. | +0.0% | 58% |
| Weapon 2 | Chernobog's Pillar | +21.9% | +46.7% | +3.2% | +984. | +26.0% | 23% |
| Helmet | The Vertex | +1.5% | +6.9% | +4.5% | +446. | +0.0% | 58% |
| Body Armour | Gloomform | +8.7% | +14.3% | +6.9% | +386. | +0.0% | 43% |
| Gloves | Nightscale | +2.1% | +25.6% | +2.8% | +0. | +0.0% | 19% |
| Boots | Legionstride | +6.9% | +14.4% | +0.7% | +186. | +10.0% | 58% |
| Amulet | Fellflight | +2.9% | +0.3% | +0.3% | +0. | +0.0% | 58% |
| Ring 1 | Gloomswarm Band I | +3.3% | +31.8% | +8.6% | +0. | +0.0% | 29% |
| Ring 2 | Gloomswarm Band II | +0.0% | +41.2% | +7.7% | +296. | +0.0% | 15% |
| Ring 3 | Gloomswarm Band III | +2.2% | +32.0% | +6.7% | +0. | +0.0% | 31% |
| Belt | Gloomswarm Cord | +0.0% | +19.8% | +8.0% | +304. | +0.0% | 47% |

## 4. Ablação Causal de Keystones, Ascendência e Notáveis-Chave

| Nó | Tipo | Perda DPS | Perda EHP | Perda MaxHit Fís | Δ Armour | Δ Block |
| :--- | :--- | ---: | ---: | ---: | ---: | ---: |
| Mystic Attunement | `Ascendência` | +1.3% | +21.7% | +4.5% | +59. | +0.0% |
| Volatile Catalyst | `Notável` | +72.9% | -1.8% | +7.2% | +1871. | +0.0% |
| Crushing Verdict | `Notável` | +11.5% | +0.0% | +0.0% | +0. | +0.0% |
| Authority | `Notável` | +0.0% | +0.0% | +0.0% | +0. | +0.0% |
| Iron Reflexes | `Keystone` | +0.0% | -5.8% | +3.9% | +1173. | +0.0% |
| As the Whispers Demand | `Ascendência` | +0.0% | +0.0% | +0.0% | +0. | +0.0% |
| Giant's Blood | `Keystone` | +0.0% | -4.4% | -4.0% | +0. | +0.0% |
| Unfurled Finger | `Ascendência` | +4.2% | +41.7% | +10.1% | +59. | +0.0% |
| Devotion to the King | `Ascendência` | +0.0% | +0.0% | +0.0% | +0. | +0.0% |
| Lay Siege | `Notável` | +8.3% | +0.0% | +0.0% | +0. | +0.0% |

## 5. Avaliação NNUE (`P2NN v2`) Peça por Peça

| Slot | Item | Base | Tipo | Score (0–100) | Preço est. (Ex) | Fonte |
| :--- | :--- | :--- | :---: | ---: | ---: | :--- |
| Weapon 1 | Gloomswarm Greathammer | Ironwood Greathammer | Rare | 85.9 | 34.8 | `P2NN-v2` |
| Weapon 2 | Chernobog's Pillar | Blacksteel Tower Shield | Unique | 56.4 | 3.2 | `P2NN-v2` |
| Helmet | The Vertex | Tribal Mask | Unique | 34.3 | 1.2 | `P2NN-v2` |
| Body Armour | Gloomform | Waxed Jacket | Unique | 49.0 | 0.6 | `P2NN-v2` |
| Gloves | Nightscale | Pauascale Gloves | Unique | 44.3 | 0.6 | `P2NN-v2` |
| Boots | Legionstride | Rough Greaves | Unique | 69.1 | 1.1 | `P2NN-v2` |
| Amulet | Fellflight | Stellar Amulet | Unique | 29.8 | 0.5 | `P2NN-v2` |
| Ring 1 | Gloomswarm Band I | Prismatic Ring | Rare | 88.4 | 3.3 | `P2NN-v2` |
| Ring 2 | Gloomswarm Band II | Ruby Ring | Rare | 87.5 | 20.3 | `P2NN-v2` |
| Ring 3 | Gloomswarm Band III | Sapphire Ring | Rare | 71.1 | 9.2 | `P2NN-v2` |
| Belt | Gloomswarm Cord | Plate Belt | Rare | 74.7 | 0.6 | `P2NN-v2` |

## 6. Mecânicas Condicionais que o PoB2 Estático NÃO Ativa Automaticamente

- **Loop Auto-Bomber de Sprint (`Devotion to the King` → `Queen's Procession` + `Gloomform`):** cada acerto próprio durante o Sprint dispara **Shadow Illusion** escalado pela `Ironwood Greathammer` de 2 mãos (empunhada em 1 mão por `Giant's Blood`, sem requisito de atributo por `The Vertex`). O DPS real de mapa depende da taxa de gatilho (`Cooldown Recovery Rate`: `The Vertex` + `Ruby Ring` + `Volatile Catalyst` + `Authority` + `Heart of the Well`), não só de 1 golpe estático.
- **Defesa Multiplicada em Sprint (`Legionstride` + `Gloomform` + `Iron Reflexes`):** `Legionstride` dobra o Block enquanto corre (Sprint) e dá imunidade a Slows; `Gloomform` dobra Evasion enquanto corre (convertida inteiramente em Armour por `Iron Reflexes`), cega inimigos na Presence e reduz em 50% dano crítico e efeito de curses.
- **Combo Weapon Set 2 (`Fellflight` + `Winter's Bite` + `Arvil's Wheel`):** `Fellflight` gera **Power Charges** e **Rage** durante o Sprint e habilita `Feral`; `Pounce` + `Winter's Bite` garantem Freeze no Opening Blow ativando `Freezing Mark` + `Bhatair's Vengeance`; `Rend` consome Power Charges para dano extra de Raio.
- **Mitigação de Auto-Stun:** `Nightscale` (`Siren's Scales`) + Armour mitigam os auto-hits de `Queen's Procession` para impedir acúmulo de Stun Buildup.

## 7. Comparativo Direto vs os 5 Campeões do Stockfish (valores estáticos PoB2 `1.0`)

| Build | DPS | EHP | MaxHit Fís | Res (F/C/L/Ch) | Custo (Ex) |
| :--- | ---: | ---: | ---: | :--- | ---: |
| **Gloomswarm Ritualist (Mobalytics)** | 66316 | 7815 | 2626 | 58/62/75/75 | 75.4 |
| `best_damage` — Titan (`Sunder`) | 59229 | 7839 | 3327 | 75/75/75/75 | 269.2 |
| `best_defense` — Lich (`Essence Drain`) | 3253 | 18577 | 8607 | 75/75/75/75 | 369.4 |
| `easiest_play` — Witchhunter (`Explosive Grenade`) | 4761 | 17316 | 4175 | 75/75/75/75 | 97.1 |
| `best_budget` — Invoker (`Ice Strike`) | 8357 | 7673 | 2318 | 75/75/76/35 | 16.6 |
| `best_overall` — Invoker (`Ice Strike`) | 8357 | 7673 | 2318 | 75/75/76/35 | 16.6 |
