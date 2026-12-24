# Explicação Técnica das 6 Builds Campeãs — PoE 2 (`1_0`)

Gerado automaticamente pelo **Stockfish PoE 2 v7.0 (Nim puro + PoB2 v0.27.0 headless)** lendo o catálogo completo do jogo (`5443` nós, `587` skills, `657` suportes, `1609` bases, `519` uniques incl. `16` jewels e `19` flasks/charms, cobertura `poe.ninja` `507/507`, `10906` mods em 12 categorias, `1909` anoints e `304` runas/soul cores).

### Melhor Base de Dano — Warrior / Titan (`Hammer of the Gods`)

- **Por que venceu:** Venceu em **Base de Dano** por atingir o maior DPS real validado no PoB2 (276006 DPS) mantendo piso de sobrevivência e resistências elementais travadas em 75%.
- **Motor de Dano (PoB2 `1.0`):** Hit médio `187891` · Velocidade `1.24/s` · Crítico `9.0%` (`370%` multi) · **DPS efetivo `276006.4`** (fonte: `player`).
- **Suportes ativos (5/5 validados pelo PoB2 e taticamente coerentes):** Close Combat II, Concentrated Area, Brambleslam, Fist Of Kalguur, Rage III.
- **Principais Nótaveis/Ascendência na árvore (`119` pts conectados):** Smash (20% increased Melee Damage); Overwhelming Strike (25% increased Critical Damage Bonus for Attack Damage); Crushing Verdict (5% reduced Attack Speed); Singular Purpose (5% reduced Attack Speed); Made to Last (30% increased Armour); Honourless (25% increased Armour if you've Hit an Enemy with a Melee Attack Recently).
- **Arquitetura Defensiva:** Vida `2501` · ES `68` · Armour `6017` (DR Fís. `38%`) · Evasion `203` (`2%` evade) · Block `0%` · Regen `14/s` · Res `75/75/75/75` · Max Hit P/F/C/L/Ch: `3072/9175/9175/9175/10140`.
- **Anoint recomendado no Amuleto:** **Left Hand of Darkness** (Isolamento Líquido Concentrado + Sofrimento Líquido Concentrado + Inveja Líquida).
- **Runas / Soul Cores sugeridos:** Greater Iron Rune, Desert Rune, Glacial Rune.
- **Como jogar & Custo:** combate corpo a corpo de alto impacto exigindo leitura de telegraphs. Custo estimado: **`6284.3 Ex`**.
- **Configs condicionais merecidas (PoB2):** `multiplierRage=25` (sem configs: `220586` DPS / `7190` EHP · delta `+25.1%` DPS / `+0.0%` EHP).
- **Loadout completo no XML (v4):** `6` skills auxiliares (Elemental Weakness, Infernal Cry, Herald of Ice, Herald of Ash, Scavenged Plating, Overwhelming Presence) · `4` jewels encaixadas · `5` flasks/charms · `4` `{rune}` aplicados · Anoint aplicado/recomendado: **Left Hand of Darkness (3231.07 Ex, poe.ninja)** · Weapon Set 2: `16/16` pts de troca (`1` armas swap) · `valid=true` `treeConnected=true`.

---

### Melhor Defesa — Sorceress / Stormweaver (`Spark`)

- **Por que venceu:** Venceu em **Defesa (Anti-One-Shot)** por maximizar o **Max Hit Físico (16622)** e elemental (59115) com EHP (64102) e resistências fechadas (diferente de `best_overall`, que equilibra DPS + Block/EHP).
- **Motor de Dano (PoB2 `1.0`):** Hit médio `1990` · Velocidade `1.93/s` · Crítico `0.0%` (`0%` multi) · **DPS efetivo `3869.8`** (fonte: `player`).
- **Suportes ativos (5/5 validados pelo PoB2 e taticamente coerentes):** Considered Casting, Controlled Destruction, Living Lightning II, Swift Affliction II, Coursing Current.
- **Principais Nótaveis/Ascendência na árvore (`119` pts conectados):** Eldritch Will (Add 15% of maximum Energy Shield to your Stun Threshold); Enhanced Barrier (25% increased maximum Energy Shield); Rapid Recharge (12% increased Energy Shield Recharge Rate); Dampening Shield (28% increased maximum Energy Shield); Dependable Ward (+8% to Chaos Resistance); Heavy Buffer (40% increased maximum Energy Shield).
- **Arquitetura Defensiva:** Vida `1219` · ES `15016` · Armour `804` (DR Fís. `8%`) · Evasion `8` (`0%` evade) · Block `50%` · Regen `0/s` · Res `75/75/75/34` · Max Hit P/F/C/L/Ch: `16622/59115/59115/59115/13684`.
- **Anoint recomendado no Amuleto:** **First Principle of the Hollow** (Paranoia Líquida + Desespero Líquido + Desgosto Líquido).
- **Runas / Soul Cores sugeridos:** Soul Core of Tacati, Body Rune, Desert Rune.
- **Como jogar & Custo:** caster à distância: foque em posicionamento e área de efeito. Custo estimado: **`453.1 Ex`**.
- **Antes vs Depois (vs corpus estudado):** DPS `3261. → 3870.` · EHP `9545. → 64102.` · MaxHit Fís `4445. → 16622.` · Suportes `5 → 5` · Custo `200.6 → 453.1 Ex`.
- **Descoberta do Grafo de Sinergias (`syn_stormweaver_archmage_es`):** Stormweaver com Arcane Surge / Elemental Storm / choque duplo + equipamento Pure ES (`ci_es`).
- **Configs condicionais merecidas (PoB2):** `conditionSprinting=true` (sem configs: `3638` DPS / `53686` EHP · delta `+6.4%` DPS / `+19.4%` EHP).
- **Loadout completo no XML (v4):** `4` skills auxiliares (Elemental Weakness, Frost Bomb, Grim Feast, Overwhelming Presence) · `1` jewels encaixadas · `5` flasks/charms · `4` `{rune}` aplicados · Anoint aplicado/recomendado: **First Principle of the Hollow (114.00 Ex, poe.ninja)** · Weapon Set 2: `16/16` pts de troca (`2` armas swap) · `valid=true` `treeConnected=true`.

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
- **Loadout completo no XML (v4):** `6` skills auxiliares (Elemental Weakness, Infernal Cry, Herald of Ice, Herald of Ash, Scavenged Plating, Overwhelming Presence) · `2` jewels encaixadas · `5` flasks/charms · `4` `{rune}` aplicados · Anoint aplicado/recomendado: **Spiked Shield (1254.06 Ex, poe.ninja)** · Weapon Set 2: `16/16` pts de troca (`1` armas swap) · `valid=true` `treeConnected=true`.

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
- **Loadout completo no XML (v4):** `4` skills auxiliares (Elemental Weakness, Infernal Cry, Herald of Ice, Herald of Ash) · `1` jewels encaixadas · `5` flasks/charms · `4` `{rune}` aplicados · Anoint aplicado/recomendado: **Spiked Shield (1254.06 Ex, poe.ninja)** · Weapon Set 2: `16/16` pts de troca (`1` armas swap) · `valid=true` `treeConnected=true`.

---

