# poe2-stockfish-ai

IA nativa em **Nim 2.4+** (`--mm:orc`, zero dependências externas, zero Python, 0% GPU, 0 chamadas GGG) para Path of Exile 2: **estuda builds existentes** via ablação causal real no **Path of Building Community (PoE2) `1.0` headless**, **treina a NNUE `P2NN v2`** (`281.096` bytes), **descobre combos multi-peça automaticamente** via grafo de sinergias (`src/synergy_graph.nim`), monta o **loadout completo de endgame (v3)** (`src/endgame_loadout.nim`) e **recria 5 builds campeãs distintas, `5/5` suportes ativos e auditáveis** para cada categoria.

## Fluxo em 3 Estágios + Grafo de Sinergias + Loadout Endgame (v3)

1. **Estudo Causal (`src/build_study.nim` → `build_study.exe`)**:
   - Lê todas as builds `.xml` / `.pob.txt` de `corpus/` (`12` builds PoE 2 `1.0`, incluindo `12_gloomswarm_ritualist.xml`). Adicione suas próprias builds em `corpus/` e rode de novo!
   - Executa **ablação causal real** no `CalcOffence/CalcDefence` do PoB2: suportes (`enabled="false"`), slots de item (`Weapon 1`, `Weapon 2`, `Body Armour`, `Amulet`; ou todos os slots + Keystones/Ascendência em `--analyze`).
   - Gera `data/build_study.json`, [builds/ESTUDO_BUILDS.md](builds/ESTUDO_BUILDS.md) e (via `--analyze`) relatórios dedicados como [builds/ANALISE_GLOOMSWARM_RITUALIST.md](builds/ANALISE_GLOOMSWARM_RITUALIST.md).
2. **Treino NNUE `P2NN v2` (`src/train_poe2_nnue.nim` → `train_poe2_nnue.exe`)**:
   - Treina em CPU (3 threads nativas, ~7,7 s) `ItemScorer`, `PriceEstimator` e `Intent/KB` usando o catálogo PoE 2 `1.0` + itens/descobertas de `data/build_study.json`. **Não depende do PoB2** para rodar standalone.
3. **Recriação + Descoberta Algorítmica + Loadout Endgame v3 (`src/stockfish_builder.nim` + `src/synergy_graph.nim` + `src/endgame_loadout.nim`)**:
   - **Detecção automática de sub-skills (`mainActiveSkill=1..N`)** no `lua/stockfish_pob_bridge.lua` (`Shadow Illusion` → sub-skill `#3` `12,68x`; `Shockwave Totem` → sub-skill `#2`).
   - **Grafo de sinergias sem IDs fixos** (`synergy_graph.nim`): minera pares restrição↔solução (`Giant's Blood` ↔ `The Vertex`), escalamento de Block (`Chernobog's Pillar` + `Legionstride` + `Lay Siege`), conversão `Iron Reflexes` e **`Ring 3`** (`Unfurled Finger` + `Mystic Attunement`), filtrando por `weaponTypes` reais do PoB2.
   - **Loadout completo v3** (`endgame_loadout.nim`): grupos auxiliares de combate (Curses, Marks, Warcries, Offerings, Heralds e Spirit Auras com legalizador automático `spiritUnreserved >= 0`), **Jewels raras 4-mod** encaixadas em Jewel Sockets conectados (`<Sockets>`), **Anoint real aplicado** no Amuleto (`Implicits: 1` + `Allocates <Notable>`), **`{rune}` aplicado** em Weapon 1 / Body Armour, **Flasks & Charms** (`Ultimate Life/Mana Flask`, `Thawing`/`Staunching`/`Amethyst Charm`) e **crafting raro 6-mod** de endgame.
   - **Mutação atômica multi-peça**, **`<ConfigSet>` condicional merecido** (`conditionSprinting`, `conditionBlockedRecently`, `multiplierRage`, `conditionEnemyBlinded` apenas quando o item/suporte realmente habilita) e **auditoria transparente `staticDpsNoConfig` / `staticEhpNoConfig`**.
   - **Reparo de suportes ativos + desambiguação de categorias**: garante 5 campeões completamente distintos e `5/5` suportes ativos no PoB2 `1.0`.
   - Economia pública do `poe.ninja` (liga ativa auto-detectada, `0` chamadas GGG; `winhttp.dll` carregado dinamicamente em runtime, zero imports estáticos de rede no cabeçalho PE).

## Estrutura

- `src/`: `build_study.nim`, `train_poe2_nnue.nim`, `stockfish_builder.nim`, `synergy_graph.nim`, `endgame_loadout.nim`, `poe2_ai_advisor.nim`, `pob_lua_host.nim`, `pob_build_xml.nim`, `inflate_pure.nim`, `win32.nim`
- `lua/`: `pob_headless_wrapper.lua`, `pob_simplegraphic.def.lua`, `stockfish_pob_bridge.lua`
- `corpus/`: 12 builds PoE 2 `1.0` (`.xml` + `.pob.txt`)
- `data/`: `poe2_full_game_db.json`, `build_study.json`, `poe2_nnue.poe2nn` (`281.096 B`), `poe2_kb.json`, `nnue_stats.json`, `anoints.json`, `augments.json`
- `builds/`: `ESTUDO_BUILDS.md`, `EXPLICACAO_BUILDS.md`, `ANALISE_GLOOMSWARM_RITUALIST.md`, `champions_report.json` e os 5 pares `.xml` / `.pob.txt`
- `tests/`: `test_all.nim` (6 testes automatizados)

## Requisitos

- Windows 10/11 x64 + Nim 2.4+
- **Path of Building Community (PoE2) `1.0`** instalado localmente (necessário para `build_study.exe` e `stockfish_builder.exe`; `train_poe2_nnue.exe` funciona sem PoB2)

## Como compilar, rodar e testar (PowerShell)

```powershell
# Compilar binários release (0 warnings / 0 errors / 0 hints)
nim c -d:release --mm:orc -o:build_study.exe src/build_study.nim
nim c -d:release --opt:speed --mm:orc --passC:"-O3 -funroll-loops" -o:train_poe2_nnue.exe src/train_poe2_nnue.nim
nim c -d:release --mm:orc -o:stockfish_builder.exe src/stockfish_builder.nim

# 1. Estudar corpus/ (12 builds)
.\build_study.exe --repo-root .

# 1b. Análise causal profunda de uma build específica (suportes + todos os slots + keystones/ascendência)
.\build_study.exe --repo-root . --analyze corpus/12_gloomswarm_ritualist.xml --report-md builds/ANALISE_GLOOMSWARM_RITUALIST.md

# 2. Treinar NNUE P2NN v2 com itens/descobertas estudadas
.\train_poe2_nnue.exe --repo-root . --out data

# 3. Descobrir combos e recriar os 5 campeões (PoB2 real + poe.ninja, 0 GGG)
.\stockfish_builder.exe --repo-root . --study data/build_study.json --out builds

# 4. Atualizar KB com os campeões recriados
.\train_poe2_nnue.exe --repo-root . --out data

# 5. Suíte standalone (6 testes)
nim c -r --mm:orc tests/test_all.nim
```

## 5 Campeões Distintos Descobertos (v3 Full-Power Endgame, PoE2 `1.0`)

| Categoria | Classe / Ascendência | Skill | Suportes | DPS (noCfg) | EHP | MaxHit Fís | Block | Res | Spirit Livre | Loadout (Util/Jew/FC) | Custo (Ex) | Origem |
| :--- | :--- | :--- | :---: | ---: | ---: | ---: | ---: | :--- | ---: | :---: | ---: | :--- |
| `best_damage` | Huntress / Ritualist | `Shadow Illusion#3` | **5/5** | **180.516** (`180.516`) | 8.719 | 2.604 | 34% | **75/75/75/75** | 27 | `8 / 3 / 5` | 258,5 | Grafo (`Giant's Blood` + `The Vertex` + `Chernobog` + `Gloomform` + `Ring 3`) |
| `best_defense` | Witch / Lich | `Essence Drain#1` | **5/5** | 6.749 (`6.749`) | 18.371 | **8.515** | 0% | **75/75/75/75** | 109 | `5 / 2 / 5` | 306,7 | Estudo causal + ES/Chaos + Anoint |
| `easiest_play` | Witch / Infernalist | `Skeletal Arsonist#1` | **5/5** | 2.690* (`2.690`) | 14.370 | 7.121 | 0% | **75/75/75/75** | 331 | `4 / 2 / 5` | 131,5 | Minion (`Ease 97,9/100`) + Anoint `Fleshcrafting` |
| `best_budget` | Monk / Invoker | `Ice Strike#1` | **5/5** | 10.886 (`10.886`) | 7.673 | 2.318 | 0% | 75/75/76/35 | 89 | `4 / 0 / 4` | **13,0** | Estudo causal (`<= 50 Ex`) |
| `best_overall` | Warrior / Titan | `Sunder#1` | **5/5** | **36.101** (`36.101`) | **32.829** | 3.902 | **52%** | **75/75/75/75** | 74 | `7 / 2 / 5` | 279,6 | Grafo (`Giant's Blood` + `The Vertex` + `Chernobog` + `Lay Siege`) |

- `P2NN v2`: `NNUE_BYTES=281.096`, `KB_ENTRIES=1.139`, `KB_BYTES=410.047`, `ITEM=95,62% / MAE=6,47`, `PRICE=86,14% / MAE_LOG=0,681`, `INTENT=96,32%` (`904` amostras, `7,675 s` CPU).
- Economia `poe.ninja`: `Conquerors of Wraeclast` (`53` entradas, `gggEgress=0`).
- `\*` `Skeletal Arsonist#1` reporta DPS de minion (`dpsSource="minion"`, `playerDps=0`). `staticDpsNoConfig == effectiveDps` em todos os 5 campeões (zero inflação artificial por configs).
- Salto v2 → v3 (PoB2 `1.0` headless): `best_damage` `72.821 → 180.516 DPS (+148%)`, `best_overall` `14.415 → 36.101 DPS (+150%)`, `best_defense` `3.253 → 6.749 DPS (+107%)`, `best_budget` `8.357 → 10.886 DPS (+30%)`, `easiest_play` `2/5 → 5/5` (`Ease 89,6 → 97,9`).
- **Loadout verificado nos XMLs:** `best_damage` (`2 {rune}`, `3` jewels `allInTree=True`, `Allocates Tawhoa's Cultivation`), `best_defense` (`4 {rune}`, `2` jewels `allInTree=True`, `Allocates Tawhoa's Cultivation`), `easiest_play` (`mid`: `0 {rune}`, `2` jewels `allInTree=True`, `Allocates Fleshcrafting`), `best_budget` (`budget`: `0 {rune}`, `0` jewels, sem anoint para manter `13,0 Ex`), `best_overall` (`4 {rune}`, `2` jewels `allInTree=True`, `Allocates Last Stand`).
- **Limites conhecidos**: sem Weapon Set 2 (24 pts de troca de passivas); `Fellflight` ausente no `Data/Uniques/` do PoB2 `1.0` local e `Gloomform` ainda com texto pré-1.0; `poe.ninja` retornou apenas `Currency` (preços de únicos usam fallback); em `best_damage` e `easiest_play` (2 campeões), `appliedAnoint` foi aplicado durante a busca antes do cálculo final de `recommendedAnoint` pós-árvore (podendo divergir no relatório); tiers `mid` (`easiest_play`) e `budget` (`best_budget`) não aplicam `{rune}` de endgame (e `budget` omite jewels/anoint).

## Licença

MIT — veja [LICENSE](LICENSE).
