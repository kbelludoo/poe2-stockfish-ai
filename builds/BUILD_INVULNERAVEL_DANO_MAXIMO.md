# Build Invulnerável + Dano Máximo — PoE 2 (`1_0`)

> Gerada automaticamente pelo **Stockfish PoE 2 v6** lendo o catálogo completo do PoB2 `1.0` (`5422` nós, `586` skills, `657` suportes, `444` únicos incl. `15` jewels e `18` flasks/charms, `10833` mods em 10 tabelas).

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

### Equipamentos (`poe.ninja` ao vivo para únicos/óleos + `P2NN-v2` para raros)

| Slot | Item | Base | Origem | Custo (Ex) |
| :--- | :--- | :--- | :---: | ---: |
| Weapon 1 | Stockfish Two Hand Mace | Massive Greathammer | `P2NN-v2` | 50.9 |
| Weapon 2 | Chernobog's Pillar, Blacksteel Tower Shield | Blacksteel Tower Shield | `poe.ninja` | 78.5 |
| Helmet | The Vertex, Tribal Mask | Tribal Mask | `poe.ninja` | 3082.6 |
| Body Armour | Stockfish Plate | Abyssal Cuirass | `P2NN-v2` | 38.6 |
| Gloves | Stockfish Grips | Massive Mitts | `P2NN-v2` | 9.6 |
| Boots | Legionstride, Rough Greaves | Rough Greaves | `poe.ninja` | 2.1 |
| Amulet | Fellflight, Stellar Amulet | Stellar Amulet | `poe.ninja` | 11.2 |
| Ring 1 | Stockfish Band I | Biostatic Ring | `P2NN-v2` | 30.6 |
| Ring 2 | Stockfish Band II | Biostatic Ring | `P2NN-v2` | 30.6 |
| Belt | Stockfish Cord | Fine Belt | `P2NN-v2` | 39.5 |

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
