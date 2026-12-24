# Build Invulnerável + Dano Máximo — PoE 2 (`1_0`)

> Gerada automaticamente pelo **Stockfish PoE 2 v9.0** lendo o catálogo completo do PoB2 `v0.27.0` (`5443` nós, `587` skills, `657` suportes, `519` únicos incl. `16` jewels e `19` flasks/charms, cobertura `poe.ninja` `507/507` + `12` PoB-only, `10906` mods em 12 categorias).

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

### Equipamentos (`poe.ninja` ao vivo para únicos/óleos + `P2NN-v2` para raros)

| Slot | Item | Base | Origem | Custo (Ex) |
| :--- | :--- | :--- | :---: | ---: |
| Weapon 1 | Stockfish Wand | Dueling Wand | `P2NN-v2` | 138.8 |
| Weapon 2 | Chernobog's Pillar, Blacksteel Tower Shield | Blacksteel Tower Shield | `poe.ninja` | 67.9 |
| Helmet | Stockfish Crown | Ancestral Tiara | `P2NN-v2` | 18.4 |
| Body Armour | Stockfish Vestment | Feathered Raiment | `P2NN-v2` | 24.1 |
| Gloves | Stockfish Grips | Sirenscale Gloves | `P2NN-v2` | 11.6 |
| Boots | Legionstride, Rough Greaves | Rough Greaves | `poe.ninja` | 1.9 |
| Amulet | Stockfish Talisman | Absent Amulet | `P2NN-v2` | 33.0 |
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
