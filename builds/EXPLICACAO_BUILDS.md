# Explicação Técnica das 6 Builds Campeãs — PoE 2 (`1_0`)

Gerado automaticamente pelo **Stockfish PoE 2 v10.0 (Nim puro + PoB2 v0.27.0 headless)** lendo o catálogo completo do jogo (`5443` nós, `587` skills, `657` suportes, `1609` bases, `519` uniques incl. `16` jewels e `19` flasks/charms, cobertura `poe.ninja` `507/507` + `12` PoB-only, `10906` mods em 12 categorias, `1909` anoints e `304` runas/soul cores).

### Melhor Base de Dano — Warrior / Smith of Kitava (`Hammer of the Gods`)

- **Por que venceu:** Venceu em **Base de Dano** por atingir o maior DPS real validado no PoB2 (383020 DPS) mantendo piso de sobrevivência e resistências elementais travadas em 75%.
- **Motor de Dano (PoB2 `1.0`):** Hit médio `383020` · Velocidade `0.80/s` · Crítico `12.9%` (`269%` multi) · **DPS efetivo `383020.4`** (fonte: `player`).
- **Suportes ativos (5/5 validados pelo PoB2 e taticamente coerentes):** Close Combat II, Cold Attunement, Elemental Armament II, Concentrated Area, Embitter.
- **Principais Nótaveis/Ascendência na árvore (`121` pts conectados):** Last Stand (25% increased Attack Damage if you have been Heavy Stunned Recently); Smash (20% increased Melee Damage); Molten Symbol [Smith of Kitava] (Body Armour grants 25% of Physical Damage from Hits taken as Fire Damage); Greatsword (+30% to Critical Damage Bonus with Two Handed Melee Weapons); Brutal (10% increased Stun Buildup); Guided Hand (The next Attack you use within 4 seconds after Heavy Stunning a Rare or Unique Enemy is Ancestrally Boosted).
- **Arquitetura Defensiva:** Vida `1733` · ES `93` · Armour `2759` (DR Fís. `28%`) · Evasion `203` (`2%` evade) · Block `45%` · Regen `0/s` · Res `75/79/79/75` · Max Hit P/F/C/L/Ch: `2563/6656/7743/7743/7383`.
- **Anoint recomendado no Amuleto:** **Heavy Weaponry** (Paranoia Líquida + Desgosto Líquido + Inveja Líquida).
- **Runas / Soul Cores sugeridos:** Body Rune, Desert Rune, Glacial Rune.
- **Como jogar & Custo:** híbrido ágil de médio/curto alcance. Custo estimado: **`3097.0 Ex`**.
- **Descoberta do Grafo de Sinergias (`imm_smith_maxres_hammer`):** Smith's Masterwork (Normal Body Armour) + Internal Layer (Crit Immune) + Heatproofing (Ailment Immune) + Molten Symbol (25% Phys->Fire) + Forged in Flame (Max Fire->All) + Dedication to Kitava/Flowing Metal + Giant's Blood/The Vertex + Chernobog + Hammer of the Gods.
- **Loadout completo no XML (v4):** `2` skills auxiliares (Elemental Weakness, Infernal Cry) · `2` jewels encaixadas · `5` flasks/charms · `4` `{rune}` aplicados · Anoint aplicado/recomendado: **Heavy Weaponry (42.71 Ex, poe.ninja)** · Weapon Set 2: `16/16` pts de troca (`1` armas swap) · `valid=true` `treeConnected=true`.

---

### Melhor Defesa — Witch / Lich (`Essence Drain`)

- **Por que venceu:** Venceu em **Defesa (Anti-One-Shot)** por maximizar o **Max Hit Físico (8630)** e elemental (30820) com EHP (18564) e resistências fechadas (diferente de `best_overall`, que equilibra DPS + Block/EHP).
- **Motor de Dano (PoB2 `1.0`):** Hit médio `3943` · Velocidade `1.70/s` · Crítico `0.0%` (`0%` multi) · **DPS efetivo `6703.4`** (fonte: `player`).
- **Suportes ativos (5/5 validados pelo PoB2 e taticamente coerentes):** Considered Casting, Controlled Destruction, Living Lightning II, Swift Affliction II, Elemental Focus.
- **Principais Nótaveis/Ascendência na árvore (`119` pts conectados):** Eldritch Will (Add 15% of maximum Energy Shield to your Stun Threshold); Vile Mending (Minions have 20% increased maximum Life); Enhanced Barrier (25% increased maximum Energy Shield); Rapid Recharge (12% increased Energy Shield Recharge Rate); Eldritch Empowerment [Lich] (Sacrificing Energy Shield does not interrupt Recharge); Dampening Shield (28% increased maximum Energy Shield).
- **Arquitetura Defensiva:** Vida `2579` · ES `5143` · Armour `0` (DR Fís. `0%`) · Evasion `8` (`0%` evade) · Block `0%` · Regen `45/s` · Res `75/75/75/75` · Max Hit P/F/C/L/Ch: `8630/30820/30820/30820/22417`.
- **Anoint recomendado no Amuleto:** **First Principle of the Hollow** (Paranoia Líquida + Desespero Líquido + Desgosto Líquido).
- **Runas / Soul Cores sugeridos:** Body Rune, Desert Rune, Glacial Rune.
- **Como jogar & Custo:** caster à distância: foque em posicionamento e área de efeito. Custo estimado: **`535.6 Ex`**.
- **Antes vs Depois (vs corpus estudado):** DPS `6842. → 6703.` · EHP `13223. → 18564.` · MaxHit Fís `6113. → 8630.` · Suportes `5 → 5` · Custo `200.6 → 535.6 Ex`.
- **Loadout completo no XML (v4):** `4` skills auxiliares (Despair, Withering Presence, Grim Feast, Ghost Dance) · `2` jewels encaixadas · `5` flasks/charms · `4` `{rune}` aplicados · Anoint aplicado/recomendado: **First Principle of the Hollow (114.69 Ex, poe.ninja)** · Weapon Set 2: `16/16` pts de troca (`2` armas swap) · `valid=true` `treeConnected=true`.

---

### Mais Facil de Jogar — Witch / Infernalist (`Skeletal Arsonist`)

- **Por que venceu:** Venceu em **Facilidade de Jogo** (Ease 97.9/100) combinando gameplay à distância/limpa, mobilidade, folga de mana/spirit e sobrevivência consistente.
- **Motor de Dano (PoB2 `1.0`):** Hit médio `0` · Velocidade `0.00/s` · Crítico `0.0%` (`200%` multi) · **DPS efetivo `3986.3`** (fonte: `minion`).
- **Suportes ativos (5/5 validados pelo PoB2 e taticamente coerentes):** Feeding Frenzy II, Concentrated Area, Minion Mastery, Crazed Minions, Minion Instability.
- **Principais Nótaveis/Ascendência na árvore (`119` pts conectados):** Vile Mending (Minions have 20% increased maximum Life); Beidat's Will [Infernalist] (Reserves 33% of Life); Eldritch Will (Add 15% of maximum Energy Shield to your Stun Threshold); Relentless Fallen (3% increased Movement Speed); Enhanced Barrier (25% increased maximum Energy Shield); Entropic Incarnation (Minions have +13% to Chaos Resistance).
- **Arquitetura Defensiva:** Vida `2132` · ES `4546` · Armour `0` (DR Fís. `0%`) · Evasion `7` (`0%` evade) · Block `0%` · Regen `0/s` · Res `75/75/75/75` · Max Hit P/F/C/L/Ch: `6697/21336/21338/21338/14804`.
- **Anoint recomendado no Amuleto:** **Immaterial** (Ira Líquida Diluída + Desgosto Líquido + Inveja Líquida).
- **Runas / Soul Cores sugeridos:** Body Rune, Desert Rune, Glacial Rune.
- **Como jogar & Custo:** estilo invocador: deixe os lacaios atacarem enquanto posiciona e desvia. Custo estimado: **`232.0 Ex`**.
- **Antes vs Depois (vs corpus estudado):** DPS `1239. → 3986.` · EHP `7440. → 13475.` · MaxHit Fís `3744. → 6697.` · Suportes `5 → 5` · Custo `226.5 → 232.0 Ex`.
- **Loadout completo no XML (v4):** `4` skills auxiliares (Pain Offering, Elemental Weakness, Grim Feast, Overwhelming Presence) · `2` jewels encaixadas · `5` flasks/charms · `4` `{rune}` aplicados · Anoint aplicado/recomendado: **Immaterial (34.33 Ex, poe.ninja)** · Weapon Set 2: `16/16` pts de troca (`2` armas swap) · `valid=true` `treeConnected=true`.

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
- **Loadout completo no XML (v4):** `3` skills auxiliares (Elemental Weakness, Freezing Mark, Herald of Ice) · `0` jewels encaixadas · `4` flasks/charms · `4` `{rune}` aplicados · Anoint aplicado/recomendado: **Insulated Treads (1.63 Ex, poe.ninja)** · Weapon Set 2: `16/16` pts de troca (`1` armas swap) · `valid=true` `treeConnected=true`.

---

### Melhor Geral — Witch / Infernalist (`Unearth`)

- **Por que venceu:** Venceu em **Melhor Geral** pelo melhor equilíbrio normalizado entre DPS (151899), EHP (8592), facilidade (100.0) e eficiência por Exalted.
- **Motor de Dano (PoB2 `1.0`):** Hit médio `1276` · Velocidade `1.41/s` · Crítico `15.0%` (`200%` multi) · **DPS efetivo `151898.5`** (fonte: `minion`).
- **Suportes ativos (5/5 validados pelo PoB2 e taticamente coerentes):** Feeding Frenzy II, Minion Pact II, Minion Mastery, Minion Splash II, Rapid Casting II.
- **Principais Nótaveis/Ascendência na árvore (`119` pts conectados):** Mentorship (Minions have 15% reduced Attack Speed); Deadly Swarm (Minions deal 15% increased Damage); Relentless Fallen (3% increased Movement Speed); Crystalline Flesh (Minions have +20% to all Elemental Resistances); Gravedigger (Minions Revive 15% faster); Necrotised Flesh (Minions have 40% increased maximum Life).
- **Arquitetura Defensiva:** Vida `2384` · ES `1345` · Armour `0` (DR Fís. `0%`) · Evasion `7` (`0%` evade) · Block `0%` · Regen `0/s` · Res `75/75/75/75` · Max Hit P/F/C/L/Ch: `4180/13318/13319/13319/12226`.
- **Anoint recomendado no Amuleto:** **Entropic Incarnation** (Sofrimento Líquido Concentrado + Sofrimento Líquido Concentrado + Inveja Líquida).
- **Runas / Soul Cores sugeridos:** Body Rune, Desert Rune, Glacial Rune.
- **Como jogar & Custo:** estilo invocador: deixe os lacaios atacarem enquanto posiciona e desvia. Custo estimado: **`1853.6 Ex`**.
- **Loadout completo no XML (v4):** `4` skills auxiliares (Pain Offering, Elemental Weakness, Grim Feast, Overwhelming Presence) · `1` jewels encaixadas · `5` flasks/charms · `4` `{rune}` aplicados · Anoint aplicado/recomendado: **Entropic Incarnation (1510.11 Ex, poe.ninja)** · Weapon Set 2: `16/16` pts de troca (`2` armas swap) · `valid=true` `treeConnected=true`.

---

### Invulneravel + Dano Maximo — Sorceress / Stormweaver (`Spark`)

- **Por que venceu:** Venceu em **Invulnerável + Dano Máximo** combinando imunidades/mitigação extrema (Block `43%` · ES `10966` · EHP `47837` · Res `75/75/75/100`) com o maior DPS possível (`6496` DPS).
- **Motor de Dano (PoB2 `1.0`):** Hit médio `2842` · Velocidade `2.29/s` · Crítico `0.0%` (`0%` multi) · **DPS efetivo `6496.4`** (fonte: `player`).
- **Suportes ativos (5/5 validados pelo PoB2 e taticamente coerentes):** Considered Casting, Controlled Destruction, Living Lightning II, Coursing Current, Elemental Discharge.
- **Principais Nótaveis/Ascendência na árvore (`119` pts conectados):** Shimmering (10% faster start of Energy Shield Recharge); Dreamcatcher (25% increased Spell Damage while on Full Energy Shield); Rapid Recharge (12% increased Energy Shield Recharge Rate); Convalescence (10% reduced Energy Shield Recharge Rate); Dampening Shield (28% increased maximum Energy Shield); Immaterial (50% increased Evasion Rating if Energy Shield Recharge has started in the past 2 seconds).
- **Arquitetura Defensiva:** Vida `1` · ES `10966` · Armour `600` (DR Fís. `6%`) · Evasion `63` (`1%` evade) · Block `43%` · Regen `0/s` · Res `75/75/75/100` · Max Hit P/F/C/L/Ch: `11029/39177/39177/39177/0`.
- **Anoint recomendado no Amuleto:** **Voll's Protection** (Isolamento Líquido Concentrado + Paranoia Líquida + Desespero Líquido).
- **Runas / Soul Cores sugeridos:** Body Rune, Desert Rune, Glacial Rune.
- **Como jogar & Custo:** caster à distância: foque em posicionamento e área de efeito. Custo estimado: **`2897.3 Ex`**.
- **Antes vs Depois (vs corpus estudado):** DPS `3261. → 6496.` · EHP `9545. → 47837.` · MaxHit Fís `4445. → 11029.` · Suportes `5 → 5` · Custo `200.6 → 2897.3 Ex`.
- **Descoberta do Grafo de Sinergias (`syn_stormweaver_archmage_es`):** Stormweaver com Arcane Surge / Elemental Storm / choque duplo + Chaos Inoculation (Life=1, ChaosRes=100%) + Pure ES.
- **Loadout completo no XML (v4):** `4` skills auxiliares (Elemental Weakness, Frost Bomb, Grim Feast, Overwhelming Presence) · `1` jewels encaixadas · `5` flasks/charms · `4` `{rune}` aplicados · Anoint aplicado/recomendado: **Voll's Protection (2558.10 Ex, poe.ninja)** · Weapon Set 2: `16/16` pts de troca (`2` armas swap) · `valid=true` `treeConnected=true`.

---

