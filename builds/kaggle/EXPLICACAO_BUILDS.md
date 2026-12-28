# Explicação Técnica das 6 Builds Campeãs — PoE 2 (`1_0`)

Gerado automaticamente pelo **Stockfish PoE 2 v10.0 (Nim puro + PoB2 v0.27.0 headless)** lendo o catálogo completo do jogo (`5459` nós, `588` skills, `658` suportes, `1618` bases, `496` uniques incl. `16` jewels e `19` flasks/charms, cobertura `poe.ninja` `12/507` + `484` PoB-only, `10951` mods em 12 categorias, `1909` anoints e `304` runas/soul cores).

### Melhor Base de Dano — Warrior / Titan (`Maul`)

- **Por que venceu:** Venceu em **Base de Dano** por atingir o maior DPS real validado no PoB2 (248190 DPS) mantendo piso de sobrevivência e resistências elementais travadas em 75%.
- **Motor de Dano (PoB2 `1.0`):** Hit médio `136116` · Velocidade `1.77/s` · Crítico `16.5%` (`340%` multi) · **DPS efetivo `248190.2`** (fonte: `player`).
- **Suportes ativos (5/5 validados pelo PoB2 e taticamente coerentes):** Concentrated Area, Rageforged II, Rage III, Heft, Close Combat II.
- **Principais Nótaveis/Ascendência na árvore (`119` pts conectados):** Smash (20% increased Melee Damage); Overwhelming Strike (25% increased Critical Damage Bonus for Attack Damage); Crushing Verdict (5% reduced Attack Speed); Singular Purpose (5% reduced Attack Speed); Greatest Defence (4% increased Attack Damage per 75 Item Armour and Evasion on Equipped Shield); Made to Last (30% increased Armour).
- **Arquitetura Defensiva:** Vida `2727` · ES `0` · Armour `8024` (DR Fís. `45%`) · Evasion `7` (`0%` evade) · Block `0%` · Regen `16/s` · Res `75/75/75/75` · Max Hit P/F/C/L/Ch: `3375/9974/9974/9974/10908`.
- **Anoint recomendado no Amuleto:** **Left Hand of Darkness** (Isolamento Líquido Concentrado + Sofrimento Líquido Concentrado + Inveja Líquida).
- **Runas / Soul Cores sugeridos:** Greater Iron Rune, Desert Rune, Glacial Rune.
- **Como jogar & Custo:** combate corpo a corpo de alto impacto exigindo leitura de telegraphs. Custo estimado: **`328.4 Ex`**.
- **Configs condicionais merecidas (PoB2):** `multiplierRage=25` (sem configs: `145333` DPS / `8942` EHP · delta `+70.8%` DPS / `+0.0%` EHP).
- **Loadout completo no XML (v4):** `5` skills auxiliares (Elemental Weakness, Infernal Cry, Herald of Ice, Herald of Ash, Scavenged Plating) · `2` jewels encaixadas · `5` flasks/charms · `4` `{rune}` aplicados · Anoint aplicado/recomendado: **Left Hand of Darkness (7.50 Ex, fallback)** · Weapon Set 2: `16/16` pts de troca (`1` armas swap) · `valid=true` `treeConnected=true`.

---

### Melhor Defesa — Sorceress / Disciple of Varashta (`Spark`)

- **Por que venceu:** Venceu em **Defesa (Anti-One-Shot)** por maximizar o **Max Hit Físico (14759)** e elemental (49882) com EHP (47093) e resistências fechadas (diferente de `best_overall`, que equilibra DPS + Block/EHP).
- **Motor de Dano (PoB2 `1.0`):** Hit médio `1698` · Velocidade `1.74/s` · Crítico `0.0%` (`0%` multi) · **DPS efetivo `5648.4`** (fonte: `player`).
- **Suportes ativos (5/5 validados pelo PoB2 e taticamente coerentes):** Considered Casting, Controlled Destruction, Living Lightning II, Swift Affliction II, Coursing Current.
- **Principais Nótaveis/Ascendência na árvore (`119` pts conectados):** The Fourth Teaching [Disciple of Varashta] (40% more Energy Shield Recharge Rate while on Low Energy Shield); Rapid Recharge (12% increased Energy Shield Recharge Rate); Convalescence (10% reduced Energy Shield Recharge Rate); Shimmering (10% faster start of Energy Shield Recharge); Dampening Shield (28% increased maximum Energy Shield); Immaterial (50% increased Evasion Rating if Energy Shield Recharge has started in the past 2 seconds).
- **Arquitetura Defensiva:** Vida `1` · ES `13966` · Armour `0` (DR Fís. `46%`) · Evasion `604` (`6%` evade) · Block `0%` · Regen `0/s` · Res `75/75/75/100` · Max Hit P/F/C/L/Ch: `14759/49882/49882/49882/0`.
- **Anoint recomendado no Amuleto:** **Enhanced Barrier** (Isolamento Líquido Concentrado + Paranoia Líquida + Isolamento Líquido Concentrado).
- **Runas / Soul Cores sugeridos:** Body Rune, Desert Rune, Glacial Rune.
- **Como jogar & Custo:** caster à distância: foque em posicionamento e área de efeito. Custo estimado: **`333.7 Ex`**.
- **Antes vs Depois (vs corpus estudado):** DPS `3261. → 5648.` · EHP `9545. → 47093.` · MaxHit Fís `4445. → 14759.` · Suportes `5 → 5` · Custo `200.6 → 333.7 Ex`.
- **Descoberta do Grafo de Sinergias (`syn_coc_varashta_spark_comet`):** Combo multi-skill (includeInFullDPS): Spark principal dispara Comet via Cast on Critical com Chaos Inoculation (Life=1, ChaosRes=100%) e Sacred Rituals (60% ES->Armour).
- **Loadout completo no XML (v4):** `3` skills auxiliares (Elemental Weakness, Frost Bomb, Grim Feast) · `1` jewels encaixadas · `5` flasks/charms · `4` `{rune}` aplicados · Anoint aplicado/recomendado: **Enhanced Barrier (7.50 Ex, fallback)** · Weapon Set 2: `16/16` pts de troca (`2` armas swap) · `valid=true` `treeConnected=true`.

---

### Mais Facil de Jogar — Witch / Infernalist (`Unearth`)

- **Por que venceu:** Venceu em **Facilidade de Jogo** (Ease 100.0/100) combinando gameplay à distância/limpa, mobilidade, folga de mana/spirit e sobrevivência consistente.
- **Motor de Dano (PoB2 `1.0`):** Hit médio `1053` · Velocidade `1.41/s` · Crítico `15.0%` (`200%` multi) · **DPS efetivo `174596.2`** (fonte: `minion`).
- **Suportes ativos (5/5 validados pelo PoB2 e taticamente coerentes):** Feeding Frenzy II, Heft, Minion Mastery, Minion Splash II, Rapid Casting II.
- **Principais Nótaveis/Ascendência na árvore (`119` pts conectados):** Relentless Fallen (3% increased Movement Speed); Deadly Swarm (Minions deal 15% increased Damage); Crystalline Flesh (Minions have +20% to all Elemental Resistances); Dampening Shield (28% increased maximum Energy Shield); Mentorship (Minions have 15% reduced Attack Speed); Gravedigger (Minions Revive 15% faster).
- **Arquitetura Defensiva:** Vida `2121` · ES `1435` · Armour `0` (DR Fís. `0%`) · Evasion `126` (`2%` evade) · Block `0%` · Regen `0/s` · Res `75/75/75/75` · Max Hit P/F/C/L/Ch: `3987/12700/12702/12702/11354`.
- **Anoint recomendado no Amuleto:** **Enhanced Barrier** (Isolamento Líquido Concentrado + Paranoia Líquida + Isolamento Líquido Concentrado).
- **Runas / Soul Cores sugeridos:** Body Rune, Desert Rune, Glacial Rune.
- **Como jogar & Custo:** estilo invocador: deixe os lacaios atacarem enquanto posiciona e desvia. Custo estimado: **`324.1 Ex`**.
- **Loadout completo no XML (v4):** `5` skills auxiliares (Pain Offering, Elemental Weakness, Grim Feast, Overwhelming Presence, Sacrifice) · `1` jewels encaixadas · `5` flasks/charms · `2` `{rune}` aplicados · Anoint aplicado/recomendado: **Enhanced Barrier (7.50 Ex, fallback)** · Weapon Set 2: `16/16` pts de troca (`2` armas swap) · `valid=true` `treeConnected=true`.

---

### Melhor Preco (Custo-Beneficio) — Monk / Invoker (`Ice Strike`)

- **Por que venceu:** Venceu em **Melhor Preço** entregando 18794 DPS e 8128 EHP por **39.9 Ex** (dentro do teto configurado).
- **Motor de Dano (PoB2 `1.0`):** Hit médio `4649` · Velocidade `4.04/s` · Crítico `4.5%` (`220%` multi) · **DPS efetivo `18793.8`** (fonte: `player`).
- **Suportes ativos (5/5 validados pelo PoB2 e taticamente coerentes):** Concentrated Area, Rage III, Close Combat II, Rageforged II, Elemental Focus.
- **Principais Nótaveis/Ascendência na árvore (`119` pts conectados):** Storm Swell (Damage Penetrates 15% Cold Resistance); Storm Surge (Damage Penetrates 8% Cold Resistance); First Teachings of the Keeper (+5% to Fire Resistance); Lead me through Grace... [Invoker] (+1 to Spirit for every 8 Item Energy Shield on Equipped Body Armour); First Principle of the Hollow (20% increased Evasion Rating); Immaterial (50% increased Evasion Rating if Energy Shield Recharge has started in the past 2 seconds).
- **Arquitetura Defensiva:** Vida `1839` · ES `29` · Armour `0` (DR Fís. `35%`) · Evasion `5141` (`36%` evade) · Block `0%` · Regen `0/s` · Res `75/75/76/57` · Max Hit P/F/C/L/Ch: `2287/6671/6671/6919/4310`.
- **Anoint recomendado no Amuleto:** **Breath of Ice** (Sofrimento Líquido Concentrado + Desgosto Líquido + Sofrimento Líquido Concentrado).
- **Runas / Soul Cores sugeridos:** Soul Core of Tacati, Greater Iron Rune, Desert Rune.
- **Como jogar & Custo:** híbrido ágil de médio/curto alcance. Custo estimado: **`39.9 Ex`**.
- **Antes vs Depois (vs corpus estudado):** DPS `4848. → 18794.` · EHP `10508. → 8128.` · MaxHit Fís `2641. → 2287.` · Suportes `5 → 5` · Custo `111.6 → 39.9 Ex`.
- **Configs condicionais merecidas (PoB2):** `multiplierRage=25` (sem configs: `10956` DPS / `8128` EHP · delta `+71.5%` DPS / `+0.0%` EHP).
- **Loadout completo no XML (v4):** `3` skills auxiliares (Elemental Weakness, Freezing Mark, Herald of Ice) · `0` jewels encaixadas · `4` flasks/charms · `4` `{rune}` aplicados · Anoint aplicado/recomendado: **Breath of Ice (0.90 Ex, fallback)** · Weapon Set 2: `16/16` pts de troca (`1` armas swap) · `valid=true` `treeConnected=true`.

---

### Melhor Geral — Witch / Infernalist (`Unearth`)

- **Por que venceu:** Venceu em **Melhor Geral** pelo melhor equilíbrio normalizado entre DPS (190640), EHP (10099), facilidade (100.0) e eficiência por Exalted.
- **Motor de Dano (PoB2 `1.0`):** Hit médio `1053` · Velocidade `1.41/s` · Crítico `15.0%` (`200%` multi) · **DPS efetivo `190639.6`** (fonte: `minion`).
- **Suportes ativos (5/5 validados pelo PoB2 e taticamente coerentes):** Feeding Frenzy II, Heft, Minion Mastery, Minion Splash II, Rapid Casting II.
- **Principais Nótaveis/Ascendência na árvore (`119` pts conectados):** Mentorship (Minions have 15% reduced Attack Speed); Deadly Swarm (Minions deal 15% increased Damage); Relentless Fallen (3% increased Movement Speed); Crystalline Flesh (Minions have +20% to all Elemental Resistances); Gravedigger (Minions Revive 15% faster); Necrotised Flesh (Minions have 40% increased maximum Life).
- **Arquitetura Defensiva:** Vida `2384` · ES `2071` · Armour `0` (DR Fís. `0%`) · Evasion `7` (`0%` evade) · Block `0%` · Regen `0/s` · Res `75/75/75/75` · Max Hit P/F/C/L/Ch: `4994/15911/15913/15913/13678`.
- **Anoint recomendado no Amuleto:** **Entropic Incarnation** (Sofrimento Líquido Concentrado + Sofrimento Líquido Concentrado + Inveja Líquida).
- **Runas / Soul Cores sugeridos:** Body Rune, Desert Rune, Glacial Rune.
- **Como jogar & Custo:** estilo invocador: deixe os lacaios atacarem enquanto posiciona e desvia. Custo estimado: **`351.0 Ex`**.
- **Loadout completo no XML (v4):** `5` skills auxiliares (Pain Offering, Elemental Weakness, Grim Feast, Overwhelming Presence, Sacrifice) · `1` jewels encaixadas · `5` flasks/charms · `4` `{rune}` aplicados · Anoint aplicado/recomendado: **Entropic Incarnation (7.50 Ex, fallback)** · Weapon Set 2: `16/16` pts de troca (`2` armas swap) · `valid=true` `treeConnected=true`.

---

### Invulneravel + Dano Maximo — Sorceress / Stormweaver (`Spark`)

- **Por que venceu:** Venceu em **Invulnerável + Dano Máximo** combinando imunidades/mitigação extrema (Block `0%` · ES `15022` · EHP `35757` · Res `75/75/75/100`) com o maior DPS possível (`12993` DPS).
- **Motor de Dano (PoB2 `1.0`):** Hit médio `3655` · Velocidade `1.93/s` · Crítico `0.0%` (`0%` multi) · **DPS efetivo `12993.0`** (fonte: `player`).
- **Suportes ativos (5/5 validados pelo PoB2 e taticamente coerentes):** Elemental Focus, Controlled Destruction, Living Lightning II, Considered Casting, Coursing Current.
- **Principais Nótaveis/Ascendência na árvore (`119` pts conectados):** Shimmering (10% faster start of Energy Shield Recharge); Dreamcatcher (25% increased Spell Damage while on Full Energy Shield); Rapid Recharge (12% increased Energy Shield Recharge Rate); Convalescence (10% reduced Energy Shield Recharge Rate); Dampening Shield (28% increased maximum Energy Shield); Immaterial (50% increased Evasion Rating if Energy Shield Recharge has started in the past 2 seconds).
- **Arquitetura Defensiva:** Vida `1` · ES `15022` · Armour `0` (DR Fís. `0%`) · Evasion `63` (`1%` evade) · Block `0%` · Regen `0/s` · Res `75/75/75/100` · Max Hit P/F/C/L/Ch: `15023/53654/53654/53654/0`.
- **Anoint recomendado no Amuleto:** **Eldritch Will** (Isolamento Líquido Concentrado + Culpa Líquida Diluída + Isolamento Líquido Concentrado).
- **Runas / Soul Cores sugeridos:** Body Rune, Desert Rune, Glacial Rune.
- **Como jogar & Custo:** caster à distância: foque em posicionamento e área de efeito. Custo estimado: **`346.1 Ex`**.
- **Antes vs Depois (vs corpus estudado):** DPS `3261. → 12993.` · EHP `9545. → 35757.` · MaxHit Fís `4445. → 15023.` · Suportes `5 → 5` · Custo `200.6 → 346.1 Ex`.
- **Descoberta do Grafo de Sinergias (`syn_coc_stormweaver_spark_comet`):** Combo multi-skill (includeInFullDPS): Spark dispara Comet via Cast on Critical com Stormweaver + Chaos Inoculation (Life=1, ChaosRes=100%).
- **Loadout completo no XML (v4):** `3` skills auxiliares (Elemental Weakness, Frost Bomb, Grim Feast) · `1` jewels encaixadas · `5` flasks/charms · `4` `{rune}` aplicados · Anoint aplicado/recomendado: **Eldritch Will (7.50 Ex, fallback)** · Weapon Set 2: `16/16` pts de troca (`2` armas swap) · `valid=true` `treeConnected=true`.

---

