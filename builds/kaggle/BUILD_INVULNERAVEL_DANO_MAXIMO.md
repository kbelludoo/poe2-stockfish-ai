# Build Invulnerável + Dano Máximo — PoE 2 (`1_0`)

> Gerada automaticamente pelo **Stockfish PoE 2 v10.0** lendo o catálogo completo do PoB2 `v0.27.0` (`5459` nós, `588` skills, `658` suportes, `496` únicos incl. `16` jewels e `19` flasks/charms, cobertura `poe.ninja` `12/507` + `484` PoB-only, `10951` mods em 12 categorias).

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

### Equipamentos (`poe.ninja` ao vivo para únicos/óleos + `P2NN-v2` para raros)

| Slot | Item | Base | Origem | Custo (Ex) |
| :--- | :--- | :--- | :---: | ---: |
| Weapon 1 | Stockfish Wand | Dueling Wand | `P2NN-v2` | 138.8 |
| Weapon 2 | Stockfish Focus | Tasalian Focus | `P2NN-v2` | 47.0 |
| Helmet | Stockfish Crown | Ancestral Tiara | `P2NN-v2` | 18.4 |
| Body Armour | Stockfish Vestment | Feathered Raiment | `P2NN-v2` | 24.1 |
| Gloves | Stockfish Grips | Sirenscale Gloves | `P2NN-v2` | 11.6 |
| Boots | Stockfish Striders | Sekhema Sandals | `P2NN-v2` | 22.2 |
| Amulet | Stockfish Talisman | Enriched Crimson Amulet | `P2NN-v2` | 33.0 |
| Ring 1 | Stockfish Band I | Biostatic Ring | `P2NN-v2` | 6.7 |
| Ring 2 | Stockfish Band II | Biostatic Ring | `P2NN-v2` | 6.7 |
| Belt | Stockfish Cord | Fine Belt | `P2NN-v2` | 6.6 |

### Flasks & Charms

- **Flask 1:** Ultimate Life Flask (`crafted`, `0.5 Ex`)
- **Flask 2:** Ultimate Mana Flask (`crafted`, `0.5 Ex`)
- **Charm 1:** Thawing Charm (`crafted`, `0.5 Ex`)
- **Charm 2:** Staunching Charm (`crafted`, `0.5 Ex`)
- **Charm 3:** Stone Charm (`crafted`, `1.0 Ex`)

### Weapon Set 2 (Troca de Arma)

- Passivas alocadas em troca: `WeaponSet1=16` / `WeaponSet2=16` (`pobEffectivePassivePoints=95`)
- **Weapon 1 Swap:** Stockfish Swap Wand (`Dueling Wand`)
- **Weapon 2 Swap:** Stockfish Swap Focus (`Tasalian Focus`)

### Como importar no Path of Building 2

- XML completo: `builds/immortal_dps.xml`
- Código exportado (round-trip exato): `builds/immortal_dps.pob.txt`
