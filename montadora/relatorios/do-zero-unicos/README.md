# Descoberta automática de itens únicos, joias únicas, multiplicadores e evolução conjunta do zero

Implementação em [montar_zero_unicos.nim](../../../src/montar_zero_unicos.nim), acionada por `-d:montarZeroUnicos` em [stockfish_builder.nim](../../../src/stockfish_builder.nim) (sem alterar [montar_zero.nim](../../../src/montar_zero.nim)).

- **Entradas:** exclusivamente o catálogo vivo do PoB2 instalado (`1_0`: `507` itens únicos, `16` joias únicas, árvore, habilidades e suportes). Zero XMLs humanos, zero preços de mercado, zero pesos neurais externos.
- **Validação:** PoB2 contra `Pinnacle` com `resistancePenalty = -60`, exigindo `Str/Dex/Int`, `Spirit >= 0`, `Ward`, `1..122` pontos efetivos, `1..8` pontos de ascendência, `5` suportes ativos e **piso defensivo de EHP por perfil**.

## 1. Perfis defensivos implementados (`zero_unicos02`)

| Perfil | Piso de EHP (`minEhp`) | Limite de auxiliares | Restrições extras |
|---|---|---|---|
| `dps` | `max(4.500, 75% do EHP base)` | até `4` | Rejeita qualquer único/mutação abaixo do piso |
| `tank` | `max(6.500, 100% do EHP base)` | até `3` | Score combina `DPS * sqrt(EHP / baseEhp)` |
| `facil` | `max(5.500, 90% do EHP base)` | até `2` | Bloqueia únicos de penalidade pesada (`Coward's Legacy`, `Abyssus`) |

## 2. Comparação completa (`zero03` vs `zero_unicos01` vs `zero_unicos02` vs referências)

Total em `zero_unicos02`: **`870` avaliações no PoB2** (`9m14s`), **0 erros** nas 5 builds campeãs.

| Habilidade (`perfil`) | `zero03` (só raros) | `zero_unicos01` (sem piso EHP) | **`zero_unicos02` (piso EHP + joint)** | EHP (`v1` → **`v2`** / piso) | Ganho vs `zero03` | % da referência |
|---|---:|---:|---:|---|---:|---:|
| **Arc (`dps`)** | `155.698` | `325.205,7` | **`426.456,8`** | `4.266,8` → **`5.379,6`** (`5.236,7`) | **`+173,90%`** | **`17,30%`** |
| **Ice Shot (`dps`)** | `167.467` | `107.825,0` | **`247.620,4`** | `2.235,3` → **`5.073,2`** (`4.500,0`) | **`+47,86%`** | **`19,53%`** |
| **Eviscerate (`dps`)** | `268.598` | `303.058,2` | **`294.152,3`** | `1.908,6` → **`4.701,5`** (`4.500,0`) | **`+9,51%`** | **`67,47%`** |
| **Arc (`tank`)** | `155.698` | — | **`286.809,8`** | **`10.098,6`** (`8.383,8`) | **`+84,21%`** | `11,63%` |
| **Arc (`facil`)** | `155.698` | — | **`304.233,6`** | **`6.982,3`** (`6.284,1`) | **`+95,40%`** | `12,34%` |

## 3. Destaques descobertos em `zero_unicos02`

- **Arc (`dps`)** — [campea.xml](../../../trabalho/zero_unicos02/Arc/campea.xml) (`177` aval., `seed=42/j=1`, `Staff`):
  - `Crown of the Victor, Iron Crown` + `Mana Tempest` (`+85,57%`) + `Sigil of Power` (`+16,08%`) + `Frost Bomb` (`+18,15%`) + `Elemental Weakness` (`+9,30%`).
  - `Wand + Focus` raro foi testado automaticamente (`118.495,3 DPS / 7.122,7 EHP` vs `Staff` `142.499,5 DPS / 6.982,3 EHP`); o PoB2 escolheu `Staff` pelo maior DPS.
- **Ice Shot (`dps`)** — [campea.xml](../../../trabalho/zero_unicos02/IceShot/campea.xml) (`174` aval., **`3/24` promovidas na evolução conjunta**):
  - `Perfidy, Knight Armour` (`+10,00% DPS` e **`+538 EHP`**) + `Heart of the Well, Diamond` + `Freezing Mark` + `Sniper's Mark` + `Barrage`.
  - A população conjunta (Fase 4) descobriu o salto `151.154,8 → 188.338,7 (seed=147/j=2) → 240.948,0 (seed=108/j=2) → 247.620,4 (seed=108/j=1)` mantendo `EHP = 5.073,2` acima da base (`4.696,9`).
- **Eviscerate (`dps`)** — [campea.xml](../../../trabalho/zero_unicos02/Eviscerate/campea.xml) (`166` aval., `seed=147/j=2`):
  - `Hyrri's Ire, Adorned Coat` + `Heart of the Well, Diamond` + `Infernal Cry`. Manteve **`2,46×` mais EHP** que `zero_unicos01` (`4.701,5` vs `1.908,6`) cedendo apenas `2,9%` de DPS (`294,1k` vs `303,1k`).
- **Arc (`tank`)** — [campea.xml](../../../trabalho/zero_unicos02/Arc_tank/campea.xml) (`179` aval.):
  - Descobriu um **combo de 4 joias únicas defensivas** (`Against the Darkness, Time-Lost Diamond` + `Heart of the Well, Diamond` + `2× Grand Spectrum, Sapphire`), elevando o EHP de `8.383,8` para **`10.098,6` (`+20,45%`)** com `286.809,8 DPS`.
- **Arc (`facil`)** — [campea.xml](../../../trabalho/zero_unicos02/Arc_facil/campea.xml) (`174` aval.):
  - **`304.233,6 DPS`** preservando `100%` do EHP (`6.982,3`), com apenas **2 habilidades auxiliares** (`Mana Tempest` + `Sigil of Power`) e sem únicos frágeis.

## 4. Como reproduzir

```powershell
cd D:\projetos\poe2-stockfish-ai
nim c -d:release -d:montarZeroUnicos --mm:orc -o:trabalho/montar_zero_unicos.exe src/stockfish_builder.nim
.\trabalho\montar_zero_unicos.exe trabalho/zero_unicos02/Arc Arc dps 0 "Considered Casting,Rapid Casting II,Lightning Mastery,Elemental Focus,Chain III"
.\trabalho\montar_zero_unicos.exe trabalho/zero_unicos02/IceShot "Ice Shot" dps 0 "Elemental Focus,Cold Attunement,Rapid Attacks II,Elemental Armament II,Heavy Projectiles II"
.\trabalho\montar_zero_unicos.exe trabalho/zero_unicos02/Eviscerate Eviscerate dps 0 "Brutality II,Heavy Swing,Close Combat II,Heft,Atalui's Bloodletting"
.\trabalho\montar_zero_unicos.exe trabalho/zero_unicos02/Arc_tank Arc tank 0 "Considered Casting,Rapid Casting II,Lightning Mastery,Elemental Focus,Chain III"
.\trabalho\montar_zero_unicos.exe trabalho/zero_unicos02/Arc_facil Arc facil 0 "Considered Casting,Rapid Casting II,Lightning Mastery,Elemental Focus,Chain III"
```

## 5. Limites honestos
- `Wand + Focus` raro e os top pares `Wand/Focus` únicos foram avaliados no `Arc`, mas ainda não superaram o `Voltaic Staff` raro de 6 afixos sob os filtros atuais.
- Os multiplicadores auxiliares assumem buffs/debuffs ativos no cálculo do PoB2, sem simular rotação de mana/cooldown em gameplay real.
- O módulo ainda usa `case skill` para as 3 habilidades de benchmark (`Arc`, `Ice Shot`, `Eviscerate`); generalizar para qualquer das `587` skills do catálogo é o próximo passo natural.
