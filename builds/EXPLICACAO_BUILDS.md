# Explicação Técnica das 5 Builds Campeãs — PoE 2 (`1_0`)

Gerado automaticamente pelo **Stockfish PoE 2 (Nim puro + PoB2 headless)** usando dados reais da árvore `1_0`, `586` skills, `657` suportes, `404` uniques, `1909` receitas de anoint e `304` runas/soul cores.

### Melhor Base de Dano — Huntress / Ritualist (`Shadow Illusion`)

- **Por que venceu:** Venceu em **Base de Dano** por atingir o maior DPS real validado no PoB2 (72821 DPS) mantendo piso de sobrevivência e resistências elementais travadas em 75%.
- **Motor de Dano (PoB2 `1.0`):** Hit médio `47808` · Velocidade `1.52/s` · Crítico `9.0%` (`343%` multi) · **DPS efetivo `72820.6`** (fonte: `player`).
- **Suportes ativos (5/5 validados pelo PoB2 e taticamente coerentes):** Cold Attunement, Elemental Armament II, Sevira's Devotion, Static Shocks, Embitter.
- **Principais Nótaveis/Ascendência na árvore (`103` pts conectados):** Last Stand (25% increased Attack Damage if you have been Heavy Stunned Recently); Heavy Weaponry (15% increased Melee Damage); Rapier (30% increased Critical Damage Bonus with One Handed Melee Weapons); Greatsword (+30% to Critical Damage Bonus with Two Handed Melee Weapons); Battle Dance (35% increased Attack Damage while moving); Cruel Methods (Break 40% increased Armour).
- **Arquitetura Defensiva:** Vida `2354` · ES `124` · Armour `1330` (DR Fís. `12%`) · Evasion `0` (`0%` evade) · Block `26%` · Regen `0/s` · Res `75/75/75/75` · Max Hit P/F/C/L/Ch: `2604/8850/8850/8850/9664`.
- **Anoint recomendado no Amuleto:** **Explosive Empowerment** (Paranoia Líquida + Sofrimento Líquido Concentrado + Desespero Líquido).
- **Runas / Soul Cores sugeridos:** Body Rune, Desert Rune, Glacial Rune.
- **Como jogar & Custo:** híbrido ágil de médio/curto alcance. Custo estimado: **`234.2 Ex`**.
- **Antes vs Depois (vs corpus estudado):** DPS `66316. → 72821.` · EHP `7814. → 7776.` · MaxHit Fís `2626. → 2604.` · Suportes `5 → 5` · Custo `101.4 → 234.2 Ex`.
- **Descoberta do Grafo de Sinergias (`syn_giantsblood_shadow_ritualist`):** Grafo detectou Giant's Blood <-> The Vertex, Tribal Mask (zera STR triplicada), Chernobog's Pillar, Blacksteel Tower Shield + Lay Siege (escala Block em dano), e sub-skill #3 de Shadow Illusion (mult Lv20 = 12.68x).
- **Configs condicionais merecidas (PoB2):** `conditionBlockedRecently=true, conditionSprinting=true`.

---

### Melhor Defesa — Witch / Lich (`Essence Drain`)

- **Por que venceu:** Venceu em **Defesa** por maximizar EHP (18577), Max Hit físico (8607) e elemental (30740) com resistências fechadas.
- **Motor de Dano (PoB2 `1.0`):** Hit médio `2345` · Velocidade `1.39/s` · Crítico `0.0%` (`0%` multi) · **DPS efetivo `3253.0`** (fonte: `player`).
- **Suportes ativos (5/5 validados pelo PoB2 e taticamente coerentes):** Considered Casting, Controlled Destruction, Living Lightning II, Swift Affliction II, Elemental Focus.
- **Principais Nótaveis/Ascendência na árvore (`103` pts conectados):** Eldritch Will (Add 15% of maximum Energy Shield to your Stun Threshold); Vile Mending (Minions have 20% increased maximum Life); Enhanced Barrier (25% increased maximum Energy Shield); Rapid Recharge (12% increased Energy Shield Recharge Rate); Eldritch Empowerment [Lich] (Sacrificing Energy Shield does not interrupt Recharge); Dampening Shield (28% increased maximum Energy Shield).
- **Arquitetura Defensiva:** Vida `2692` · ES `5028` · Armour `0` (DR Fís. `0%`) · Evasion `7` (`0%` evade) · Block `0%` · Regen `45/s` · Res `75/75/75/75` · Max Hit P/F/C/L/Ch: `8607/30740/30740/30740/22599`.
- **Anoint recomendado no Amuleto:** **Tawhoa's Cultivation** (Inveja Líquida + Medo Líquido Concentrado + Paranoia Líquida).
- **Runas / Soul Cores sugeridos:** Body Rune, Desert Rune, Glacial Rune.
- **Como jogar & Custo:** caster à distância: foque em posicionamento e área de efeito. Custo estimado: **`290.7 Ex`**.
- **Antes vs Depois (vs corpus estudado):** DPS `6842. → 3253.` · EHP `13223. → 18577.` · MaxHit Fís `6113. → 8607.` · Suportes `5 → 5` · Custo `200.6 → 290.7 Ex`.

---

### Mais Facil de Jogar — Warrior / Warbringer (`Shockwave Totem`)

- **Por que venceu:** Venceu em **Facilidade de Jogo** (Ease 89.6/100) combinando gameplay à distância/limpa, mobilidade, folga de mana/spirit e sobrevivência consistente.
- **Motor de Dano (PoB2 `1.0`):** Hit médio `4424` · Velocidade `0.80/s` · Crítico `7.2%` (`287%` multi) · **DPS efetivo `4424.3`** (fonte: `player`).
- **Suportes ativos (2/5 validados pelo PoB2 e taticamente coerentes):** Concentrated Area, Rage III.
- **Principais Nótaveis/Ascendência na árvore (`103` pts conectados):** Rongokurai's Grace (50% more Armour from Equipped Boots while you have a Totem); Imploding Impacts [Warbringer] (Fully Broken Armour you inflict increases all Damage Taken from Hits instead); Made to Last (30% increased Armour); Honourless (25% increased Armour if you've Hit an Enemy with a Melee Attack Recently); Ngamahu's Scorching (Totems have 20% additional Physical Damage Reduction); Smash (20% increased Melee Damage).
- **Arquitetura Defensiva:** Vida `2463` · ES `0` · Armour `4057` (DR Fís. `29%`) · Evasion `7` (`0%` evade) · Block `0%` · Regen `0/s` · Res `75/75/75/75` · Max Hit P/F/C/L/Ch: `2817/8896/8896/8896/9852`.
- **Anoint recomendado no Amuleto:** **Tawhoa's Cultivation** (Inveja Líquida + Medo Líquido Concentrado + Paranoia Líquida).
- **Runas / Soul Cores sugeridos:** Body Rune, Desert Rune, Glacial Rune.
- **Como jogar & Custo:** híbrido ágil de médio/curto alcance. Custo estimado: **`229.2 Ex`**.
- **Antes vs Depois (vs corpus estudado):** DPS `1348. → 4424.` · EHP `9200. → 6782.` · MaxHit Fís `3252. → 2817.` · Suportes `5 → 2` · Custo `217.3 → 229.2 Ex`.
- **Descoberta do Grafo de Sinergias (`syn_totem_subskill_warbringer`):** Detector de sub-skills descobriu Shockwave Totem sub-skill #2 (ShockwaveTotemQuakePlayer) que realmente calcula DPS no PoB2.
- **Configs condicionais merecidas (PoB2):** `multiplierRage=25`.

---

### Melhor Preco (Custo-Beneficio) — Monk / Invoker (`Ice Strike`)

- **Por que venceu:** Venceu em **Melhor Preço** entregando 8357 DPS e 7673 EHP por **11.0 Ex** (dentro do teto configurado).
- **Motor de Dano (PoB2 `1.0`):** Hit médio `2067` · Velocidade `4.04/s` · Crítico `4.7%` (`220%` multi) · **DPS efetivo `8357.3`** (fonte: `player`).
- **Suportes ativos (5/5 validados pelo PoB2 e taticamente coerentes):** Concentrated Area, Close Combat II, Rage III, Elemental Focus, Impaling Blade III.
- **Principais Nótaveis/Ascendência na árvore (`103` pts conectados):** Storm Swell (Damage Penetrates 15% Cold Resistance); Storm Surge (Damage Penetrates 8% Cold Resistance); First Teachings of the Keeper (+5% to Fire Resistance); Lead me through Grace... [Invoker] (+1 to Spirit for every 8 Item Energy Shield on Equipped Body Armour); First Principle of the Hollow (20% increased Evasion Rating); Immaterial (50% increased Evasion Rating if Energy Shield Recharge has started in the past 2 seconds).
- **Arquitetura Defensiva:** Vida `1892` · ES `29` · Armour `0` (DR Fís. `33%`) · Evasion `4794` (`34%` evade) · Block `0%` · Regen `0/s` · Res `75/75/76/35` · Max Hit P/F/C/L/Ch: `2318/6861/6861/7115/2933`.
- **Anoint recomendado no Amuleto:** **Tawhoa's Cultivation** (Inveja Líquida + Medo Líquido Concentrado + Paranoia Líquida).
- **Runas / Soul Cores sugeridos:** Soul Core of Tacati, Greater Iron Rune, Desert Rune.
- **Como jogar & Custo:** híbrido ágil de médio/curto alcance. Custo estimado: **`11.0 Ex`**.
- **Antes vs Depois (vs corpus estudado):** DPS `4848. → 8357.` · EHP `10508. → 7673.` · MaxHit Fís `2641. → 2318.` · Suportes `5 → 5` · Custo `111.6 → 11.0 Ex`.

---

### Melhor Geral — Warrior / Titan (`Sunder`)

- **Por que venceu:** Venceu em **Melhor Geral** pelo melhor equilíbrio normalizado entre DPS (14415), EHP (35903), facilidade (69.6) e eficiência por Exalted.
- **Motor de Dano (PoB2 `1.0`):** Hit médio `14415` · Velocidade `0.70/s` · Crítico `5.8%` (`200%` multi) · **DPS efetivo `14414.5`** (fonte: `player`).
- **Suportes ativos (5/5 validados pelo PoB2 e taticamente coerentes):** Concentrated Area, Cold Attunement, Brambleslam, Embitter, Dismember II.
- **Principais Nótaveis/Ascendência na árvore (`103` pts conectados):** Tawhoa's Cultivation (Regenerate 1% of maximum Life per second while you have a Totem); Colossal Shield (3% reduced Movement Speed); Vigilance (12% increased Block chance); The Molten One's Gift (+10% to Fire Resistance); Relentless (15% increased Armour); Unnatural Resilience (+3% to all Elemental Resistances).
- **Arquitetura Defensiva:** Vida `2685` · ES `68` · Armour `18827` (DR Fís. `66%`) · Evasion `203` (`2%` evade) · Block `52%` · Regen `88/s` · Res `75/75/75/75` · Max Hit P/F/C/L/Ch: `4036/11602/11602/11602/10876`.
- **Anoint recomendado no Amuleto:** **Last Stand** (Paranoia Líquida + Medo Líquido Concentrado + Medo Líquido Concentrado).
- **Runas / Soul Cores sugeridos:** Body Rune, Desert Rune, Glacial Rune.
- **Como jogar & Custo:** híbrido ágil de médio/curto alcance. Custo estimado: **`262.3 Ex`**.
- **Antes vs Depois (vs corpus estudado):** DPS `13631. → 14415.` · EHP `11982. → 35903.` · MaxHit Fís `3877. → 4036.` · Suportes `5 → 5` · Custo `217.3 → 262.3 Ex`.
- **Descoberta do Grafo de Sinergias (`syn_giantsblood_block_slam`):** Combo Giant's Blood + The Vertex, Tribal Mask permite empunhar Two Hand Mace com Chernobog's Pillar, Blacksteel Tower Shield e converter Block em dano (Lay Siege + Block Shield).
- **Configs condicionais merecidas (PoB2):** `conditionBlockedRecently=true`.

---

