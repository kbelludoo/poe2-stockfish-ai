# Explicação Técnica das 5 Builds Campeãs — PoE 2 (`1_0`)

Gerado automaticamente pelo **Stockfish PoE 2 v4 (Nim puro + PoB2 headless)** usando dados reais da árvore `1_0`, `586` skills, `657` suportes, `404` uniques, `1909` receitas de anoint e `304` runas/soul cores.

### Melhor Base de Dano — Huntress / Ritualist (`Shadow Illusion`)

- **Por que venceu:** Venceu em **Base de Dano** por atingir o maior DPS real validado no PoB2 (228130 DPS) mantendo piso de sobrevivência e resistências elementais travadas em 75%.
- **Motor de Dano (PoB2 `1.0`):** Hit médio `147142` · Velocidade `1.55/s` · Crítico `9.0%` (`408%` multi) · **DPS efetivo `228129.6`** (fonte: `player`).
- **Suportes ativos (5/5 validados pelo PoB2 e taticamente coerentes):** Cold Attunement, Elemental Armament II, Sevira's Devotion, Static Shocks, Embitter.
- **Principais Nótaveis/Ascendência na árvore (`108` pts conectados):** Last Stand (25% increased Attack Damage if you have been Heavy Stunned Recently); Heavy Weaponry (15% increased Melee Damage); Rapier (30% increased Critical Damage Bonus with One Handed Melee Weapons); Greatsword (+30% to Critical Damage Bonus with Two Handed Melee Weapons); Battle Dance (35% increased Attack Damage while moving); Cruel Methods (Break 40% increased Armour).
- **Arquitetura Defensiva:** Vida `2354` · ES `124` · Armour `1330` (DR Fís. `12%`) · Evasion `0` (`0%` evade) · Block `34%` · Regen `0/s` · Res `75/75/75/75` · Max Hit P/F/C/L/Ch: `2604/8850/8850/8850/9664`.
- **Anoint recomendado no Amuleto:** **Chakra of Elements** (Ganância Líquida Diluída + Sofrimento Líquido Concentrado + Ganância Líquida Diluída).
- **Runas / Soul Cores sugeridos:** Body Rune, Desert Rune, Glacial Rune.
- **Como jogar & Custo:** híbrido ágil de médio/curto alcance. Custo estimado: **`346.5 Ex`**.
- **Antes vs Depois (vs corpus estudado):** DPS `66316. → 228130.` · EHP `7814. → 8719.` · MaxHit Fís `2626. → 2604.` · Suportes `5 → 5` · Custo `101.4 → 346.5 Ex`.
- **Descoberta do Grafo de Sinergias (`syn_giantsblood_shadow_ritualist`):** Grafo detectou Giant's Blood <-> The Vertex, Tribal Mask (zera STR triplicada), Chernobog's Pillar, Blacksteel Tower Shield + Lay Siege (escala Block em dano), e sub-skill #3 de Shadow Illusion (mult Lv20 = 12.68x).
- **Configs condicionais merecidas (PoB2):** `conditionEnemyShocked=true, conditionEnemyBlinded=true` (sem configs: `183221` DPS / `8719` EHP · delta `+24.5%` DPS / `+0.0%` EHP).
- **Loadout completo no XML (v4):** `8` skills auxiliares (Elemental Weakness, Freezing Mark, Infernal Cry, Herald of Ice, Herald of Ash, Scavenged Plating, Overwhelming Presence, Attrition) · `3` jewels encaixadas · `5` flasks/charms · `2` `{rune}` aplicados · Anoint aplicado/recomendado: **Chakra of Elements (80.00 Ex)** · Weapon Set 2: `5/5` pts de troca (`1` armas swap) · `valid=true` `treeConnected=true`.

---

### Melhor Defesa — Witch / Lich (`Essence Drain`)

- **Por que venceu:** Venceu em **Defesa (Anti-One-Shot)** por maximizar o **Max Hit Físico (8919)** e elemental (31854) com EHP (19055) e resistências fechadas (diferente de `best_overall`, que equilibra DPS + Block/EHP).
- **Motor de Dano (PoB2 `1.0`):** Hit médio `3943` · Velocidade `1.70/s` · Crítico `0.0%` (`0%` multi) · **DPS efetivo `6703.4`** (fonte: `player`).
- **Suportes ativos (5/5 validados pelo PoB2 e taticamente coerentes):** Considered Casting, Controlled Destruction, Living Lightning II, Swift Affliction II, Elemental Focus.
- **Principais Nótaveis/Ascendência na árvore (`119` pts conectados):** Eldritch Will (Add 15% of maximum Energy Shield to your Stun Threshold); Vile Mending (Minions have 20% increased maximum Life); Enhanced Barrier (25% increased maximum Energy Shield); Rapid Recharge (12% increased Energy Shield Recharge Rate); Eldritch Empowerment [Lich] (Sacrificing Energy Shield does not interrupt Recharge); Dampening Shield (28% increased maximum Energy Shield).
- **Arquitetura Defensiva:** Vida `2605` · ES `5367` · Armour `0` (DR Fís. `0%`) · Evasion `7` (`0%` evade) · Block `0%` · Regen `45/s` · Res `75/75/75/75` · Max Hit P/F/C/L/Ch: `8919/31854/31854/31854/23048`.
- **Anoint recomendado no Amuleto:** **Fleshcrafting** (Isolamento Líquido Concentrado + Ganância Líquida Diluída + Medo Líquido Concentrado).
- **Runas / Soul Cores sugeridos:** Body Rune, Desert Rune, Glacial Rune.
- **Como jogar & Custo:** caster à distância: foque em posicionamento e área de efeito. Custo estimado: **`398.7 Ex`**.
- **Antes vs Depois (vs corpus estudado):** DPS `6842. → 6703.` · EHP `13223. → 19055.` · MaxHit Fís `6113. → 8919.` · Suportes `5 → 5` · Custo `200.6 → 398.7 Ex`.
- **Configs condicionais merecidas (PoB2):** `multiplierWitheredStackCount=10` (sem configs: `6703` DPS / `19055` EHP · delta `+0.0%` DPS / `+0.0%` EHP).
- **Loadout completo no XML (v4):** `5` skills auxiliares (Despair, Withering Presence, Grim Feast, Ghost Dance, Overwhelming Presence) · `2` jewels encaixadas · `5` flasks/charms · `4` `{rune}` aplicados · Anoint aplicado/recomendado: **Fleshcrafting (80.00 Ex)** · Weapon Set 2: `16/16` pts de troca (`2` armas swap) · `valid=true` `treeConnected=true`.

---

### Mais Facil de Jogar — Witch / Infernalist (`Skeletal Arsonist`)

- **Por que venceu:** Venceu em **Facilidade de Jogo** (Ease 99.2/100) combinando gameplay à distância/limpa, mobilidade, folga de mana/spirit e sobrevivência consistente.
- **Motor de Dano (PoB2 `1.0`):** Hit médio `0` · Velocidade `0.00/s` · Crítico `0.0%` (`200%` multi) · **DPS efetivo `3986.3`** (fonte: `minion`).
- **Suportes ativos (5/5 validados pelo PoB2 e taticamente coerentes):** Feeding Frenzy II, Concentrated Area, Minion Mastery, Crazed Minions, Minion Instability.
- **Principais Nótaveis/Ascendência na árvore (`119` pts conectados):** Vile Mending (Minions have 20% increased maximum Life); Beidat's Will [Infernalist] (Reserves 33% of Life); Eldritch Will (Add 15% of maximum Energy Shield to your Stun Threshold); Relentless Fallen (3% increased Movement Speed); Enhanced Barrier (25% increased maximum Energy Shield); Entropic Incarnation (Minions have +13% to Chaos Resistance).
- **Arquitetura Defensiva:** Vida `2252` · ES `4550` · Armour `0` (DR Fís. `0%`) · Evasion `7` (`0%` evade) · Block `0%` · Regen `0/s` · Res `75/75/75/75` · Max Hit P/F/C/L/Ch: `6792/21636/21637/21637/15132`.
- **Anoint recomendado no Amuleto:** **Among the Hordes** (Sofrimento Líquido Concentrado + Ganância Líquida Diluída + Sofrimento Líquido Concentrado).
- **Runas / Soul Cores sugeridos:** Body Rune, Desert Rune, Glacial Rune.
- **Como jogar & Custo:** estilo invocador: deixe os lacaios atacarem enquanto posiciona e desvia. Custo estimado: **`216.5 Ex`**.
- **Antes vs Depois (vs corpus estudado):** DPS `1239. → 3986.` · EHP `7440. → 13674.` · MaxHit Fís `3744. → 6792.` · Suportes `5 → 5` · Custo `226.5 → 216.5 Ex`.
- **Loadout completo no XML (v4):** `4` skills auxiliares (Pain Offering, Elemental Weakness, Grim Feast, Overwhelming Presence) · `2` jewels encaixadas · `5` flasks/charms · `4` `{rune}` aplicados · Anoint aplicado/recomendado: **Among the Hordes (80.00 Ex)** · Weapon Set 2: `16/16` pts de troca (`2` armas swap) · `valid=true` `treeConnected=true`.

---

### Melhor Preco (Custo-Beneficio) — Monk / Invoker (`Ice Strike`)

- **Por que venceu:** Venceu em **Melhor Preço** entregando 11075 DPS e 8150 EHP por **15.7 Ex** (dentro do teto configurado).
- **Motor de Dano (PoB2 `1.0`):** Hit médio `2740` · Velocidade `4.04/s` · Crítico `4.7%` (`220%` multi) · **DPS efetivo `11075.4`** (fonte: `player`).
- **Suportes ativos (5/5 validados pelo PoB2 e taticamente coerentes):** Concentrated Area, Rage III, Close Combat II, Dismember II, Impaling Blade III.
- **Principais Nótaveis/Ascendência na árvore (`109` pts conectados):** Storm Swell (Damage Penetrates 15% Cold Resistance); Storm Surge (Damage Penetrates 8% Cold Resistance); First Teachings of the Keeper (+5% to Fire Resistance); Lead me through Grace... [Invoker] (+1 to Spirit for every 8 Item Energy Shield on Equipped Body Armour); First Principle of the Hollow (20% increased Evasion Rating); Immaterial (50% increased Evasion Rating if Energy Shield Recharge has started in the past 2 seconds).
- **Arquitetura Defensiva:** Vida `1918` · ES `29` · Armour `0` (DR Fís. `35%`) · Evasion `5156` (`36%` evade) · Block `0%` · Regen `0/s` · Res `75/75/76/35` · Max Hit P/F/C/L/Ch: `2370/6954/6954/7211/2973`.
- **Anoint recomendado no Amuleto:** **Insulated Treads** (Ira Líquida Diluída + Ira Líquida Diluída + Ira Líquida Diluída).
- **Runas / Soul Cores sugeridos:** Soul Core of Tacati, Greater Iron Rune, Desert Rune.
- **Como jogar & Custo:** híbrido ágil de médio/curto alcance. Custo estimado: **`15.7 Ex`**.
- **Antes vs Depois (vs corpus estudado):** DPS `4848. → 11075.` · EHP `10508. → 8150.` · MaxHit Fís `2641. → 2370.` · Suportes `5 → 5` · Custo `111.6 → 15.7 Ex`.
- **Configs condicionais merecidas (PoB2):** `multiplierRage=25` (sem configs: `8795` DPS / `8150` EHP · delta `+25.9%` DPS / `+0.0%` EHP).
- **Loadout completo no XML (v4):** `4` skills auxiliares (Elemental Weakness, Freezing Mark, Herald of Ice, Wind Dancer) · `0` jewels encaixadas · `4` flasks/charms · `4` `{rune}` aplicados · Anoint aplicado/recomendado: **Insulated Treads (1.66 Ex)** · Weapon Set 2: `6/6` pts de troca (`1` armas swap) · `valid=true` `treeConnected=true`.

---

### Melhor Geral — Warrior / Titan (`Sunder`)

- **Por que venceu:** Venceu em **Melhor Geral** pelo melhor equilíbrio normalizado entre DPS (38593), EHP (34587), facilidade (69.6) e eficiência por Exalted.
- **Motor de Dano (PoB2 `1.0`):** Hit médio `38593` · Velocidade `0.79/s` · Crítico `8.3%` (`256%` multi) · **DPS efetivo `38593.0`** (fonte: `player`).
- **Suportes ativos (5/5 validados pelo PoB2 e taticamente coerentes):** Concentrated Area, Close Combat II, Brambleslam, Embitter, Dismember II.
- **Principais Nótaveis/Ascendência na árvore (`104` pts conectados):** Tawhoa's Cultivation (Regenerate 1% of maximum Life per second while you have a Totem); Colossal Shield (3% reduced Movement Speed); Vigilance (12% increased Block chance); Relentless (15% increased Armour); Unnatural Resilience (+3% to all Elemental Resistances); Mysterious Lineage [Titan] (15% more Maximum Life).
- **Arquitetura Defensiva:** Vida `2716` · ES `68` · Armour `15680` (DR Fís. `62%`) · Evasion `203` (`2%` evade) · Block `52%` · Regen `89/s` · Res `75/75/75/75` · Max Hit P/F/C/L/Ch: `3902/11631/11631/11631/11000`.
- **Anoint recomendado no Amuleto:** **Voll's Protection** (Isolamento Líquido Concentrado + Paranoia Líquida + Desespero Líquido).
- **Runas / Soul Cores sugeridos:** Body Rune, Desert Rune, Glacial Rune.
- **Como jogar & Custo:** híbrido ágil de médio/curto alcance. Custo estimado: **`367.6 Ex`**.
- **Antes vs Depois (vs corpus estudado):** DPS `13631. → 38593.` · EHP `11982. → 34587.` · MaxHit Fís `3877. → 3902.` · Suportes `5 → 5` · Custo `217.3 → 367.6 Ex`.
- **Descoberta do Grafo de Sinergias (`syn_giantsblood_block_slam`):** Combo Giant's Blood + The Vertex, Tribal Mask permite empunhar Two Hand Mace com Chernobog's Pillar, Blacksteel Tower Shield e converter Block em dano (Lay Siege + Block Shield).
- **Loadout completo no XML (v4):** `7` skills auxiliares (Elemental Weakness, Infernal Cry, Herald of Ice, Herald of Ash, Scavenged Plating, Overwhelming Presence, Attrition) · `2` jewels encaixadas · `5` flasks/charms · `4` `{rune}` aplicados · Anoint aplicado/recomendado: **Voll's Protection (80.00 Ex)** · Weapon Set 2: `1/1` pts de troca (`1` armas swap) · `valid=true` `treeConnected=true`.

---

