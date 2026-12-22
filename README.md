# poe2-stockfish-ai

Motor independente em **Nim 2.4+ puro** (`--mm:orc`, zero dependências externas, 0% GPU, zero Python) para avaliação de itens, busca de conhecimento e otimização de builds de **Path of Exile 2** usando o motor matemático real do **Path of Building Community (PoE2)** em modo headless.

## O que vem no repositório
- **Treinador NNUE (`src/train_poe2_nnue.nim`):** treina 3 sub-redes (`ItemScorerNNUE`, `PriceEstimatorNNUE`, `IntentAndSemanticNNUE`) em 3 threads paralelas e exporta `data/poe2_nnue.poe2nn` (`281.096` B, quantizado `int8`) + `data/poe2_kb.json` (`1.127`+ entradas com embeddings 64D).
- **Motor de inferência (`src/poe2_ai_advisor.nim`):** 100% `std/`, carrega `.poe2nn` e avalia itens/preços/intenções em CPU (< 2 ms).
- **Otimizador Stockfish (`src/stockfish_builder.nim` + `lua/stockfish_pob_bridge.lua`):** lê os dados reais do PoB2 `1.0` instalado localmente (`5.422` nós da árvore, `586` skills, `657` suportes, `1.346` bases, `404` uniques), cruza com `data/anoints.json`, `data/augments.json`, `poe.ninja` (WinHTTP nativo, **0 chamadas GGG**) e `P2NN v2`, otimiza e gera **5 builds campeãs** auditadas no próprio `CalcOffence`/`CalcDefence` do PoB2.
- **Banco unificado (`data/poe2_full_game_db.json`):** exportado automaticamente pelo otimizador.
- **Builds campeãs prontas (`builds/`):** `.xml`, `.pob.txt` (export code base64url+zlib validado em round-trip), `champions_report.json` e `EXPLICACAO_BUILDS.md`.

## Estrutura
```
src/      # Código Nim puro (0 deps externas, 0 Python, 0 OpenSSL)
lua/      # Bootstrap headless do PoB2 (MIT) e bridge auxiliar
data/     # poe2_nnue.poe2nn, poe2_kb.json, poe2_full_game_db.json, anoints, augments
builds/   # 5 builds campeãs (.xml + .pob.txt + EXPLICACAO_BUILDS.md)
tests/    # Suíte automatizada standalone
```

## Requisitos (Windows 10/11)
- [Nim 2.4+](https://nim-lang.org/) (`nim` no `PATH`)
- [Path of Building Community (PoE2)](https://github.com/PathOfBuildingCommunity/PathOfBuilding-PoE2) instalado (somente para rodar `stockfish_builder.exe`; o treinador e a inferência não precisam dele).

## Compilar
```powershell
nim c -d:release --opt:speed --mm:orc --passC:"-O3 -funroll-loops" -o:train_poe2_nnue.exe src\train_poe2_nnue.nim
nim c -d:release --opt:speed --mm:orc -o:stockfish_builder.exe src\stockfish_builder.nim
```

## Executar
```powershell
# 1. Gerar banco completo + 5 builds campeãs (PoB2 real + poe.ninja)
.\stockfish_builder.exe --repo-root . --out builds --export-db data\poe2_full_game_db.json --league "Standard" --budget-ex 50 --iters 25

# 2. Treinar / atualizar modelo NNUE P2NN v2 (~6 s, 0% GPU)
.\train_poe2_nnue.exe --repo-root . --out data

# 3. Rodar testes standalone
nim c -r --mm:orc tests\test_all.nim
```

## 5 Builds Campeãs Incluídas (`builds/`)
Veja detalhes completos, suportes ativos no PoB2, nótaveis, camadas defensivas, Anoint PT-BR (3 óleos) e runas em [`builds/EXPLICACAO_BUILDS.md`](builds/EXPLICACAO_BUILDS.md) e [`builds/champions_report.json`](builds/champions_report.json).

- `best_damage.{xml,pob.txt}` — Melhor base de dano
- `best_defense.{xml,pob.txt}` — Melhor defesa
- `easiest_play.{xml,pob.txt}` — Mais fácil de jogar
- `best_budget.{xml,pob.txt}` — Melhor custo-benefício (`<= 50 Ex`)
- `best_overall.{xml,pob.txt}` — Melhor geral

## Licença
MIT (com avisos de terceiros em [`LICENSE`](LICENSE)). Não afiliado à Grinding Gear Games.
