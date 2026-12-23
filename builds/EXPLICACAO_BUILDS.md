# Explicação Técnica das 5 Builds Campeãs — PoE 2 (`1_0`)

Gerado automaticamente pelo **Stockfish PoE 2 (Nim puro + PoB2 headless)** usando dados reais da árvore `1_0`, `586` skills, `657` suportes, `404` uniques, `1909` receitas de anoint e `304` runas/soul cores.

### Melhor Base de Dano — Huntress / Ritualist (`Shadow Illusion`)

- **Por que venceu:** Venceu em **Base de Dano** por atingir o maior DPS real validado no PoB2 (180516 DPS) mantendo piso de sobrevivência e resistências elementais travadas em 75%.
- **Motor de Dano (PoB2 `1.0`):** Hit médio `116432` · Velocidade `1.55/s` · Crítico `9.0%` (`408%` multi) · **DPS efetivo `180516.0`** (fonte: `player`).
- **Suportes ativos (5/5 validados pelo PoB2 e taticamente coerentes):** Cold Attunement, Elemental Armament II, Sevira's Devotion, Static Shocks, Embitter.
- **Principais Nótaveis/Ascendência na árvore (`103` pts conectados):** Last Stand (25% increased Attack Damage if you have been Heavy Stunned Recently); Heavy Weaponry (15% increased Melee Damage); Rapier (30% increased Critical Damage Bonus with One Handed Melee Weapons); Greatsword (+30% to Critical Damage Bonus with Two Handed Melee Weapons); Battle Dance (35% increased Attack Damage while moving); Cruel Methods (Break 40% increased Armour).
- **Arquitetura Defensiva:** Vida `2354` · ES `124` · Armour `1330` (DR Fís. `12%`) · Evasion `0` (`0%` evade) · Block `34%` · Regen `0/s` · Res `75/75/75/75` · Max Hit P/F/C/L/Ch: `2604/8850/8850/8850/9664`.
- **Anoint recomendado no Amuleto:** **Explosive Empowerment** (Paranoia Líquida + Sofrimento Líquido Concentrado + Desespero Líquido).
- **Runas / Soul Cores sugeridos:** Body Rune, Desert Rune, Glacial Rune.
- **Como jogar & Custo:** híbrido ágil de médio/curto alcance. Custo estimado: **`258.5 Ex`**.
- **Antes vs Depois (vs corpus estudado):** DPS `66316. → 180516.` · EHP `7814. → 8719.` · MaxHit Fís `2626. → 2604.` · Suportes `5 → 5` · Custo `101.4 → 258.5 Ex`.
- **Descoberta do Grafo de Sinergias (`syn_giantsblood_shadow_ritualist`):** Grafo detectou Giant's Blood <-> The Vertex, Tribal Mask (zera STR triplicada), Chernobog's Pillar, Blacksteel Tower Shield + Lay Siege (escala Block em dano), e sub-skill #3 de Shadow Illusion (mult Lv20 = 12.68x).
- **Configs condicionais merecidas (PoB2):** `conditionBlockedRecently=true, conditionSprinting=true` (sem configs: `180516` DPS / `8719` EHP).
- **Loadout completo no XML:** `8` skills auxiliares (Elemental Weakness, Freezing Mark, Infernal Cry, Herald of Ice, Herald of Ash, Scavenged Plating, Overwhelming Presence, Attrition) · `3` jewels encaixadas · `5` flasks/charms · Anoint aplicado: **Tawhoa's Cultivation**.

---

### Melhor Defesa — Witch / Lich (`Essence Drain`)

- **Por que venceu:** Venceu em **Defesa (Anti-One-Shot)** por maximizar o **Max Hit Físico (8515)** e elemental (30412) com EHP (18371) e resistências fechadas (diferente de `best_overall`, que equilibra DPS + Block/EHP).
- **Motor de Dano (PoB2 `1.0`):** Hit médio `3970` · Velocidade `1.70/s` · Crítico `0.0%` (`0%` multi) · **DPS efetivo `6748.5`** (fonte: `player`).
- **Suportes ativos (5/5 validados pelo PoB2 e taticamente coerentes):** Considered Casting, Controlled Destruction, Living Lightning II, Swift Affliction II, Elemental Focus.
- **Principais Nótaveis/Ascendência na árvore (`103` pts conectados):** Eldritch Will (Add 15% of maximum Energy Shield to your Stun Threshold); Vile Mending (Minions have 20% increased maximum Life); Enhanced Barrier (25% increased maximum Energy Shield); Rapid Recharge (12% increased Energy Shield Recharge Rate); Eldritch Empowerment [Lich] (Sacrificing Energy Shield does not interrupt Recharge); Dampening Shield (28% increased maximum Energy Shield).
- **Arquitetura Defensiva:** Vida `2719` · ES `4927` · Armour `0` (DR Fís. `0%`) · Evasion `7` (`0%` evade) · Block `0%` · Regen `45/s` · Res `75/75/75/75` · Max Hit P/F/C/L/Ch: `8515/30412/30412/30412/22469`.
- **Anoint recomendado no Amuleto:** **Tawhoa's Cultivation** (Inveja Líquida + Medo Líquido Concentrado + Paranoia Líquida).
- **Runas / Soul Cores sugeridos:** Body Rune, Desert Rune, Glacial Rune.
- **Como jogar & Custo:** caster à distância: foque em posicionamento e área de efeito. Custo estimado: **`306.7 Ex`**.
- **Antes vs Depois (vs corpus estudado):** DPS `6842. → 6749.` · EHP `13223. → 18371.` · MaxHit Fís `6113. → 8515.` · Suportes `5 → 5` · Custo `200.6 → 306.7 Ex`.
- **Loadout completo no XML:** `5` skills auxiliares (Despair, Withering Presence, Grim Feast, Ghost Dance, Overwhelming Presence) · `2` jewels encaixadas · `5` flasks/charms · Anoint aplicado: **Tawhoa's Cultivation**.

---

### Mais Facil de Jogar — Witch / Infernalist (`Skeletal Arsonist`)

- **Por que venceu:** Venceu em **Facilidade de Jogo** (Ease 97.9/100) combinando gameplay à distância/limpa, mobilidade, folga de mana/spirit e sobrevivência consistente.
- **Motor de Dano (PoB2 `1.0`):** Hit médio `0` · Velocidade `0.00/s` · Crítico `0.0%` (`200%` multi) · **DPS efetivo `2690.3`** (fonte: `minion`).
- **Suportes ativos (5/5 validados pelo PoB2 e taticamente coerentes):** Feeding Frenzy II, Hulking Minions, Minion Mastery, Crazed Minions, Minion Instability.
- **Principais Nótaveis/Ascendência na árvore (`103` pts conectados):** Vile Mending (Minions have 20% increased maximum Life); Beidat's Will [Infernalist] (Reserves 33% of Life); Eldritch Will (Add 15% of maximum Energy Shield to your Stun Threshold); Relentless Fallen (3% increased Movement Speed); Enhanced Barrier (25% increased maximum Energy Shield); Entropic Incarnation (Minions have +13% to Chaos Resistance).
- **Arquitetura Defensiva:** Vida `2131` · ES `4925` · Armour `0` (DR Fís. `0%`) · Evasion `7` (`0%` evade) · Block `0%` · Regen `0/s` · Res `75/75/75/75` · Max Hit P/F/C/L/Ch: `7121/22686/22687/22687/15558`.
- **Anoint recomendado no Amuleto:** **Tawhoa's Cultivation** (Inveja Líquida + Medo Líquido Concentrado + Paranoia Líquida).
- **Runas / Soul Cores sugeridos:** Body Rune, Desert Rune, Glacial Rune.
- **Como jogar & Custo:** estilo invocador: deixe os lacaios atacarem enquanto posiciona e desvia. Custo estimado: **`131.5 Ex`**.
- **Antes vs Depois (vs corpus estudado):** DPS `1239. → 2690.` · EHP `7440. → 14370.` · MaxHit Fís `3744. → 7121.` · Suportes `5 → 5` · Custo `226.5 → 131.5 Ex`.
- **Loadout completo no XML:** `4` skills auxiliares (Pain Offering, Elemental Weakness, Grim Feast, Overwhelming Presence) · `2` jewels encaixadas · `5` flasks/charms · Anoint aplicado: **Fleshcrafting**.

---

### Melhor Preco (Custo-Beneficio) — Monk / Invoker (`Ice Strike`)

- **Por que venceu:** Venceu em **Melhor Preço** entregando 10886 DPS e 7673 EHP por **13.0 Ex** (dentro do teto configurado).
- **Motor de Dano (PoB2 `1.0`):** Hit médio `2693` · Velocidade `4.04/s` · Crítico `4.7%` (`220%` multi) · **DPS efetivo `10886.2`** (fonte: `player`).
- **Suportes ativos (5/5 validados pelo PoB2 e taticamente coerentes):** Concentrated Area, Close Combat II, Rage III, Elemental Focus, Impaling Blade III.
- **Principais Nótaveis/Ascendência na árvore (`103` pts conectados):** Storm Swell (Damage Penetrates 15% Cold Resistance); Storm Surge (Damage Penetrates 8% Cold Resistance); First Teachings of the Keeper (+5% to Fire Resistance); Lead me through Grace... [Invoker] (+1 to Spirit for every 8 Item Energy Shield on Equipped Body Armour); First Principle of the Hollow (20% increased Evasion Rating); Immaterial (50% increased Evasion Rating if Energy Shield Recharge has started in the past 2 seconds).
- **Arquitetura Defensiva:** Vida `1892` · ES `29` · Armour `0` (DR Fís. `33%`) · Evasion `4794` (`34%` evade) · Block `0%` · Regen `0/s` · Res `75/75/76/35` · Max Hit P/F/C/L/Ch: `2318/6861/6861/7115/2933`.
- **Anoint recomendado no Amuleto:** **Tawhoa's Cultivation** (Inveja Líquida + Medo Líquido Concentrado + Paranoia Líquida).
- **Runas / Soul Cores sugeridos:** Soul Core of Tacati, Greater Iron Rune, Desert Rune.
- **Como jogar & Custo:** híbrido ágil de médio/curto alcance. Custo estimado: **`13.0 Ex`**.
- **Antes vs Depois (vs corpus estudado):** DPS `4848. → 10886.` · EHP `10508. → 7673.` · MaxHit Fís `2641. → 2318.` · Suportes `5 → 5` · Custo `111.6 → 13.0 Ex`.
- **Loadout completo no XML:** `4` skills auxiliares (Elemental Weakness, Freezing Mark, Herald of Ice, Wind Dancer) · `0` jewels encaixadas · `4` flasks/charms.

---

### Melhor Geral — Warrior / Titan (`Sunder`)

- **Por que venceu:** Venceu em **Melhor Geral** pelo melhor equilíbrio normalizado entre DPS (36101), EHP (32829), facilidade (69.6) e eficiência por Exalted.
- **Motor de Dano (PoB2 `1.0`):** Hit médio `36101` · Velocidade `0.79/s` · Crítico `8.3%` (`256%` multi) · **DPS efetivo `36101.3`** (fonte: `player`).
- **Suportes ativos (5/5 validados pelo PoB2 e taticamente coerentes):** Concentrated Area, Cold Attunement, Brambleslam, Embitter, Dismember II.
- **Principais Nótaveis/Ascendência na árvore (`103` pts conectados):** Tawhoa's Cultivation (Regenerate 1% of maximum Life per second while you have a Totem); Colossal Shield (3% reduced Movement Speed); Vigilance (12% increased Block chance); Relentless (15% increased Armour); Unnatural Resilience (+3% to all Elemental Resistances); Mysterious Lineage [Titan] (15% more Maximum Life).
- **Arquitetura Defensiva:** Vida `2716` · ES `68` · Armour `15680` (DR Fís. `62%`) · Evasion `203` (`2%` evade) · Block `52%` · Regen `89/s` · Res `75/75/75/75` · Max Hit P/F/C/L/Ch: `3902/11453/11453/11453/11000`.
- **Anoint recomendado no Amuleto:** **Last Stand** (Paranoia Líquida + Medo Líquido Concentrado + Medo Líquido Concentrado).
- **Runas / Soul Cores sugeridos:** Body Rune, Desert Rune, Glacial Rune.
- **Como jogar & Custo:** híbrido ágil de médio/curto alcance. Custo estimado: **`279.6 Ex`**.
- **Antes vs Depois (vs corpus estudado):** DPS `13631. → 36101.` · EHP `11982. → 32829.` · MaxHit Fís `3877. → 3902.` · Suportes `5 → 5` · Custo `217.3 → 279.6 Ex`.
- **Descoberta do Grafo de Sinergias (`syn_giantsblood_block_slam`):** Combo Giant's Blood + The Vertex, Tribal Mask permite empunhar Two Hand Mace com Chernobog's Pillar, Blacksteel Tower Shield e converter Block em dano (Lay Siege + Block Shield).
- **Configs condicionais merecidas (PoB2):** `conditionBlockedRecently=true` (sem configs: `36101` DPS / `32829` EHP).
- **Loadout completo no XML:** `7` skills auxiliares (Elemental Weakness, Infernal Cry, Herald of Ice, Herald of Ash, Scavenged Plating, Overwhelming Presence, Attrition) · `2` jewels encaixadas · `5` flasks/charms · Anoint aplicado: **Last Stand**.

---

