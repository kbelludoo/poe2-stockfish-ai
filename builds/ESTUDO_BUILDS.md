# Estudo Causal das Builds Existentes — PoE 2 (`1_0`)

Gerado por **`build_study.exe` (Nim puro + PoB2 `1.0` headless)** analisando **`11` builds reais** em `33.50 s` (`gggEgress=0`). Cada suporte e slot-chave foi removido individualmente (ablação causal contrafactual) no motor real `CalcOffence/CalcDefence` do PoB2 para medir exatamente **por que** a build funciona.

## Resumo Comparativo do Corpus

| Build | Classe / Ascendência | Skill | Tipo | DPS | EHP | MaxHit P/E/Ch | Res | Suportes | Custo (Ex) |
| :--- | :--- | :--- | :--- | ---: | ---: | :--- | :--- | :---: | ---: |
| `01_minion_infernalist_arsonist.xml` | Witch / Infernalist | Skeletal Arsonist | `minion` | 1239 | 7440 | 3744/11929/8414 | 75/75/75/75 | 5/5 | 466.4 |
| `02_minion_spiritwalker_frostmage.xml` | Huntress / Spirit Walker | Skeletal Frost Mage | `minion` | 900 | 7249 | 3309/11818/11276 | 75/75/75/75 | 5/5 | 466.4 |
| `03_spell_stormweaver_spark.xml` | Sorceress / Stormweaver | Spark | `spell` | 2618 | 9545 | 4445/15875/13482 | 75/75/75/75 | 5/5 | 353.4 |
| `04_chaos_lich_essencedrain.xml` | Witch / Lich | Essence Drain | `spell` | 6842 | 13223 | 6113/21834/17075 | 75/75/75/75 | 5/5 | 353.4 |
| `05_bow_deadeye_lightningarrow.xml` | Ranger / Deadeye | Lightning Arrow | `bow` | 7295 | 10153 | 2538/8739/9788 | 75/75/75/75 | 5/5 | 329.0 |
| `06_xbow_witchhunter_grenade.xml` | Mercenary / Witchhunter | Explosive Grenade | `crossbow` | 14190 | 16628 | 4164/14855/16637 | 75/75/75/75 | 5/5 | 328.4 |
| `07_slam_titan_sunder.xml` | Warrior / Titan | Sunder | `melee` | 13631 | 11982 | 3877/10301/11338 | 75/75/75/75 | 5/5 | 306.5 |
| `08_tank_smith_shield_slam.xml` | Warrior / Smith of Kitava | Rolling Slam | `melee_shield` | 1102 | 14943 | 3529/8946/10300 | 75/75/75/75 | 5/5 | 326.4 |
| `09_totem_warbringer_shockwave.xml` | Warrior / Warbringer | Shockwave Totem | `totem` | 0 | 9200 | 3252/8868/9781 | 75/75/75/75 | 2/5 | 306.5 |
| `10_monk_invoker_icestrike.xml` | Monk / Invoker | Ice Strike | `monk` | 4848 | 10508 | 2641/7761/8634 | 75/75/75/75 | 5/5 | 147.0 |
| `11_spear_amazon_lightningspear.xml` | Huntress / Amazon | Lightning Spear | `spear` | 4124 | 8469 | 2225/7657/8576 | 75/75/75/75 | 5/5 | 156.0 |

---

## Witch / Infernalist — `Skeletal Arsonist` (`01_minion_infernalist_arsonist.xml`)

- **Por que funciona:** Build **Witch / Infernalist** (`Skeletal Arsonist`, tipo `minion`) atinge **1239. DPS** (`minion`), **7440. EHP** e Max Hit Fís/Elem/Caos `3744/11929/8414` por **`466.4 Ex`**. O principal multiplicador causal medido é **Feeding Frenzy II** (`+29.9% DPS`). Remover **Weapon 1** reduz `57.5%` do DPS; remover **Weapon 2** reduz `26.9%` do EHP. Árvore com `103` nós (`32.%` dano / `48.%` defesa / `20.%` utilidade).
- **Diagnóstico:** Gargalos detectados: dps_baixo(1239), custo_alto(466.4Ex), sem_mitigacao_fisica_armour_ou_block.
- **Nótaveis/Ascendência em destaque:** Pure Energy, Critical Overload, Life [Infernalist], Empowering Remains, Life [Infernalist], Dampening Shield.

### Ablação Causal de Suportes (PoB2 real)

| Suporte | Ativo no PoB2? | DPS sem ele | Ganho causal (%) | Papel |
| :--- | :---: | ---: | ---: | :--- |
| Crazed Minions | Sim | 1239 | +0.00% | `utility_or_no_sheet_delta` |
| Hulking Minions | Sim | 999 | +19.41% | `core_multiplier` |
| Minion Instability | Sim | 1239 | +0.00% | `utility_or_no_sheet_delta` |
| Feeding Frenzy II | Sim | 869 | +29.85% | `core_multiplier` |
| Minion Mastery | Sim | 1091 | +11.95% | `measured_dps_gain` |

### Ablação Causal de Itens (PoB2 real)

| Slot | Item | Perda DPS | Perda EHP | Perda MaxHit Fís | Perda Spirit | Menor Res Elem após |
| :--- | :--- | ---: | ---: | ---: | ---: | ---: |
| Weapon 1 | Ref Sceptre | 57.5% | 0.0% | 0.0% | 158. | 75% |
| Weapon 2 | Ref Focus | 0.0% | 26.9% | 28.3% | 58. | 75% |
| Body Armour | Ref Plate | 0.0% | 23.6% | 25.1% | 64. | 75% |
| Amulet | Ref Talisman | 32.0% | 2.2% | 2.0% | 66. | 75% |

---

## Huntress / Spirit Walker — `Skeletal Frost Mage` (`02_minion_spiritwalker_frostmage.xml`)

- **Por que funciona:** Build **Huntress / Spirit Walker** (`Skeletal Frost Mage`, tipo `minion`) atinge **900. DPS** (`minion`), **7249. EHP** e Max Hit Fís/Elem/Caos `3309/11818/11276` por **`466.4 Ex`**. O principal multiplicador causal medido é **Feeding Frenzy II** (`+25.8% DPS`). Remover **Weapon 1** reduz `62.1%` do DPS; remover **Body Armour** reduz `15.5%` do EHP. Árvore com `103` nós (`19.%` dano / `41.%` defesa / `41.%` utilidade).
- **Diagnóstico:** Gargalos detectados: dps_baixo(900), custo_alto(466.4Ex), sem_mitigacao_fisica_armour_ou_block.
- **Nótaveis/Ascendência em destaque:** Storm Swell, Bond of the Cat, The Noble Wolf, Spirit [Spirit Walker], Embrace the Night, Escape Velocity.

### Ablação Causal de Suportes (PoB2 real)

| Suporte | Ativo no PoB2? | DPS sem ele | Ganho causal (%) | Papel |
| :--- | :---: | ---: | ---: | :--- |
| Crazed Minions | Sim | 900 | +0.00% | `utility_or_no_sheet_delta` |
| Hulking Minions | Sim | 752 | +16.50% | `core_multiplier` |
| Feeding Frenzy II | Sim | 668 | +25.75% | `core_multiplier` |
| Minion Instability | Sim | 900 | +0.00% | `utility_or_no_sheet_delta` |
| Minion Mastery | Sim | 815 | +9.44% | `measured_dps_gain` |

### Ablação Causal de Itens (PoB2 real)

| Slot | Item | Perda DPS | Perda EHP | Perda MaxHit Fís | Perda Spirit | Menor Res Elem após |
| :--- | :--- | ---: | ---: | ---: | ---: | ---: |
| Weapon 1 | Ref Sceptre | 62.1% | 0.0% | 0.0% | 0. | 75% |
| Weapon 2 | Ref Focus | 0.0% | 8.4% | 8.2% | 0. | 75% |
| Body Armour | Ref Plate | 0.0% | 15.5% | 15.1% | 0. | 75% |
| Amulet | Ref Talisman | 26.1% | 5.8% | 5.6% | 0. | 75% |

---

## Sorceress / Stormweaver — `Spark` (`03_spell_stormweaver_spark.xml`)

- **Por que funciona:** Build **Sorceress / Stormweaver** (`Spark`, tipo `spell`) atinge **2618. DPS** (`player`), **9545. EHP** e Max Hit Fís/Elem/Caos `4445/15875/13482` por **`353.4 Ex`**. O principal multiplicador causal medido é **Living Lightning II** (`+0.0% DPS`). Remover **Weapon 1** reduz `57.4%` do DPS; remover **Body Armour** reduz `18.6%` do EHP. Árvore com `103` nós (`51.%` dano / `33.%` defesa / `16.%` utilidade).
- **Diagnóstico:** Gargalos detectados: dps_baixo(2618), custo_alto(353.4Ex), sem_mitigacao_fisica_armour_ou_block.
- **Nótaveis/Ascendência em destaque:** Pure Energy, Void, Elemental Force, Eldritch Will, Critical Overload, Dampening Shield.

### Ablação Causal de Suportes (PoB2 real)

| Suporte | Ativo no PoB2? | DPS sem ele | Ganho causal (%) | Papel |
| :--- | :---: | ---: | ---: | :--- |
| Living Lightning II | Sim | 2618 | +0.00% | `utility_or_no_sheet_delta` |
| Elemental Discharge | Sim | 2618 | +0.00% | `utility_or_no_sheet_delta` |
| Static Shocks | Sim | 2618 | +0.00% | `utility_or_no_sheet_delta` |
| Swift Affliction II | Sim | 2618 | +0.00% | `utility_or_no_sheet_delta` |
| Coursing Current | Sim | 2618 | +0.00% | `utility_or_no_sheet_delta` |

### Ablação Causal de Itens (PoB2 real)

| Slot | Item | Perda DPS | Perda EHP | Perda MaxHit Fís | Perda Spirit | Menor Res Elem após |
| :--- | :--- | ---: | ---: | ---: | ---: | ---: |
| Weapon 1 | Ref Wand | 57.4% | 0.0% | 0.0% | 0. | 75% |
| Weapon 2 | Ref Focus | 19.5% | 10.6% | 11.9% | 0. | 75% |
| Body Armour | Ref Plate | 0.0% | 18.6% | 19.6% | 58. | 75% |
| Amulet | Ref Talisman | 28.0% | 4.4% | 4.5% | 58. | 75% |

---

## Witch / Lich — `Essence Drain` (`04_chaos_lich_essencedrain.xml`)

- **Por que funciona:** Build **Witch / Lich** (`Essence Drain`, tipo `spell`) atinge **6842. DPS** (`player`), **13223. EHP** e Max Hit Fís/Elem/Caos `6113/21834/17075` por **`353.4 Ex`**. O principal multiplicador causal medido é **Controlled Destruction** (`+13.7% DPS`). Remover **Weapon 1** reduz `60.6%` do DPS; remover **Body Armour** reduz `23.3%` do EHP. Árvore com `103` nós (`45.%` dano / `40.%` defesa / `15.%` utilidade).
- **Diagnóstico:** Gargalos detectados: custo_alto(353.4Ex), sem_mitigacao_fisica_armour_ou_block.
- **Nótaveis/Ascendência em destaque:** Illuminated Crown, Pure Energy, Price of Power [Lich], Energy Shield if Consumed Power Charge [Lich], Void, Elemental Force.

### Ablação Causal de Suportes (PoB2 real)

| Suporte | Ativo no PoB2? | DPS sem ele | Ganho causal (%) | Papel |
| :--- | :---: | ---: | ---: | :--- |
| Living Lightning II | Sim | 6842 | +0.00% | `utility_or_no_sheet_delta` |
| Swift Affliction II | Sim | 6842 | +0.00% | `utility_or_no_sheet_delta` |
| Considered Casting | Sim | 5961 | +12.88% | `measured_dps_gain` |
| Controlled Destruction | Sim | 5909 | +13.65% | `measured_dps_gain` |
| Elemental Focus | Sim | 6842 | +0.00% | `utility_or_no_sheet_delta` |

### Ablação Causal de Itens (PoB2 real)

| Slot | Item | Perda DPS | Perda EHP | Perda MaxHit Fís | Perda Spirit | Menor Res Elem após |
| :--- | :--- | ---: | ---: | ---: | ---: | ---: |
| Weapon 1 | Ref Wand | 60.6% | 0.0% | 0.0% | 0. | 75% |
| Weapon 2 | Ref Focus | 22.5% | 14.8% | 14.3% | 0. | 75% |
| Body Armour | Ref Plate | 0.0% | 23.3% | 22.5% | 58. | 75% |
| Amulet | Ref Talisman | 31.8% | 3.8% | 3.6% | 58. | 75% |

---

## Ranger / Deadeye — `Lightning Arrow` (`05_bow_deadeye_lightningarrow.xml`)

- **Por que funciona:** Build **Ranger / Deadeye** (`Lightning Arrow`, tipo `bow`) atinge **7295. DPS** (`player`), **10153. EHP** e Max Hit Fís/Elem/Caos `2538/8739/9788` por **`329.0 Ex`**. O principal multiplicador causal medido é **Dismember II** (`+0.0% DPS`). Remover **Weapon 1** reduz `100.0%` do DPS; remover **Body Armour** reduz `29.3%` do EHP. Árvore com `103` nós (`46.%` dano / `28.%` defesa / `26.%` utilidade).
- **Diagnóstico:** Gargalos detectados: max_hit_fisico_baixo(2538), custo_alto(329.0Ex), sem_mitigacao_fisica_armour_ou_block.
- **Nótaveis/Ascendência em destaque:** Gathering Winds [Deadeye], Storm Swell, Bond of the Cat, Skill Speed [Deadeye], Stand and Deliver, Mirage Deadeye [Deadeye].

### Ablação Causal de Suportes (PoB2 real)

| Suporte | Ativo no PoB2? | DPS sem ele | Ganho causal (%) | Papel |
| :--- | :---: | ---: | ---: | :--- |
| Dismember II | Sim | 7295 | +0.00% | `utility_or_no_sheet_delta` |
| Fork | Sim | 7295 | +0.00% | `utility_or_no_sheet_delta` |
| Coursing Current | Sim | 7295 | +0.00% | `utility_or_no_sheet_delta` |
| Living Lightning II | Sim | 7295 | +0.00% | `utility_or_no_sheet_delta` |
| Concentrated Area | Sim | 7295 | +0.00% | `utility_or_no_sheet_delta` |

### Ablação Causal de Itens (PoB2 real)

| Slot | Item | Perda DPS | Perda EHP | Perda MaxHit Fís | Perda Spirit | Menor Res Elem após |
| :--- | :--- | ---: | ---: | ---: | ---: | ---: |
| Weapon 1 | Ref Bow | 100.0% | 4.8% | 4.8% | 0. | 75% |
| Weapon 2 | Ref Quiver | 9.8% | 4.8% | 4.8% | 0. | 75% |
| Body Armour | Ref Plate | 0.0% | 29.3% | 4.8% | 58. | 75% |
| Amulet | Ref Talisman | 0.0% | 7.6% | 7.5% | 58. | 75% |

---

## Mercenary / Witchhunter — `Explosive Grenade` (`06_xbow_witchhunter_grenade.xml`)

- **Por que funciona:** Build **Mercenary / Witchhunter** (`Explosive Grenade`, tipo `crossbow`) atinge **14190. DPS** (`player`), **16628. EHP** e Max Hit Fís/Elem/Caos `4164/14855/16637` por **`328.4 Ex`**. O principal multiplicador causal medido é **Concentrated Area** (`+23.8% DPS`). Remover **Weapon 1** reduz `100.0%` do DPS; remover **Body Armour** reduz `45.3%` do EHP. Árvore com `103` nós (`40.%` dano / `44.%` defesa / `15.%` utilidade).
- **Diagnóstico:** Gargalos detectados: custo_alto(328.4Ex), sem_mitigacao_fisica_armour_ou_block.
- **Nótaveis/Ascendência em destaque:** Sundering, Tolerant Equipment, Witchbane [Witchhunter], Afterimage, Ceremonial Ablution [Witchhunter], Brinerot Ferocity.

### Ablação Causal de Suportes (PoB2 real)

| Suporte | Ativo no PoB2? | DPS sem ele | Ganho causal (%) | Papel |
| :--- | :---: | ---: | ---: | :--- |
| Fork | Sim | 14190 | +0.00% | `utility_or_no_sheet_delta` |
| Dismember II | Sim | 14190 | +0.00% | `utility_or_no_sheet_delta` |
| Armour Explosion | Sim | 14190 | +0.00% | `utility_or_no_sheet_delta` |
| Gouge | Sim | 14190 | +0.00% | `utility_or_no_sheet_delta` |
| Concentrated Area | Sim | 10809 | +23.82% | `core_multiplier` |

### Ablação Causal de Itens (PoB2 real)

| Slot | Item | Perda DPS | Perda EHP | Perda MaxHit Fís | Perda Spirit | Menor Res Elem após |
| :--- | :--- | ---: | ---: | ---: | ---: | ---: |
| Weapon 1 | Ref Crossbow | 100.0% | 8.5% | 4.6% | 0. | 75% |
| Body Armour | Ref Plate | 0.0% | 45.3% | 26.8% | 58. | 75% |
| Amulet | Ref Talisman | 5.5% | 4.4% | 4.4% | 58. | 75% |

---

## Warrior / Titan — `Sunder` (`07_slam_titan_sunder.xml`)

- **Por que funciona:** Build **Warrior / Titan** (`Sunder`, tipo `melee`) atinge **13631. DPS** (`player`), **11982. EHP** e Max Hit Fís/Elem/Caos `3877/10301/11338` por **`306.5 Ex`**. O principal multiplicador causal medido é **Concussive Runes** (`+0.0% DPS`). Remover **Weapon 1** reduz `100.0%` do DPS; remover **Body Armour** reduz `35.9%` do EHP. Árvore com `103` nós (`40.%` dano / `45.%` defesa / `14.%` utilidade).
- **Diagnóstico:** Gargalos detectados: custo_alto(306.5Ex).
- **Nótaveis/Ascendência em destaque:** Sundering, Tolerant Equipment, Brutal, Relentless, Brinerot Ferocity, Insulated Treads.

### Ablação Causal de Suportes (PoB2 real)

| Suporte | Ativo no PoB2? | DPS sem ele | Ganho causal (%) | Papel |
| :--- | :---: | ---: | ---: | :--- |
| Concussive Runes | Sim | 13631 | +0.00% | `utility_or_no_sheet_delta` |
| Dismember II | Sim | 13631 | +0.00% | `utility_or_no_sheet_delta` |
| Brambleslam | Sim | 13631 | +0.00% | `utility_or_no_sheet_delta` |
| Fist Of Kalguur | Sim | 13631 | +0.00% | `utility_or_no_sheet_delta` |
| Rage III | Sim | 13631 | +0.00% | `utility_or_no_sheet_delta` |

### Ablação Causal de Itens (PoB2 real)

| Slot | Item | Perda DPS | Perda EHP | Perda MaxHit Fís | Perda Spirit | Menor Res Elem após |
| :--- | :--- | ---: | ---: | ---: | ---: | ---: |
| Weapon 1 | Ref Two Hand Mace | 100.0% | 0.0% | 0.0% | 0. | 75% |
| Body Armour | Ref Plate | 0.0% | 35.9% | 21.4% | 58. | 75% |
| Amulet | Ref Talisman | 6.8% | 7.8% | 6.1% | 58. | 75% |

---

## Warrior / Smith of Kitava — `Rolling Slam` (`08_tank_smith_shield_slam.xml`)

- **Por que funciona:** Build **Warrior / Smith of Kitava** (`Rolling Slam`, tipo `melee_shield`) atinge **1102. DPS** (`player`), **14943. EHP** e Max Hit Fís/Elem/Caos `3529/8946/10300` por **`326.4 Ex`**. O principal multiplicador causal medido é **Fist Of Kalguur** (`+0.0% DPS`). Remover **Weapon 1** reduz `100.0%` do DPS; remover **Weapon 2** reduz `45.7%` do EHP. Árvore com `103` nós (`39.%` dano / `47.%` defesa / `14.%` utilidade).
- **Diagnóstico:** Gargalos detectados: dps_baixo(1102), custo_alto(326.4Ex).
- **Nótaveis/Ascendência em destaque:** Internal Layer [Smith of Kitava], Sundering, Tolerant Equipment, Brutal, Relentless, Leather Bindings [Smith of Kitava].

### Ablação Causal de Suportes (PoB2 real)

| Suporte | Ativo no PoB2? | DPS sem ele | Ganho causal (%) | Papel |
| :--- | :---: | ---: | ---: | :--- |
| Fist Of Kalguur | Sim | 1102 | +0.00% | `utility_or_no_sheet_delta` |
| Dismember II | Sim | 1102 | +0.00% | `utility_or_no_sheet_delta` |
| Rage III | Sim | 1102 | +0.00% | `utility_or_no_sheet_delta` |
| Brambleslam | Sim | 1102 | +0.00% | `utility_or_no_sheet_delta` |
| Concussive Runes | Sim | 1102 | +0.00% | `utility_or_no_sheet_delta` |

### Ablação Causal de Itens (PoB2 real)

| Slot | Item | Perda DPS | Perda EHP | Perda MaxHit Fís | Perda Spirit | Menor Res Elem após |
| :--- | :--- | ---: | ---: | ---: | ---: | ---: |
| Weapon 1 | Ref One Hand Mace | 100.0% | 0.0% | 0.0% | 0. | 75% |
| Weapon 2 | Ref Shield | 0.0% | 45.7% | 7.5% | 0. | 75% |
| Body Armour | Ref Plate | 0.0% | 19.4% | 15.8% | 58. | 75% |
| Amulet | Ref Talisman | 6.9% | 7.3% | 5.7% | 58. | 75% |

---

## Warrior / Warbringer — `Shockwave Totem` (`09_totem_warbringer_shockwave.xml`)

- **Por que funciona:** Build **Warrior / Warbringer** (`Shockwave Totem`, tipo `totem`) atinge **0. DPS** (`player`), **9200. EHP** e Max Hit Fís/Elem/Caos `3252/8868/9781` por **`306.5 Ex`**. O principal multiplicador causal medido é **Reprieve** (`+0.0% DPS`). remover **Body Armour** reduz `27.8%` do EHP. Árvore com `103` nós (`40.%` dano / `46.%` defesa / `14.%` utilidade).
- **Diagnóstico:** Gargalos detectados: suportes_inativos(2/5), dps_baixo(0), custo_alto(306.5Ex) | Suportes mortos/inativos: Brambleslam, Fist Of Kalguur, Ancestral Call II.
- **Nótaveis/Ascendência em destaque:** Sundering, Tolerant Equipment, Brutal, Jade Heritage [Warbringer], Relentless, Brinerot Ferocity.

### Ablação Causal de Suportes (PoB2 real)

| Suporte | Ativo no PoB2? | DPS sem ele | Ganho causal (%) | Papel |
| :--- | :---: | ---: | ---: | :--- |
| Reprieve | Sim | 0 | +0.00% | `utility_or_no_sheet_delta` |
| Brambleslam | Não | 0 | +0.00% | `inactive_in_pob` |
| Fist Of Kalguur | Não | 0 | +0.00% | `inactive_in_pob` |
| Rage III | Sim | 0 | +0.00% | `utility_or_no_sheet_delta` |
| Ancestral Call II | Não | 0 | +0.00% | `inactive_in_pob` |

### Ablação Causal de Itens (PoB2 real)

| Slot | Item | Perda DPS | Perda EHP | Perda MaxHit Fís | Perda Spirit | Menor Res Elem após |
| :--- | :--- | ---: | ---: | ---: | ---: | ---: |
| Weapon 1 | Ref Two Hand Mace | 0.0% | 0.0% | 0.0% | 0. | 75% |
| Body Armour | Ref Plate | 0.0% | 27.8% | 17.8% | 58. | 75% |
| Amulet | Ref Talisman | 0.0% | 7.8% | 6.2% | 58. | 75% |

---

## Monk / Invoker — `Ice Strike` (`10_monk_invoker_icestrike.xml`)

- **Por que funciona:** Build **Monk / Invoker** (`Ice Strike`, tipo `monk`) atinge **4848. DPS** (`player`), **10508. EHP** e Max Hit Fís/Elem/Caos `2641/7761/8634` por **`147.0 Ex`**. O principal multiplicador causal medido é **Close Combat II** (`+15.4% DPS`). Remover **Body Armour** reduz `11.8%` do DPS; remover **Body Armour** reduz `34.1%` do EHP. Árvore com `103` nós (`32.%` dano / `52.%` defesa / `16.%` utilidade).
- **Diagnóstico:** Gargalos detectados: max_hit_fisico_baixo(2641), dps_baixo(4848), sem_mitigacao_fisica_armour_ou_block.
- **Nótaveis/Ascendência em destaque:** Storm Swell, Dizzying Sweep, Martial Artistry, Life from Death, Lead me through Grace... [Invoker], Faith is a Choice [Invoker].

### Ablação Causal de Suportes (PoB2 real)

| Suporte | Ativo no PoB2? | DPS sem ele | Ganho causal (%) | Papel |
| :--- | :---: | ---: | ---: | :--- |
| Volcanic Eruption | Sim | 4848 | +0.00% | `utility_or_no_sheet_delta` |
| Dismember II | Sim | 4848 | +0.00% | `utility_or_no_sheet_delta` |
| Rage III | Sim | 4494 | +7.30% | `measured_dps_gain` |
| Impaling Blade III | Sim | 4848 | +0.00% | `utility_or_no_sheet_delta` |
| Close Combat II | Sim | 4103 | +15.38% | `core_multiplier` |

### Ablação Causal de Itens (PoB2 real)

| Slot | Item | Perda DPS | Perda EHP | Perda MaxHit Fís | Perda Spirit | Menor Res Elem após |
| :--- | :--- | ---: | ---: | ---: | ---: | ---: |
| Weapon 1 | Ref Quarterstaff | 0.0% | 0.0% | 0.0% | 0. | 75% |
| Body Armour | Ref Plate | 11.8% | 34.1% | 12.5% | 55. | 75% |
| Amulet | Ref Talisman | 3.4% | 7.0% | 5.9% | 0. | 75% |

---

## Huntress / Amazon — `Lightning Spear` (`11_spear_amazon_lightningspear.xml`)

- **Por que funciona:** Build **Huntress / Amazon** (`Lightning Spear`, tipo `spear`) atinge **4124. DPS** (`player`), **8469. EHP** e Max Hit Fís/Elem/Caos `2225/7657/8576` por **`156.0 Ex`**. O principal multiplicador causal medido é **Dismember II** (`+0.0% DPS`). Remover **Weapon 1** reduz `100.0%` do DPS; remover **Body Armour** reduz `14.1%` do EHP. Árvore com `103` nós (`48.%` dano / `29.%` defesa / `23.%` utilidade).
- **Diagnóstico:** Gargalos detectados: max_hit_fisico_baixo(2225), dps_baixo(4124), sem_mitigacao_fisica_armour_ou_block.
- **Nótaveis/Ascendência em destaque:** Storm Swell, Bond of the Cat, Life Leech [Amazon], Mystic Harvest [Amazon], Stand and Deliver, Evasion [Amazon].

### Ablação Causal de Suportes (PoB2 real)

| Suporte | Ativo no PoB2? | DPS sem ele | Ganho causal (%) | Papel |
| :--- | :---: | ---: | ---: | :--- |
| Dismember II | Sim | 4124 | +0.00% | `utility_or_no_sheet_delta` |
| Caltrops | Sim | 4124 | +0.00% | `utility_or_no_sheet_delta` |
| Coursing Current | Sim | 4124 | +0.00% | `utility_or_no_sheet_delta` |
| Concentrated Area | Sim | 4124 | +0.00% | `utility_or_no_sheet_delta` |
| Fork | Sim | 4124 | +0.00% | `utility_or_no_sheet_delta` |

### Ablação Causal de Itens (PoB2 real)

| Slot | Item | Perda DPS | Perda EHP | Perda MaxHit Fís | Perda Spirit | Menor Res Elem após |
| :--- | :--- | ---: | ---: | ---: | ---: | ---: |
| Weapon 1 | Ref Spear | 100.0% | 0.0% | 0.0% | 0. | 75% |
| Weapon 2 | Ref Buckler | 0.0% | 0.0% | 0.0% | 0. | 75% |
| Body Armour | Ref Plate | 0.0% | 14.1% | 4.5% | 48. | 75% |
| Amulet | Ref Talisman | 4.5% | 7.0% | 7.2% | 48. | 75% |

---

## Priors Destilados para Treino da NNUE e Recriação das Builds

- **Suportes mortos/inativos a evitar:** Brambleslam (`totem`), Fist Of Kalguur (`totem`), Ancestral Call II (`totem`).
- **Referências vencedoras do corpus:** Dano → `Explosive Grenade` · Defesa (MaxHit Fís) → `Essence Drain` · Facilidade → `Skeletal Arsonist`.
