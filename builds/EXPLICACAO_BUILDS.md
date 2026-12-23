# Explicação Técnica das 6 Builds Campeãs — PoE 2 (`1_0`)

Gerado automaticamente pelo **Stockfish PoE 2 v6 (Nim puro + PoB2 headless)** lendo o catálogo completo do jogo (`5422` nós, `586` skills, `657` suportes, `1609` bases, `444` uniques incl. `15` jewels e `18` flasks/charms, `10833` mods em 10 tabelas, `1909` anoints e `304` runas/soul cores).

### Melhor Base de Dano — Warrior / Warbringer (`Shadow Illusion`)

- **Por que venceu:** Venceu em **Base de Dano** por atingir o maior DPS real validado no PoB2 (262658 DPS) mantendo piso de sobrevivência e resistências elementais travadas em 75%.
- **Motor de Dano (PoB2 `1.0`):** Hit médio `185703` · Velocidade `1.41/s` · Crítico `8.6%` (`354%` multi) · **DPS efetivo `262658.4`** (fonte: `player`).
- **Suportes ativos (5/5 validados pelo PoB2 e taticamente coerentes):** Cold Attunement, Elemental Armament II, Sevira's Devotion, Static Shocks, Embitter.
- **Principais Nótaveis/Ascendência na árvore (`119` pts conectados):** Last Stand (25% increased Attack Damage if you have been Heavy Stunned Recently); Smash (20% increased Melee Damage); Overwhelming Strike (25% increased Critical Damage Bonus for Attack Damage); Crushing Verdict (5% reduced Attack Speed); Singular Purpose (5% reduced Attack Speed); Rapier (30% increased Critical Damage Bonus with One Handed Melee Weapons).
- **Arquitetura Defensiva:** Vida `1831` · ES `136` · Armour `1186` (DR Fís. `11%`) · Evasion `0` (`0%` evade) · Block `75%` · Regen `0/s` · Res `79/75/75/75` · Max Hit P/F/C/L/Ch: `2081/8196/7025/7025/7596`.
- **Anoint recomendado no Amuleto:** **Chakra of Elements** (Ganância Líquida Diluída + Sofrimento Líquido Concentrado + Ganância Líquida Diluída).
- **Runas / Soul Cores sugeridos:** Body Rune, Desert Rune, Glacial Rune.
- **Como jogar & Custo:** híbrido ágil de médio/curto alcance. Custo estimado: **`3937.0 Ex`**.
- **Antes vs Depois (vs corpus estudado):** DPS `66316. → 262658.` · EHP `7814. → 13020.` · MaxHit Fís `2626. → 2081.` · Suportes `5 → 5` · Custo `101.4 → 3937.0 Ex`.
- **Descoberta do Grafo de Sinergias (`imm_warbringer_75block_shadow`):** Turtle Charm (75% Max Block) + Renly's Training (35% Base Block) + Chernobog's Pillar + Lay Siege + Giant's Blood/The Vertex + Shadow Illusion #3.
- **Configs condicionais merecidas (PoB2):** `conditionEnemyShocked=true, conditionSprinting=true` (sem configs: `195494` DPS / `10109` EHP · delta `+34.4%` DPS / `+28.8%` EHP).
- **Loadout completo no XML (v4):** `6` skills auxiliares (Elemental Weakness, Freezing Mark, Infernal Cry, Herald of Ice, Herald of Ash, Scavenged Plating) · `2` jewels encaixadas · `5` flasks/charms · `2` `{rune}` aplicados · Anoint aplicado/recomendado: **Chakra of Elements (589.80 Ex, poe.ninja)** · Weapon Set 2: `16/16` pts de troca (`1` armas swap) · `valid=true` `treeConnected=true`.

---

### Melhor Defesa — Witch / Lich (`Essence Drain`)

- **Por que venceu:** Venceu em **Defesa (Anti-One-Shot)** por maximizar o **Max Hit Físico (8919)** e elemental (31854) com EHP (19055) e resistências fechadas (diferente de `best_overall`, que equilibra DPS + Block/EHP).
- **Motor de Dano (PoB2 `1.0`):** Hit médio `3943` · Velocidade `1.70/s` · Crítico `0.0%` (`0%` multi) · **DPS efetivo `6703.4`** (fonte: `player`).
- **Suportes ativos (5/5 validados pelo PoB2 e taticamente coerentes):** Considered Casting, Controlled Destruction, Living Lightning II, Swift Affliction II, Elemental Focus.
- **Principais Nótaveis/Ascendência na árvore (`119` pts conectados):** Eldritch Will (Add 15% of maximum Energy Shield to your Stun Threshold); Vile Mending (Minions have 20% increased maximum Life); Enhanced Barrier (25% increased maximum Energy Shield); Rapid Recharge (12% increased Energy Shield Recharge Rate); Eldritch Empowerment [Lich] (Sacrificing Energy Shield does not interrupt Recharge); Dampening Shield (28% increased maximum Energy Shield).
- **Arquitetura Defensiva:** Vida `2605` · ES `5367` · Armour `0` (DR Fís. `0%`) · Evasion `7` (`0%` evade) · Block `0%` · Regen `45/s` · Res `75/75/75/75` · Max Hit P/F/C/L/Ch: `8919/31854/31854/31854/23048`.
- **Anoint recomendado no Amuleto:** **Fleshcrafting** (Isolamento Líquido Concentrado + Ganância Líquida Diluída + Medo Líquido Concentrado).
- **Runas / Soul Cores sugeridos:** Body Rune, Desert Rune, Glacial Rune.
- **Como jogar & Custo:** caster à distância: foque em posicionamento e área de efeito. Custo estimado: **`2430.7 Ex`**.
- **Antes vs Depois (vs corpus estudado):** DPS `6842. → 6703.` · EHP `13223. → 19055.` · MaxHit Fís `6113. → 8919.` · Suportes `5 → 5` · Custo `200.6 → 2430.7 Ex`.
- **Loadout completo no XML (v4):** `5` skills auxiliares (Despair, Withering Presence, Grim Feast, Ghost Dance, Overwhelming Presence) · `2` jewels encaixadas · `5` flasks/charms · `4` `{rune}` aplicados · Anoint aplicado/recomendado: **Fleshcrafting (2111.98 Ex, poe.ninja)** · Weapon Set 2: `16/16` pts de troca (`2` armas swap) · `valid=true` `treeConnected=true`.

---

### Mais Facil de Jogar — Witch / Infernalist (`Skeletal Arsonist`)

- **Por que venceu:** Venceu em **Facilidade de Jogo** (Ease 100.0/100) combinando gameplay à distância/limpa, mobilidade, folga de mana/spirit e sobrevivência consistente.
- **Motor de Dano (PoB2 `1.0`):** Hit médio `0` · Velocidade `0.00/s` · Crítico `0.0%` (`200%` multi) · **DPS efetivo `2961.6`** (fonte: `minion`).
- **Suportes ativos (5/5 validados pelo PoB2 e taticamente coerentes):** Feeding Frenzy II, Hulking Minions, Minion Mastery, Crazed Minions, Minion Instability.
- **Principais Nótaveis/Ascendência na árvore (`119` pts conectados):** Vile Mending (Minions have 20% increased maximum Life); Beidat's Will [Infernalist] (Reserves 33% of Life); Eldritch Will (Add 15% of maximum Energy Shield to your Stun Threshold); Relentless Fallen (3% increased Movement Speed); Enhanced Barrier (25% increased maximum Energy Shield); Entropic Incarnation (Minions have +13% to Chaos Resistance).
- **Arquitetura Defensiva:** Vida `2148` · ES `3027` · Armour `616` (DR Fís. `7%`) · Evasion `7` (`0%` evade) · Block `50%` · Regen `0/s` · Res `75/75/75/75` · Max Hit P/F/C/L/Ch: `5078/15950/15951/15951/11810`.
- **Anoint recomendado no Amuleto:** **Immaterial** (Ira Líquida Diluída + Desgosto Líquido + Inveja Líquida).
- **Runas / Soul Cores sugeridos:** Body Rune, Desert Rune, Glacial Rune.
- **Como jogar & Custo:** estilo invocador: deixe os lacaios atacarem enquanto posiciona e desvia. Custo estimado: **`215.4 Ex`**.
- **Antes vs Depois (vs corpus estudado):** DPS `1239. → 2962.` · EHP `7440. → 20965.` · MaxHit Fís `3744. → 5078.` · Suportes `5 → 5` · Custo `226.5 → 215.4 Ex`.
- **Configs condicionais merecidas (PoB2):** `conditionSprinting=true` (sem configs: `2962` DPS / `16407` EHP · delta `+0.0%` DPS / `+27.8%` EHP).
- **Loadout completo no XML (v4):** `4` skills auxiliares (Pain Offering, Elemental Weakness, Grim Feast, Overwhelming Presence) · `2` jewels encaixadas · `5` flasks/charms · `4` `{rune}` aplicados · Anoint aplicado/recomendado: **Immaterial (26.75 Ex, poe.ninja)** · Weapon Set 2: `16/16` pts de troca (`2` armas swap) · `valid=true` `treeConnected=true`.

---

### Melhor Preco (Custo-Beneficio) — Monk / Invoker (`Ice Strike`)

- **Por que venceu:** Venceu em **Melhor Preço** entregando 11075 DPS e 8584 EHP por **15.6 Ex** (dentro do teto configurado).
- **Motor de Dano (PoB2 `1.0`):** Hit médio `2740` · Velocidade `4.04/s` · Crítico `4.7%` (`220%` multi) · **DPS efetivo `11075.4`** (fonte: `player`).
- **Suportes ativos (5/5 validados pelo PoB2 e taticamente coerentes):** Concentrated Area, Rage III, Close Combat II, Dismember II, Impaling Blade III.
- **Principais Nótaveis/Ascendência na árvore (`119` pts conectados):** Storm Swell (Damage Penetrates 15% Cold Resistance); Storm Surge (Damage Penetrates 8% Cold Resistance); First Teachings of the Keeper (+5% to Fire Resistance); Lead me through Grace... [Invoker] (+1 to Spirit for every 8 Item Energy Shield on Equipped Body Armour); First Principle of the Hollow (20% increased Evasion Rating); Immaterial (50% increased Evasion Rating if Energy Shield Recharge has started in the past 2 seconds).
- **Arquitetura Defensiva:** Vida `1918` · ES `29` · Armour `0` (DR Fís. `35%`) · Evasion `5156` (`36%` evade) · Block `0%` · Regen `0/s` · Res `75/75/76/57` · Max Hit P/F/C/L/Ch: `2370/6954/6954/7211/4494`.
- **Anoint recomendado no Amuleto:** **Insulated Treads** (Ira Líquida Diluída + Ira Líquida Diluída + Ira Líquida Diluída).
- **Runas / Soul Cores sugeridos:** Soul Core of Tacati, Greater Iron Rune, Desert Rune.
- **Como jogar & Custo:** híbrido ágil de médio/curto alcance. Custo estimado: **`15.6 Ex`**.
- **Antes vs Depois (vs corpus estudado):** DPS `4848. → 11075.` · EHP `10508. → 8584.` · MaxHit Fís `2641. → 2370.` · Suportes `5 → 5` · Custo `111.6 → 15.6 Ex`.
- **Configs condicionais merecidas (PoB2):** `multiplierRage=25` (sem configs: `8795` DPS / `8584` EHP · delta `+25.9%` DPS / `+0.0%` EHP).
- **Loadout completo no XML (v4):** `4` skills auxiliares (Elemental Weakness, Freezing Mark, Herald of Ice, Wind Dancer) · `0` jewels encaixadas · `4` flasks/charms · `4` `{rune}` aplicados · Anoint aplicado/recomendado: **Insulated Treads (1.60 Ex, poe.ninja)** · Weapon Set 2: `16/16` pts de troca (`1` armas swap) · `valid=true` `treeConnected=true`.

---

### Melhor Geral — Monk / Acolyte of Chayula (`Shadow Illusion`)

- **Por que venceu:** Venceu em **Melhor Geral** pelo melhor equilíbrio normalizado entre DPS (100880), EHP (29769), facilidade (72.0) e eficiência por Exalted.
- **Motor de Dano (PoB2 `1.0`):** Hit médio `60800` · Velocidade `1.66/s` · Crítico `7.5%` (`230%` multi) · **DPS efetivo `100880.1`** (fonte: `player`).
- **Suportes ativos (5/5 validados pelo PoB2 e taticamente coerentes):** Cold Attunement, Elemental Armament II, Sevira's Devotion, Static Shocks, Embitter.
- **Principais Nótaveis/Ascendência na árvore (`119` pts conectados):** Chayula's Gift [Acolyte of Chayula] (+10% to Maximum Chaos Resistance); Eldritch Will (Add 15% of maximum Energy Shield to your Stun Threshold); Scales of the Wyvern (20% faster start of Energy Shield Recharge while Shapeshifted); Enhanced Barrier (25% increased maximum Energy Shield); Rapid Recharge (12% increased Energy Shield Recharge Rate); Convalescence (10% reduced Energy Shield Recharge Rate).
- **Arquitetura Defensiva:** Vida `1` · ES `5079` · Armour `616` (DR Fís. `7%`) · Evasion `203` (`2%` evade) · Block `52%` · Regen `0/s` · Res `75/75/75/85` · Max Hit P/F/C/L/Ch: `6429/18152/18152/18152/0`.
- **Anoint recomendado no Amuleto:** **Vigilance** (Culpa Líquida Diluída + Inveja Líquida + Culpa Líquida Diluída).
- **Runas / Soul Cores sugeridos:** Body Rune, Desert Rune, Glacial Rune.
- **Como jogar & Custo:** híbrido ágil de médio/curto alcance. Custo estimado: **`3257.9 Ex`**.
- **Antes vs Depois (vs corpus estudado):** DPS `66316. → 100880.` · EHP `7814. → 29769.` · MaxHit Fís `2626. → 6429.` · Suportes `5 → 5` · Custo `101.4 → 3257.9 Ex`.
- **Descoberta do Grafo de Sinergias (`imm_chayula_ci_shadow`):** Chaos Inoculation (Life=1, imune a Chaos e Bleed) + Chayula's Gift (20% Phys taken as Chaos -> ANULADO!) + Pure ES + Giant's Blood/The Vertex + Chernobog + Shadow Illusion #3.
- **Configs condicionais merecidas (PoB2):** `conditionEnemyShocked=true, conditionSprinting=true` (sem configs: `77317` DPS / `25517` EHP · delta `+30.5%` DPS / `+16.7%` EHP).
- **Loadout completo no XML (v4):** `8` skills auxiliares (Elemental Weakness, Freezing Mark, Infernal Cry, Herald of Ice, Herald of Ash, Scavenged Plating, Overwhelming Presence, Attrition) · `1` jewels encaixadas · `5` flasks/charms · `4` `{rune}` aplicados · Anoint aplicado/recomendado: **Vigilance (9.18 Ex, poe.ninja)** · Weapon Set 2: `16/16` pts de troca (`1` armas swap) · `valid=true` `treeConnected=true`.

---

### Invulneravel + Dano Maximo — Warrior / Warbringer (`Sunder`)

- **Por que venceu:** Venceu em **Invulnerável + Dano Máximo** combinando imunidades/mitigação extrema (Block `75%` · ES `68` · EHP `25031` · Res `77/75/75/75`) com o maior DPS possível (`43924` DPS).
- **Motor de Dano (PoB2 `1.0`):** Hit médio `43924` · Velocidade `0.86/s` · Crítico `7.8%` (`215%` multi) · **DPS efetivo `43924.2`** (fonte: `player`).
- **Suportes ativos (5/5 validados pelo PoB2 e taticamente coerentes):** Rage III, Close Combat II, Cold Attunement, Concentrated Area, Dismember II.
- **Principais Nótaveis/Ascendência na árvore (`119` pts conectados):** Tawhoa's Cultivation (Regenerate 1% of maximum Life per second while you have a Totem); Vigilance (12% increased Block chance); The Molten One's Gift (+10% to Fire Resistance); Turtle Charm [Warbringer] (You take 15% of damage from Blocked Hits); Imploding Impacts [Warbringer] (Fully Broken Armour you inflict increases all Damage Taken from Hits instead); Rongokurai's Grace (50% more Armour from Equipped Boots while you have a Totem).
- **Arquitetura Defensiva:** Vida `2022` · ES `68` · Armour `10752` (DR Fís. `52%`) · Evasion `203` (`2%` evade) · Block `75%` · Regen `63/s` · Res `77/75/75/75` · Max Hit P/F/C/L/Ch: `2875/8911/7773/8331/8224`.
- **Anoint recomendado no Amuleto:** **Spiked Shield** (Medo Líquido Concentrado + Sofrimento Líquido Concentrado + Medo Líquido Concentrado).
- **Runas / Soul Cores sugeridos:** Body Rune, Desert Rune, Glacial Rune.
- **Como jogar & Custo:** híbrido ágil de médio/curto alcance. Custo estimado: **`4384.0 Ex`**.
- **Antes vs Depois (vs corpus estudado):** DPS `13631. → 43924.` · EHP `11982. → 25031.` · MaxHit Fís `3877. → 2875.` · Suportes `5 → 5` · Custo `217.3 → 4384.0 Ex`.
- **Descoberta do Grafo de Sinergias (`imm_warbringer_75block_sunder`):** Turtle Charm (75% Max Block) + Renly's Training (35% Base Block) + Chernobog's Pillar + Lay Siege + Giant's Blood/The Vertex + Sunder.
- **Configs condicionais merecidas (PoB2):** `multiplierRage=25` (sem configs: `35007` DPS / `25031` EHP · delta `+25.5%` DPS / `+0.0%` EHP).
- **Loadout completo no XML (v4):** `7` skills auxiliares (Elemental Weakness, Infernal Cry, Herald of Ice, Herald of Ash, Scavenged Plating, Overwhelming Presence, Attrition) · `1` jewels encaixadas · `5` flasks/charms · `4` `{rune}` aplicados · Anoint aplicado/recomendado: **Spiked Shield (989.27 Ex, poe.ninja)** · Weapon Set 2: `16/16` pts de troca (`1` armas swap) · `valid=true` `treeConnected=true`.

---

