# poe2-stockfish-ai

IA nativa em **Nim 2.4+** (`--mm:orc`, zero dependências externas, zero Python, 0% GPU, 0 chamadas GGG) para Path of Exile 2: **estuda builds existentes** via ablação causal real no **Path of Building Community (PoE2) `1.0` headless**, **treina a NNUE `P2NN v2`** (`281.096` bytes) sobre os itens/conhecimentos estudados e **recria 5 builds campeãs auditáveis** para cada categoria.

## Fluxo em 3 Estágios (Study → Train → Recreate)

1. **Estudo Causal (`src/build_study.nim` → `build_study.exe`)**:
   - Lê todas as builds `.xml` / `.pob.txt` de `corpus/` (ou gera o corpus de referência de 11 arquétipos PoE2 `1.0` com `--bootstrap`). Você pode colocar suas próprias builds em `corpus/` e rodar novamente!
   - Executa **ablação causal real** no motor `CalcOffence/CalcDefence` do PoB2: desativa cada suporte (`enabled="false"`) e remove cada slot-chave (`Weapon 1`, `Weapon 2`, `Body Armour`, `Amulet`) para medir exatamente **por que** a build funciona, quais suportes multiplicam DPS, quais itens sustentam EHP/Max Hit/Spirit e onde estão os gargalos.
   - Destila priors em `data/build_study.json` (incluindo vetores `32D` de todos os itens estudados) e gera o relatório completo em [builds/ESTUDO_BUILDS.md](builds/ESTUDO_BUILDS.md).
2. **Treino NNUE `P2NN v2` (`src/train_poe2_nnue.nim` → `train_poe2_nnue.exe`)**:
   - Treina em CPU (3 threads nativas, ~5–7 s, ~16 MB RAM) as 3 cabeças quantizadas int8 (`ItemScorer`, `PriceEstimator`, `Intent/KB`) misturando dados reais do catálogo PoE2 `1.0` + itens/descobertas causais de `data/build_study.json` + campeões gerados.
   - **Não depende do PoB2** para rodar standalone.
3. **Recriação Guiada (`src/stockfish_builder.nim` → `stockfish_builder.exe`)**:
   - Carrega os priors de `data/build_study.json` + NNUE `P2NN v2` + preços públicos de economia do `poe.ninja` (auto-detectando a liga ativa indexada, 0 chamadas GGG; `winhttp.dll` é carregado dinamicamente em runtime, mantendo zero imports estáticos de rede no cabeçalho PE).
   - Otimiza 11 arquétipos PoE2 `1.0` com árvore conectada, suportes taticamente validados e `5/5` ativos no PoB2 real, salvando `.xml`, `.pob.txt` (round-trip exato), `champions_report.json` (com comparação **Antes vs Depois**) e [builds/EXPLICACAO_BUILDS.md](builds/EXPLICACAO_BUILDS.md).

## Estrutura

- `src/`: `build_study.nim`, `train_poe2_nnue.nim`, `stockfish_builder.nim`, `poe2_ai_advisor.nim`, `pob_lua_host.nim`, `pob_build_xml.nim`, `inflate_pure.nim`, `win32.nim`
- `lua/`: `pob_headless_wrapper.lua`, `pob_simplegraphic.def.lua`, `stockfish_pob_bridge.lua`
- `corpus/`: 11 builds de referência PoE2 `1.0` (`.xml` + `.pob.txt`)
- `data/`: `poe2_full_game_db.json`, `build_study.json`, `poe2_nnue.poe2nn` (`281.096 B`), `poe2_kb.json`, `nnue_stats.json`, `anoints.json`, `augments.json`
- `builds/`: `ESTUDO_BUILDS.md`, `EXPLICACAO_BUILDS.md`, `champions_report.json` e os 5 pares `.xml` / `.pob.txt`
- `tests/`: `test_all.nim` (5 testes automatizados)

## Requisitos

- Windows 10/11 x64 + Nim 2.4+
- **Path of Building Community (PoE2) `1.0`** instalado localmente (necessário apenas para `build_study.exe` e `stockfish_builder.exe`; `train_poe2_nnue.exe` funciona sem PoB2)

## Como compilar, rodar e testar (PowerShell)

```powershell
# Compilar binários release (0 warnings / 0 errors)
nim c -d:release --mm:orc -o:build_study.exe src/build_study.nim
nim c -d:release --opt:speed --mm:orc --passC:"-O3 -funroll-loops" -o:train_poe2_nnue.exe src/train_poe2_nnue.nim
nim c -d:release --mm:orc -o:stockfish_builder.exe src/stockfish_builder.nim

# 1. Estudar builds existentes em corpus/ (ou gerar corpus de referência com --bootstrap)
.\build_study.exe --repo-root . --bootstrap

# 2. Treinar NNUE P2NN v2 com os itens e descobertas causais do estudo
.\train_poe2_nnue.exe --repo-root . --out data

# 3. Recriar os 5 campeões usando priors estudados + NNUE + poe.ninja (0 GGG)
.\stockfish_builder.exe --repo-root . --study data/build_study.json --out builds

# 4. Atualizar KB com os campeões recriados
.\train_poe2_nnue.exe --repo-root . --out data

# 5. Executar suíte standalone (5 testes)
nim c -r --mm:orc tests/test_all.nim
```

## 5 Campeões Recriados (PoE2 `1.0`, `5/5` suportes ativos em todos)

| Categoria | Classe / Ascendência | Skill | DPS | EHP | MaxHit Fís | Res | Custo (Ex) | Vs baseline do corpus |
| :--- | :--- | :--- | ---: | ---: | ---: | :--- | ---: | :--- |
| `best_damage` | Warrior / Titan | Sunder | **59.229** | 7.839 | 3.327 | 75/75/75/75 | 269,2 | **+45.599 DPS**, -37,3 Ex |
| `best_defense` | Witch / Lich | Essence Drain | 3.253 | **18.577** | **8.607** | 75/75/75/75 | 369,4 | **+5.354 EHP**, **+2.494 MaxHit Fís** |
| `easiest_play` | Mercenary / Witchhunter | Explosive Grenade | 4.761 | 17.316 | 4.175 | 75/75/75/75 | 97,1 | **+688 EHP**, **-231,3 Ex** |
| `best_budget` | Monk / Invoker | Ice Strike | 8.357 | 7.673 | 2.318 | 75/75/76/35 | **16,6** | **+3.509 DPS**, **-130,4 Ex** |
| `best_overall` | Monk / Invoker | Ice Strike | 8.357 | 7.673 | 2.318 | 75/75/76/35 | **16,6** | **+3.509 DPS**, **-130,4 Ex** |

- `P2NN v2`: `NNUE_BYTES=281.096`, `KB_ENTRIES=1.138`, `ITEM=95,10% / MAE=6,51`, `PRICE=86,43% / MAE_LOG=0,474`, `INTENT=97,06%` (`901` amostras).
- Economia `poe.ninja`: liga ativa `Conquerors of Wraeclast` auto-detectada (`53` entradas, `gggEgress=0`).
- Nota: `best_overall` convergiu com `best_budget` (`Monk/Invoker`) devido ao alto índice DPS×EHP por Exalted (`16,6 Ex`); `Shockwave Totem` reportou `0 DPS` no PoB2 `1.0` headless (limitação conhecida da árvore/cálculo local).

## Licença

MIT — veja [LICENSE](LICENSE).
