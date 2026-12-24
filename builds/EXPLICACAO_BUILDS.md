# Explicação Técnica das 6 Builds Campeãs — PoE 2 (`1_0`)

Gerado automaticamente pelo **Stockfish PoE 2 v9.0 (Nim puro + PoB2 v0.27.0 headless)** lendo o catálogo completo do jogo (`5443` nós, `587` skills, `657` suportes, `1609` bases, `519` uniques incl. `16` jewels e `19` flasks/charms, cobertura `poe.ninja` `507/507` + `12` PoB-only, `10906` mods em 12 categorias, `1909` anoints e `304` runas/soul cores).

### Melhor Base de Dano — Witch / Infernalist (`Wardbound Minions`)

- **Por que venceu:** Venceu em **Base de Dano** por atingir o maior DPS real validado no PoB2 (679245 DPS) mantendo piso de sobrevivência e resistências elementais travadas em 75%.
- **Motor de Dano (PoB2 `1.0`):** Hit médio `0` · Velocidade `1.79/s` · Crítico `0.0%` (`200%` multi) · **DPS efetivo `679245.0`** (fonte: `minion`).
- **Suportes ativos (5/5 validados pelo PoB2 e taticamente coerentes):** Feeding Frenzy II, Rapid Casting II, Minion Mastery, Minion Instability, Concentrated Area.
- **Principais Nótaveis/Ascendência na árvore (`119` pts conectados):** Mentorship (Minions have 15% reduced Attack Speed); Deadly Swarm (Minions deal 15% increased Damage); Relentless Fallen (3% increased Movement Speed); Empowering Remains (40% increased Spell Damage if a Minion has been killed Recently); Emboldening Lead (Minions deal 30% increased Damage if you've Hit Recently); At your Command (Minions deal 10% increased Damage with Command Skills for each different type of Persistent Minion in your Presence).
- **Arquitetura Defensiva:** Vida `2384` · ES `1345` · Armour `0` (DR Fís. `0%`) · Evasion `7` (`0%` evade) · Block `0%` · Regen `0/s` · Res `75/75/75/75` · Max Hit P/F/C/L/Ch: `4180/13318/13319/13319/12226`.
- **Anoint recomendado no Amuleto:** **Bringer of Order** (Inveja Líquida + Medo Líquido Concentrado + Desgosto Líquido).
- **Runas / Soul Cores sugeridos:** Body Rune, Desert Rune, Glacial Rune.
- **Como jogar & Custo:** estilo invocador: deixe os lacaios atacarem enquanto posiciona e desvia. Custo estimado: **`630.2 Ex`**.
- **Loadout completo no XML (v4):** `4` skills auxiliares (Pain Offering, Elemental Weakness, Grim Feast, Overwhelming Presence) · `1` jewels encaixadas · `5` flasks/charms · `4` `{rune}` aplicados · Anoint aplicado/recomendado: **Bringer of Order (286.68 Ex, poe.ninja)** · Weapon Set 2: `16/16` pts de troca (`2` armas swap) · `valid=true` `treeConnected=true`.

---

### Melhor Defesa — Witch / Lich (`Essence Drain`)

- **Por que venceu:** Venceu em **Defesa (Anti-One-Shot)** por maximizar o **Max Hit Físico (8989)** e elemental (30820) com EHP (18820) e resistências fechadas (diferente de `best_overall`, que equilibra DPS + Block/EHP).
- **Motor de Dano (PoB2 `1.0`):** Hit médio `3943` · Velocidade `1.70/s` · Crítico `0.0%` (`0%` multi) · **DPS efetivo `6703.4`** (fonte: `player`).
- **Suportes ativos (5/5 validados pelo PoB2 e taticamente coerentes):** Considered Casting, Controlled Destruction, Living Lightning II, Swift Affliction II, Elemental Focus.
- **Principais Nótaveis/Ascendência na árvore (`119` pts conectados):** Eldritch Will (Add 15% of maximum Energy Shield to your Stun Threshold); Vile Mending (Minions have 20% increased maximum Life); Enhanced Barrier (25% increased maximum Energy Shield); Rapid Recharge (12% increased Energy Shield Recharge Rate); Eldritch Empowerment [Lich] (Sacrificing Energy Shield does not interrupt Recharge); Dampening Shield (28% increased maximum Energy Shield).
- **Arquitetura Defensiva:** Vida `2579` · ES `5143` · Armour `0` (DR Fís. `4%`) · Evasion `8` (`0%` evade) · Block `0%` · Regen `45/s` · Res `75/75/75/75` · Max Hit P/F/C/L/Ch: `8989/30820/30820/30820/22417`.
- **Anoint recomendado no Amuleto:** **First Principle of the Hollow** (Paranoia Líquida + Desespero Líquido + Desgosto Líquido).
- **Runas / Soul Cores sugeridos:** Body Rune, Desert Rune, Glacial Rune.
- **Como jogar & Custo:** caster à distância: foque em posicionamento e área de efeito. Custo estimado: **`535.6 Ex`**.
- **Antes vs Depois (vs corpus estudado):** DPS `6842. → 6703.` · EHP `13223. → 18820.` · MaxHit Fís `6113. → 8989.` · Suportes `5 → 5` · Custo `200.6 → 535.6 Ex`.
- **Loadout completo no XML (v4):** `4` skills auxiliares (Despair, Withering Presence, Grim Feast, Ghost Dance) · `2` jewels encaixadas · `5` flasks/charms · `4` `{rune}` aplicados · Anoint aplicado/recomendado: **First Principle of the Hollow (114.69 Ex, poe.ninja)** · Weapon Set 2: `16/16` pts de troca (`2` armas swap) · `valid=true` `treeConnected=true`.

---

### Mais Facil de Jogar — Witch / Infernalist (`Skeletal Arsonist`)

- **Por que venceu:** Venceu em **Facilidade de Jogo** (Ease 100.0/100) combinando gameplay à distância/limpa, mobilidade, folga de mana/spirit e sobrevivência consistente.
- **Motor de Dano (PoB2 `1.0`):** Hit médio `0` · Velocidade `0.00/s` · Crítico `0.0%` (`200%` multi) · **DPS efetivo `2961.6`** (fonte: `minion`).
- **Suportes ativos (5/5 validados pelo PoB2 e taticamente coerentes):** Feeding Frenzy II, Hulking Minions, Minion Mastery, Crazed Minions, Minion Instability.
- **Principais Nótaveis/Ascendência na árvore (`119` pts conectados):** Vile Mending (Minions have 20% increased maximum Life); Beidat's Will [Infernalist] (Reserves 33% of Life); Eldritch Will (Add 15% of maximum Energy Shield to your Stun Threshold); Relentless Fallen (3% increased Movement Speed); Enhanced Barrier (25% increased maximum Energy Shield); Entropic Incarnation (Minions have +13% to Chaos Resistance).
- **Arquitetura Defensiva:** Vida `2007` · ES `3300` · Armour `0` (DR Fís. `0%`) · Evasion `252` (`3%` evade) · Block `0%` · Regen `0/s` · Res `75/75/75/75` · Max Hit P/F/C/L/Ch: `5205/16586/16587/16587/11976`.
- **Anoint recomendado no Amuleto:** **Immaterial** (Ira Líquida Diluída + Desgosto Líquido + Inveja Líquida).
- **Runas / Soul Cores sugeridos:** Body Rune, Desert Rune, Glacial Rune.
- **Como jogar & Custo:** estilo invocador: deixe os lacaios atacarem enquanto posiciona e desvia. Custo estimado: **`212.1 Ex`**.
- **Antes vs Depois (vs corpus estudado):** DPS `1239. → 2962.` · EHP `7440. → 10880.` · MaxHit Fís `3744. → 5205.` · Suportes `5 → 5` · Custo `226.5 → 212.1 Ex`.
- **Configs condicionais merecidas (PoB2):** `conditionSprinting=true` (sem configs: `2962` DPS / `10767` EHP · delta `+0.0%` DPS / `+1.1%` EHP).
- **Loadout completo no XML (v4):** `4` skills auxiliares (Pain Offering, Elemental Weakness, Grim Feast, Overwhelming Presence) · `2` jewels encaixadas · `5` flasks/charms · `2` `{rune}` aplicados · Anoint aplicado/recomendado: **Immaterial (34.33 Ex, poe.ninja)** · Weapon Set 2: `16/16` pts de troca (`2` armas swap) · `valid=true` `treeConnected=true`.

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

### Melhor Geral — Warrior / Titan (`Maul`)

- **Por que venceu:** Venceu em **Melhor Geral** pelo melhor equilíbrio normalizado entre DPS (187317), EHP (10528), facilidade (78.0) e eficiência por Exalted.
- **Motor de Dano (PoB2 `1.0`):** Hit médio `102634` · Velocidade `1.77/s` · Crítico `11.5%` (`340%` multi) · **DPS efetivo `187316.8`** (fonte: `player`).
- **Suportes ativos (5/5 validados pelo PoB2 e taticamente coerentes):** Concentrated Area, Rageforged II, Rage III, Impaling Blade III, Close Combat II.
- **Principais Nótaveis/Ascendência na árvore (`119` pts conectados):** Smash (20% increased Melee Damage); Greatest Defence (4% increased Attack Damage per 75 Item Armour and Evasion on Equipped Shield); Overwhelming Strike (25% increased Critical Damage Bonus for Attack Damage); Made to Last (30% increased Armour); Honourless (25% increased Armour if you've Hit an Enemy with a Melee Attack Recently); Crushing Verdict (5% reduced Attack Speed).
- **Arquitetura Defensiva:** Vida `2586` · ES `0` · Armour `7526` (DR Fís. `43%`) · Evasion `7` (`0%` evade) · Block `21%` · Regen `15/s` · Res `75/75/75/75` · Max Hit P/F/C/L/Ch: `3197/9456/9456/9456/10344`.
- **Anoint recomendado no Amuleto:** **Left Hand of Darkness** (Isolamento Líquido Concentrado + Sofrimento Líquido Concentrado + Inveja Líquida).
- **Runas / Soul Cores sugeridos:** Greater Iron Rune, Desert Rune, Glacial Rune.
- **Como jogar & Custo:** combate corpo a corpo de alto impacto exigindo leitura de telegraphs. Custo estimado: **`3520.3 Ex`**.
- **Configs condicionais merecidas (PoB2):** `multiplierRage=25, conditionSprinting=true` (sem configs: `109476` DPS / `9345` EHP · delta `+71.1%` DPS / `+12.7%` EHP).
- **Loadout completo no XML (v4):** `5` skills auxiliares (Elemental Weakness, Infernal Cry, Herald of Ice, Herald of Ash, Scavenged Plating) · `2` jewels encaixadas · `5` flasks/charms · `4` `{rune}` aplicados · Anoint aplicado/recomendado: **Left Hand of Darkness (3228.73 Ex, poe.ninja)** · Weapon Set 2: `16/16` pts de troca (`1` armas swap) · `valid=true` `treeConnected=true`.

---

### Invulneravel + Dano Maximo — Sorceress / Stormweaver (`Spark`)

- **Por que venceu:** Venceu em **Invulnerável + Dano Máximo** combinando imunidades/mitigação extrema (Block `50%` · ES `11038` · EHP `55651` · Res `75/75/75/100`) com o maior DPS possível (`4463` DPS).
- **Motor de Dano (PoB2 `1.0`):** Hit médio `1965` · Velocidade `2.27/s` · Crítico `0.0%` (`0%` multi) · **DPS efetivo `4462.7`** (fonte: `player`).
- **Suportes ativos (5/5 validados pelo PoB2 e taticamente coerentes):** Elemental Focus, Controlled Destruction, Living Lightning II, Swift Affliction II, Coursing Current.
- **Principais Nótaveis/Ascendência na árvore (`119` pts conectados):** Shimmering (10% faster start of Energy Shield Recharge); Dreamcatcher (25% increased Spell Damage while on Full Energy Shield); Rapid Recharge (12% increased Energy Shield Recharge Rate); Convalescence (10% reduced Energy Shield Recharge Rate); Dampening Shield (28% increased maximum Energy Shield); Immaterial (50% increased Evasion Rating if Energy Shield Recharge has started in the past 2 seconds).
- **Arquitetura Defensiva:** Vida `1` · ES `11038` · Armour `600` (DR Fís. `10%`) · Evasion `63` (`1%` evade) · Block `50%` · Regen `0/s` · Res `75/75/75/100` · Max Hit P/F/C/L/Ch: `11564/39426/39426/39426/0`.
- **Anoint recomendado no Amuleto:** **Eldritch Will** (Isolamento Líquido Concentrado + Culpa Líquida Diluída + Isolamento Líquido Concentrado).
- **Runas / Soul Cores sugeridos:** Body Rune, Desert Rune, Glacial Rune.
- **Como jogar & Custo:** caster à distância: foque em posicionamento e área de efeito. Custo estimado: **`5280.7 Ex`**.
- **Antes vs Depois (vs corpus estudado):** DPS `3261. → 4463.` · EHP `9545. → 55651.` · MaxHit Fís `4445. → 11564.` · Suportes `5 → 5` · Custo `200.6 → 5280.7 Ex`.
- **Descoberta do Grafo de Sinergias (`syn_stormweaver_archmage_es`):** Stormweaver com Arcane Surge / Elemental Storm / choque duplo + Chaos Inoculation (Life=1, ChaosRes=100%) + Pure ES.
- **Configs condicionais merecidas (PoB2):** `conditionSprinting=true` (sem configs: `4207` DPS / `46376` EHP · delta `+6.1%` DPS / `+20.0%` EHP).
- **Loadout completo no XML (v4):** `4` skills auxiliares (Elemental Weakness, Frost Bomb, Grim Feast, Overwhelming Presence) · `1` jewels encaixadas · `5` flasks/charms · `4` `{rune}` aplicados · Anoint aplicado/recomendado: **Eldritch Will (4941.51 Ex, poe.ninja)** · Weapon Set 2: `16/16` pts de troca (`2` armas swap) · `valid=true` `treeConnected=true`.

---

