# Build Invulnerável + Dano Máximo — PoE 2 (`1_0`)

> Gerada automaticamente pelo **Stockfish PoE 2 v8.0** lendo o catálogo completo do PoB2 `v0.27.0` (`5443` nós, `587` skills, `657` suportes, `519` únicos incl. `16` jewels e `19` flasks/charms, cobertura `poe.ninja` `507/507` + `12` PoB-only, `10906` mods em 12 categorias).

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
- **Loadout completo no XML (v4):** `3` skills auxiliares (Elemental Weakness, Infernal Cry, Herald of Ice) · `1` jewels encaixadas · `5` flasks/charms · `4` `{rune}` aplicados · Anoint aplicado/recomendado: **Spiked Shield (1254.06 Ex, poe.ninja)** · Weapon Set 2: `16/16` pts de troca (`1` armas swap) · `valid=true` `treeConnected=true`.

### Equipamentos (`poe.ninja` ao vivo para únicos/óleos + `P2NN-v2` para raros)

| Slot | Item | Base | Origem | Custo (Ex) |
| :--- | :--- | :--- | :---: | ---: |
| Weapon 1 | Stockfish Two Hand Mace | Massive Greathammer | `P2NN-v2` | 101.2 |
| Weapon 2 | Chernobog's Pillar, Blacksteel Tower Shield | Blacksteel Tower Shield | `poe.ninja` | 67.8 |
| Helmet | The Vertex, Tribal Mask | Tribal Mask | `poe.ninja` | 2743.7 |
| Body Armour | Stockfish Plate | Abyssal Cuirass | `P2NN-v2` | 29.7 |
| Gloves | Stockfish Grips | Massive Mitts | `P2NN-v2` | 12.3 |
| Boots | Legionstride, Rough Greaves | Rough Greaves | `poe.ninja` | 1.9 |
| Amulet | Nighthowl, Lunar Amulet | Lunar Amulet | `poe.ninja` | 1.0 |
| Ring 1 | Stockfish Band I | Biostatic Ring | `P2NN-v2` | 31.6 |
| Ring 2 | Stockfish Band II | Biostatic Ring | `P2NN-v2` | 31.6 |
| Belt | Stockfish Cord | Fine Belt | `P2NN-v2` | 22.3 |

### Flasks & Charms

- **Flask 1:** Ultimate Life Flask (`crafted`, `0.5 Ex`)
- **Flask 2:** Ultimate Mana Flask (`crafted`, `0.5 Ex`)
- **Charm 1:** Thawing Charm (`crafted`, `0.5 Ex`)
- **Charm 2:** Staunching Charm (`crafted`, `0.5 Ex`)
- **Charm 3:** Amethyst Charm (`crafted`, `1.0 Ex`)

### Weapon Set 2 (Troca de Arma)

- Passivas alocadas em troca: `WeaponSet1=16` / `WeaponSet2=16` (`pobEffectivePassivePoints=95`)
- **Weapon 1 Swap:** Stockfish Swap Chiming Staff (`Chiming Staff`)

### Como importar no Path of Building 2

- XML completo: `builds/immortal_dps.xml`
- Código exportado (round-trip exato): `builds/immortal_dps.pob.txt`
