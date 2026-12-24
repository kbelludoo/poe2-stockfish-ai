# Explicação Técnica das 6 Builds Campeãs — PoE 2 (`1_0`)

Gerado automaticamente pelo **Stockfish PoE 2 v8.0 (Nim puro + PoB2 v0.27.0 headless)** lendo o catálogo completo do jogo (`5443` nós, `587` skills, `657` suportes, `1609` bases, `519` uniques incl. `16` jewels e `19` flasks/charms, cobertura `poe.ninja` `507/507` + `12` PoB-only, `10906` mods em 12 categorias, `1909` anoints e `304` runas/soul cores).

### Melhor Base de Dano — Warrior / Smith of Kitava (`Hammer of the Gods`)

- **Por que venceu:** Venceu em **Base de Dano** por atingir o maior DPS real validado no PoB2 (298003 DPS) mantendo piso de sobrevivência e resistências elementais travadas em 75%.
- **Motor de Dano (PoB2 `1.0`):** Hit médio `298003` · Velocidade `0.80/s` · Crítico `9.0%` (`269%` multi) · **DPS efetivo `298002.5`** (fonte: `player`).
- **Suportes ativos (5/5 validados pelo PoB2 e taticamente coerentes):** Close Combat II, Cold Attunement, Elemental Armament II, Concentrated Area, Embitter.
- **Principais Nótaveis/Ascendência na árvore (`121` pts conectados):** Last Stand (25% increased Attack Damage if you have been Heavy Stunned Recently); Smash (20% increased Melee Damage); Molten Symbol [Smith of Kitava] (Body Armour grants 25% of Physical Damage from Hits taken as Fire Damage); Greatsword (+30% to Critical Damage Bonus with Two Handed Melee Weapons); Brutal (10% increased Stun Buildup); Guided Hand (The next Attack you use within 4 seconds after Heavy Stunning a Rare or Unique Enemy is Ancestrally Boosted).
- **Arquitetura Defensiva:** Vida `1733` · ES `93` · Armour `2759` (DR Fís. `28%`) · Evasion `203` (`2%` evade) · Block `50%` · Regen `0/s` · Res `75/79/79/75` · Max Hit P/F/C/L/Ch: `2563/6656/7743/7743/7383`.
- **Anoint recomendado no Amuleto:** **Heavy Weaponry** (Paranoia Líquida + Desgosto Líquido + Inveja Líquida).
- **Runas / Soul Cores sugeridos:** Body Rune, Desert Rune, Glacial Rune.
- **Como jogar & Custo:** híbrido ágil de médio/curto alcance. Custo estimado: **`3093.3 Ex`**.
- **Descoberta do Grafo de Sinergias (`imm_smith_maxres_hammer`):** Smith's Masterwork (Normal Body Armour) + Internal Layer (Crit Immune) + Heatproofing (Ailment Immune) + Molten Symbol (25% Phys->Fire) + Forged in Flame (Max Fire->All) + Dedication to Kitava/Flowing Metal + Giant's Blood/The Vertex + Chernobog + Hammer of the Gods.
- **Configs condicionais merecidas (PoB2):** `conditionSprinting=true` (sem configs: `289306` DPS / `11035` EHP · delta `+3.0%` DPS / `+10.2%` EHP).
- **Loadout completo no XML (v4):** `2` skills auxiliares (Elemental Weakness, Infernal Cry) · `2` jewels encaixadas · `5` flasks/charms · `4` `{rune}` aplicados · Anoint aplicado/recomendado: **Heavy Weaponry (43.27 Ex, poe.ninja)** · Weapon Set 2: `16/16` pts de troca (`1` armas swap) · `valid=true` `treeConnected=true`.

---

### Melhor Defesa — Sorceress / Disciple of Varashta (`Spark`)

- **Por que venceu:** Venceu em **Defesa (Anti-One-Shot)** por maximizar o **Max Hit Físico (12780)** e elemental (43036) com EHP (56407) e resistências fechadas (diferente de `best_overall`, que equilibra DPS + Block/EHP).
- **Motor de Dano (PoB2 `1.0`):** Hit médio `1686` · Velocidade `1.74/s` · Crítico `0.0%` (`0%` multi) · **DPS efetivo `2946.0`** (fonte: `player`).
- **Suportes ativos (5/5 validados pelo PoB2 e taticamente coerentes):** Considered Casting, Controlled Destruction, Living Lightning II, Swift Affliction II, Coursing Current.
- **Principais Nótaveis/Ascendência na árvore (`119` pts conectados):** The Fourth Teaching [Disciple of Varashta] (40% more Energy Shield Recharge Rate while on Low Energy Shield); Rapid Recharge (12% increased Energy Shield Recharge Rate); Convalescence (10% reduced Energy Shield Recharge Rate); Shimmering (10% faster start of Energy Shield Recharge); Dampening Shield (28% increased maximum Energy Shield); Immaterial (50% increased Evasion Rating if Energy Shield Recharge has started in the past 2 seconds).
- **Arquitetura Defensiva:** Vida `1` · ES `12049` · Armour `518` (DR Fís. `44%`) · Evasion `604` (`6%` evade) · Block `29%` · Regen `0/s` · Res `75/75/75/100` · Max Hit P/F/C/L/Ch: `12780/43036/43036/43036/0`.
- **Anoint recomendado no Amuleto:** **Enhanced Barrier** (Isolamento Líquido Concentrado + Paranoia Líquida + Isolamento Líquido Concentrado).
- **Runas / Soul Cores sugeridos:** Body Rune, Desert Rune, Glacial Rune.
- **Como jogar & Custo:** caster à distância: foque em posicionamento e área de efeito. Custo estimado: **`8039.8 Ex`**.
- **Antes vs Depois (vs corpus estudado):** DPS `3261. → 2946.` · EHP `9545. → 56407.` · MaxHit Fís `4445. → 12780.` · Suportes `5 → 5` · Custo `200.6 → 8039.8 Ex`.
- **Descoberta do Grafo de Sinergias (`imm_varashta_ci_spark`):** Chaos Inoculation (Life=1, imune a Chaos e Bleed) + Sacred Rituals (60% do ES vira Armour!) + The Fourth Teaching + Pure ES + Spark.
- **Loadout completo no XML (v4):** `4` skills auxiliares (Elemental Weakness, Frost Bomb, Grim Feast, Overwhelming Presence) · `1` jewels encaixadas · `5` flasks/charms · `4` `{rune}` aplicados · Anoint aplicado/recomendado: **Enhanced Barrier (4955.06 Ex, poe.ninja)** · Weapon Set 2: `16/16` pts de troca (`2` armas swap) · `valid=true` `treeConnected=true`.

---

### Mais Facil de Jogar — Witch / Infernalist (`Skeletal Arsonist`)

- **Por que venceu:** Venceu em **Facilidade de Jogo** (Ease 100.0/100) combinando gameplay à distância/limpa, mobilidade, folga de mana/spirit e sobrevivência consistente.
- **Motor de Dano (PoB2 `1.0`):** Hit médio `0` · Velocidade `0.00/s` · Crítico `0.0%` (`200%` multi) · **DPS efetivo `2961.6`** (fonte: `minion`).
- **Suportes ativos (5/5 validados pelo PoB2 e taticamente coerentes):** Feeding Frenzy II, Hulking Minions, Minion Mastery, Crazed Minions, Minion Instability.
- **Principais Nótaveis/Ascendência na árvore (`119` pts conectados):** Vile Mending (Minions have 20% increased maximum Life); Beidat's Will [Infernalist] (Reserves 33% of Life); Eldritch Will (Add 15% of maximum Energy Shield to your Stun Threshold); Relentless Fallen (3% increased Movement Speed); Enhanced Barrier (25% increased maximum Energy Shield); Entropic Incarnation (Minions have +13% to Chaos Resistance).
- **Arquitetura Defensiva:** Vida `2007` · ES `3300` · Armour `0` (DR Fís. `0%`) · Evasion `252` (`3%` evade) · Block `0%` · Regen `0/s` · Res `75/75/75/75` · Max Hit P/F/C/L/Ch: `5205/16586/16587/16587/11976`.
- **Anoint recomendado no Amuleto:** **Immaterial** (Ira Líquida Diluída + Desgosto Líquido + Inveja Líquida).
- **Runas / Soul Cores sugeridos:** Body Rune, Desert Rune, Glacial Rune.
- **Como jogar & Custo:** estilo invocador: deixe os lacaios atacarem enquanto posiciona e desvia. Custo estimado: **`212.7 Ex`**.
- **Antes vs Depois (vs corpus estudado):** DPS `1239. → 2962.` · EHP `7440. → 10880.` · MaxHit Fís `3744. → 5205.` · Suportes `5 → 5` · Custo `226.5 → 212.7 Ex`.
- **Configs condicionais merecidas (PoB2):** `conditionSprinting=true` (sem configs: `2962` DPS / `10767` EHP · delta `+0.0%` DPS / `+1.1%` EHP).
- **Loadout completo no XML (v4):** `4` skills auxiliares (Pain Offering, Elemental Weakness, Grim Feast, Overwhelming Presence) · `2` jewels encaixadas · `5` flasks/charms · `2` `{rune}` aplicados · Anoint aplicado/recomendado: **Immaterial (34.91 Ex, poe.ninja)** · Weapon Set 2: `16/16` pts de troca (`2` armas swap) · `valid=true` `treeConnected=true`.

---

### Melhor Preco (Custo-Beneficio) — Monk / Invoker (`Ice Strike`)

- **Por que venceu:** Venceu em **Melhor Preço** entregando 11075 DPS e 8233 EHP por **40.6 Ex** (dentro do teto configurado).
- **Motor de Dano (PoB2 `1.0`):** Hit médio `2740` · Velocidade `4.04/s` · Crítico `4.7%` (`220%` multi) · **DPS efetivo `11075.4`** (fonte: `player`).
- **Suportes ativos (5/5 validados pelo PoB2 e taticamente coerentes):** Concentrated Area, Rage III, Close Combat II, Dismember II, Impaling Blade III.
- **Principais Nótaveis/Ascendência na árvore (`119` pts conectados):** Storm Swell (Damage Penetrates 15% Cold Resistance); Storm Surge (Damage Penetrates 8% Cold Resistance); First Teachings of the Keeper (+5% to Fire Resistance); Lead me through Grace... [Invoker] (+1 to Spirit for every 8 Item Energy Shield on Equipped Body Armour); First Principle of the Hollow (20% increased Evasion Rating); Immaterial (50% increased Evasion Rating if Energy Shield Recharge has started in the past 2 seconds).
- **Arquitetura Defensiva:** Vida `1839` · ES `29` · Armour `0` (DR Fís. `35%`) · Evasion `5156` (`36%` evade) · Block `0%` · Regen `0/s` · Res `75/75/76/57` · Max Hit P/F/C/L/Ch: `2288/6671/6671/6919/4310`.
- **Anoint recomendado no Amuleto:** **Insulated Treads** (Ira Líquida Diluída + Ira Líquida Diluída + Ira Líquida Diluída).
- **Runas / Soul Cores sugeridos:** Soul Core of Tacati, Greater Iron Rune, Desert Rune.
- **Como jogar & Custo:** híbrido ágil de médio/curto alcance. Custo estimado: **`40.6 Ex`**.
- **Antes vs Depois (vs corpus estudado):** DPS `4848. → 11075.` · EHP `10508. → 8233.` · MaxHit Fís `2641. → 2288.` · Suportes `5 → 5` · Custo `111.6 → 40.6 Ex`.
- **Configs condicionais merecidas (PoB2):** `multiplierRage=25` (sem configs: `8795` DPS / `8233` EHP · delta `+25.9%` DPS / `+0.0%` EHP).
- **Loadout completo no XML (v4):** `3` skills auxiliares (Elemental Weakness, Freezing Mark, Herald of Ice) · `0` jewels encaixadas · `4` flasks/charms · `4` `{rune}` aplicados · Anoint aplicado/recomendado: **Insulated Treads (1.59 Ex, poe.ninja)** · Weapon Set 2: `16/16` pts de troca (`1` armas swap) · `valid=true` `treeConnected=true`.

---

### Melhor Geral — Warrior / Titan (`Sunder`)

- **Por que venceu:** Venceu em **Melhor Geral** pelo melhor equilíbrio normalizado entre DPS (43953), EHP (28445), facilidade (57.1) e eficiência por Exalted.
- **Motor de Dano (PoB2 `1.0`):** Hit médio `43953` · Velocidade `0.79/s` · Crítico `8.3%` (`256%` multi) · **DPS efetivo `43952.7`** (fonte: `player`).
- **Suportes ativos (5/5 validados pelo PoB2 e taticamente coerentes):** Concentrated Area, Close Combat II, Brambleslam, Embitter, Dismember II.
- **Principais Nótaveis/Ascendência na árvore (`119` pts conectados):** Tawhoa's Cultivation (Regenerate 1% of maximum Life per second while you have a Totem); Colossal Shield (3% reduced Movement Speed); Vigilance (12% increased Block chance); The Molten One's Gift (+10% to Fire Resistance); Relentless (15% increased Armour); Unnatural Resilience (+3% to all Elemental Resistances).
- **Arquitetura Defensiva:** Vida `2398` · ES `68` · Armour `15214` (DR Fís. `61%`) · Evasion `203` (`2%` evade) · Block `52%` · Regen `69/s` · Res `75/75/75/75` · Max Hit P/F/C/L/Ch: `3531/10257/10257/10257/9728`.
- **Anoint recomendado no Amuleto:** **Spiked Shield** (Medo Líquido Concentrado + Sofrimento Líquido Concentrado + Medo Líquido Concentrado).
- **Runas / Soul Cores sugeridos:** Body Rune, Desert Rune, Glacial Rune.
- **Como jogar & Custo:** híbrido ágil de médio/curto alcance. Custo estimado: **`4325.4 Ex`**.
- **Antes vs Depois (vs corpus estudado):** DPS `13631. → 43953.` · EHP `11982. → 28445.` · MaxHit Fís `3877. → 3531.` · Suportes `5 → 5` · Custo `217.3 → 4325.4 Ex`.
- **Descoberta do Grafo de Sinergias (`syn_giantsblood_block_slam`):** Combo Giant's Blood + The Vertex, Tribal Mask permite empunhar Two Hand Mace com Chernobog's Pillar, Blacksteel Tower Shield e converter Block em dano (Lay Siege + Block Shield).
- **Loadout completo no XML (v4):** `5` skills auxiliares (Elemental Weakness, Infernal Cry, Herald of Ice, Herald of Ash, Scavenged Plating) · `2` jewels encaixadas · `5` flasks/charms · `4` `{rune}` aplicados · Anoint aplicado/recomendado: **Spiked Shield (1254.06 Ex, poe.ninja)** · Weapon Set 2: `16/16` pts de troca (`1` armas swap) · `valid=true` `treeConnected=true`.

---

### Invulneravel + Dano Maximo — Warrior / Warbringer (`Sunder`)

- **Por que venceu:** Venceu em **Invulnerável + Dano Máximo** combinando imunidades/mitigação extrema (Block `75%` · ES `93` · EHP `25524` · Res `77/75/75/75`) com o maior DPS possível (`44668` DPS).
- **Motor de Dano (PoB2 `1.0`):** Hit médio `44668` · Velocidade `0.79/s` · Crítico `7.7%` (`215%` multi) · **DPS efetivo `44668.5`** (fonte: `player`).
- **Suportes ativos (5/5 validados pelo PoB2 e taticamente coerentes):** Close Combat II, Concentrated Area, Cold Attunement, Embitter, Dismember II.
- **Principais Nótaveis/Ascendência na árvore (`119` pts conectados):** Tawhoa's Cultivation (Regenerate 1% of maximum Life per second while you have a Totem); Vigilance (12% increased Block chance); The Molten One's Gift (+10% to Fire Resistance); Turtle Charm [Warbringer] (You take 15% of damage from Blocked Hits); Imploding Impacts [Warbringer] (Fully Broken Armour you inflict increases all Damage Taken from Hits instead); Relentless (15% increased Armour).
- **Arquitetura Defensiva:** Vida `1950` · ES `93` · Armour `10013` (DR Fís. `51%`) · Evasion `203` (`2%` evade) · Block `75%` · Regen `63/s` · Res `77/75/75/75` · Max Hit P/F/C/L/Ch: `2781/8674/8107/8107/7986`.
- **Anoint recomendado no Amuleto:** **Spiked Shield** (Medo Líquido Concentrado + Sofrimento Líquido Concentrado + Medo Líquido Concentrado).
- **Runas / Soul Cores sugeridos:** Body Rune, Desert Rune, Glacial Rune.
- **Como jogar & Custo:** híbrido ágil de médio/curto alcance. Custo estimado: **`4317.7 Ex`**.
- **Antes vs Depois (vs corpus estudado):** DPS `13631. → 44668.` · EHP `11982. → 25524.` · MaxHit Fís `3877. → 2781.` · Suportes `5 → 5` · Custo `217.3 → 4317.7 Ex`.
- **Descoberta do Grafo de Sinergias (`imm_warbringer_75block_sunder`):** Turtle Charm (75% Max Block) + Renly's Training (35% Base Block) + Chernobog's Pillar + Lay Siege + Giant's Blood/The Vertex + Sunder.
- **Loadout completo no XML (v4):** `3` skills auxiliares (Elemental Weakness, Infernal Cry, Herald of Ice) · `1` jewels encaixadas · `5` flasks/charms · `4` `{rune}` aplicados · Anoint aplicado/recomendado: **Spiked Shield (1254.06 Ex, poe.ninja)** · Weapon Set 2: `16/16` pts de troca (`1` armas swap) · `valid=true` `treeConnected=true`.

---

