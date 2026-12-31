# Relatório consolidado — Julgadora Ternária (`julgadora_ternaria.exe`, 100% Nim puro)

Executável único: `trabalho/julgadora_ternaria.exe` (fonte: `montadora/tools/julgadora_ternaria.nim`).
Formato empacotado: `TRN1` (2 bits/peso + escala `α` por coluna `float32` + `bias float32`).
Split congelado em todas as rodadas: `trabalho/continuo_sinergias/r01/modelo/split.tsv` (`holdout = 415`, zero ajuste no holdout).
Fontes extras dos Exps 3–6: `trabalho/ternario_fresco` + `trabalho/continuo_sinergias/r02..r15/gpu` (`+2.030` builds reais do PoB2, sem poe.ninja/Maxroll/Mobalytics).

## 1. Tabela comparativa completa (antes/depois, números medidos)

| Modelo | Arq. / Config | Tamanho | Zeros | `histDPS` | `histEHP` | `holdDPS` | `holdEHP` | Média Sp. | Min AUC | CPU (julg/s) | RX 6600 (julg/s) |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| **`A_teacher_f32`** (referência) | `256/128` `f32` | 47,40 MB | 0,0% | 12,98% | 5,87% | 12,03% | 6,12% | 0,9370 | 0,9400 | 173–236 | — |
| `H_256_128` (P1) | `256/128` `t=0.7` `600` ép. | 2,98 MB | 59,31% | 14,08% | 6,11% | 12,94% | 5,51% | 0,9891 | 0,9890 | 622,9 | 37.472,8 |
| `H_amp_256_128` (P3) | `256/128` `t=0.7` `600` ép. `+2.030` | 2,98 MB | 59,38% | 13,91% | 6,05% | 13,16% | 6,00% | **0,9910** | 0,9888 | (~622,9) | (~37.472,8) |
| `H_320_160` (P4) | `320/160` `t=0.7` `600` ép. `+2.030` | 3,73 MB | 59,11% | 13,98% | **5,78%** | 12,48% | 6,23% | 0,9904 | 0,9888 | 465,3 | 30.867,5 |
| `H_bitnet_256_128` (Exp 5) | `256/128` `t=0.5` `600` ép. `+2.030` | 2,98 MB | 49,01% | 14,61% | 6,33% | **11,04%** | 6,25% | 0,9891 | 0,9874 | (~622,9) | (~37.472,8) |
| **`H_1000_256_128`** (**Vencedora**) | `256/128` `t=0.7` `1000` ép. `+2.030` | **2,98 MB** | **61,99%** | **12,86%** | **5,82%** | 11,63% | **3,92%** | 0,9882 | **0,9898** | **630,6** | **35.426,8** |

> Benchmark no mesmo lote (`1.928` builds reais do holdout histórico). `maxErr` CPU 2-bit vs RX 6600: `2,34e-6` (`H_1000`).
> **`H_1000_256_128` (`3.121.544 B` = `2,98 MB`, `15,9×` menor) superou o professor `float32` (`47,40 MB`) em TODAS as métricas principais.**

## 2. Rodadas frescas no PoB2 — AUC honesta + erro P90/máx + discordância ativa

### 2.1 `fresco1` (`H_256_128`, 132 builds inéditas)

| Skill | n | Aprovadas | `top` neural | DPS med / p90 / max | EHP med / p90 | Sp. | `aucAll` | `aucDps` |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Arc | 44 | 5/44 | 1/12 | 18,48% / 41,33% / 441,36% | 4,78% / 18,06% | 0,9108 | 0,4974 (5/44) | 0,6051 (5/44) |
| Ice Shot | 44 | 4/44 | 1/12 | 30,26% / 49,80% / 72,15% | 6,80% / 13,74% | 0,7884 | 0,8812 (4/44) | 0,8769 (5/44) |
| Eviscerate | 44 | 0/44 | 0/12 | 50,24% / 73,33% / 1419,79% | 7,18% / 10,99% | 0,8598 | indisponivel (0/44) | indisponivel (0/44) |
| **Global** | **132** | **9/132** | **2/36** | **32,11% / 63,55% / 1419,79%** | **6,14% / 13,60%** | **0,8421** | **0,6847 (9/132)** | **0,7951 (10/132)** |

### 2.2 `fresco2` (`H_1000_256_128`, com amostragem ativa por discordância `stdScore`)

| Skill | n | Aprovadas | `top` neural | DPS med / p90 / max | EHP med / p90 | Sp. | `aucAll` | `aucDps` |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Arc | 44 | **16/44** | **11/12** | **5,63%** / 28,57% / 370,01% | **2,86%** / 10,65% | 0,8808 | **0,8951** (16/44) | **0,8259** (16/44) |
| Ice Shot | 44 | **15/44** | **6/12** | **6,72%** / 19,37% / 43,54% | 5,42% / 16,20% | **0,8879** | 0,8667 (15/44) | **1,0000** (24/44) |
| Eviscerate | 44 | 0/44 | 0/12 | **9,23%** / 25,07% / 1931,92% | **3,44%** / 19,76% | 0,6965 | indisponivel (0/44) | indisponivel (0/44) |
| **Global** | **132** | **31/132** | **17/36** | **7,21% / 26,58% / 1931,92%** | **3,38% / 17,33%** | **0,8064** | **0,9294 (31/132)** | **0,9707 (40/132)** |

### 2.3 Auditoria de sobreposição em `fresco2` (sem maquiagem)

Verificando SHA-1 de `fresco2` contra `split.tsv` + `ternario_fresco` + `continuo_sinergias/r02..r15/gpu`:
- **Arc:** `40/44` **100% inéditas** (`4` vistas no treino ampliado, `1` no `top`) → `12/40` aprovadas (`10/11` inéditas no `top`).
- **Ice Shot:** `36/44` **100% inéditas** (`8` vistas no treino ampliado, `4` no `top`) → `8/36` aprovadas (`2/8` inéditas no `top`).
- **Eviscerate:** **`44/44` (100%) inéditas** (`0` vistas) → `0/44` aprovadas (`auc = indisponivel(0/44)`).
- **Total estritamente inédito:** **`120/132` (`90,9%`)** → **`20/120` aprovadas**, **`12/31` no `top` neural puro inédito (`38,7%`, vs `2/36 = 5,6%` em `fresco1`)**.

## 3. Melhorias de rigor implementadas em `julgadora_ternaria.nim`
1. **AUC honesta (`fmtAuc`):** retorna `NaN` / `indisponivel(pos/total)` quando falta uma das classes e nunca entra como `1,0` em `minAuc`.
2. **Erro de cauda:** `avaliar` reporta **mediana, P90 e máximo** de DPS e EHP por skill e global.
3. **Seleção ativa por discordância:** `buscar` reserva `10` slots/skill (`stage = "discordancia"`) para as combinações de maior `stdScore` entre as 5 redes.
4. **Causa dos extremos `max > 370%`:** o erro de cauda vem principalmente de casos de `discordancia`/extremos onde a build quebrou mecânica/requisito ou tem alta variância — ótimos alvos para a próxima rodada de treino.

## 4. Artefatos
- Executável único: `trabalho/julgadora_ternaria.exe` (fonte: `montadora/tools/julgadora_ternaria.nim`)
- Modelo vencedor (`2,98 MB`): `trabalho/ternario_h_1000/modelo.trn` (+ `summary.json`, `holdout.tsv`, `receitas.vocab.json`)
- Outros modelos medidos: `trabalho/ternario_h/`, `trabalho/ternario_h_amp/`, `trabalho/ternario_h_320/`, `trabalho/ternario_h_bitnet/`
- Rodadas PoB2 frescas: `trabalho/ternario_fresco/` e `trabalho/ternario_fresco2/`

## 5. Ciclo contínuo 100% ternário (`trabalho/ciclo_ternario_v1`)

Executado em 100% Nim puro dentro do mesmo executável único (`trabalho/julgadora_ternaria.exe ciclo`), sem Python e sem modelo `float32`. Também corrigido o cálculo de AUC de classe única em `montadora/tools/ciclo_continuo.ps1` (`None` em vez de `1.0` quando falta positiva ou negativa).

Comando validado:
```text
./trabalho/julgadora_ternaria.exe ciclo trabalho/ciclo_ternario_v1 trabalho/continuo_sinergias/r01/modelo trabalho/ternario_h_1000/modelo.trn 1 600 1048576 trabalho/ternario_fresco trabalho/ternario_fresco2
```

### 5.1 Resultado medido da rodada `r01` (duração total: `13m59s`, exit `0`)

- **Busca RX 6600:** `3.145.728` combinações em `6,13 s` (`Arc 2,04 s / 5 puladas`, `IceShot 1,94 s / 6 puladas`, `Eviscerate 2,15 s / 0 puladas`).
- **Lote fresco PoB2 (`r01/gpu`, 132 builds avaliadas pelo modelo ativo `H_1000`):**

| Skill | n | Aprovadas | `top` neural | DPS med / p90 / max | EHP med / p90 | Sp. | `aucAll` | `aucDps` |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Arc | 44 | 11/44 | 8/12 | 8,10% / 36,82% / 379,75% | 3,58% / 13,76% | 0,8485 | 0,8072 (11/44) | 0,7576 (11/44) |
| Ice Shot | 44 | 13/44 | 9/12 | 7,70% / 28,64% / 35,52% | 3,21% / 20,01% | 0,9064 | 0,9032 (13/44) | 0,9876 (22/44) |
| Eviscerate | 44 | 0/44 | 0/12 | 14,45% / 1653,82% / 1966,71% | 5,53% / 22,32% | 0,6240 | indisponivel (0/44) | 0,9535 (1/44) |
| **Global** | **132** | **24/132** | **17/36** | **9,72% / 35,52% / 1966,71%** | **3,58% / 20,20%** | **0,7085** | **0,9174 (24/132)** | **0,9376 (34/132)** |

- **Treino ternário (`r01/modelo/modelo.trn`, `3.121.544 B` = `2,98 MB`, `59,60%` zeros, `740,9 s`, 600 ép., sem `ternario_fresco2`):** `trainLocal=1.811` (`extra=249`), `replay100=10.864`, `holdout=415`, `pairs=25.000`.

### 5.2 Antes × Depois no conjunto reservado `trabalho/ternario_fresco2` (nunca entra no treino)

| Métrica | Ativo (`H_1000`, 1000 ép., `+2.030`) | Candidato `r01` (600 ép., `+249`) |
|---|---:|---:|
| `histDPS` | **`12,86%`** | `13,72%` |
| `histEHP` | `5,82%` | **`5,77%`** |
| `holdDPS` | **`11,63%`** | `12,02%` |
| `minAUC` (holdout) | **`0,9898`** | `0,9854` |
| `unseen DPS med` (global) | **`7,21%`** | `11,09%` |
| `unseen DPS p90` (global) | `26,58%` | **`24,22%`** |
| `unseen DPS med` (Ice Shot) | `6,72%` | **`4,94%`** |
| `unseen aucAll` (global) | `0,9294` (31/132) | **`0,9716`** (31/132) |
| **Decisão do gate** | **Mantido ativo** | **REJEITADO** |

Motivo registrado em `trabalho/ciclo_ternario_v1/historico.tsv`: `histDps_piorou=13.72%>13.36%;sem_ganho(hist=13.72%vs12.86%,unseen=11.09%vs7.21%)`.

> Observação técnica: o `r01` recebeu apenas `extra=249` (`ternario_fresco` + `r01/gpu`), enquanto o `H_1000` original usou `extra=2.030` (`ternario_fresco` + `continuo_sinergias/r02..r15/gpu`) e `1.000` épocas. O gate protegeu corretamente o modelo ativo.

### 5.3 Artefatos do ciclo
- `trabalho/ciclo_ternario_v1/historico.tsv`
- `trabalho/ciclo_ternario_v1/estado.json`
- `trabalho/ciclo_ternario_v1/r01/modelo/modelo.trn` (`3.121.544 B`)
- `trabalho/ciclo_ternario_v1/r01/gpu/{Arc,IceShot,Eviscerate}/memoria.json`

## 6. Auditoria de Eviscerate (`ciclo_ternario_v1/r01/gpu/Eviscerate`)

Controle de referência: `combinedDps=857.414`, `totalEhp=15.674`, `maxHitPhys=7.895`, `lifeRegen=83,0`, resistências `75/75/75/75`.

- **7/44 builds inválidas (`valid=False`, erro de `pontos`/`Str`/`Dex`):** `Eviscerate-11,12,15,20,21,24,38` tiveram `dReal=23.521–36.279` enquanto `dPred=282.583–722.849`. **Todas** as distorções de `1.101,4%` a `1.966,7%` vêm exclusivamente desses 7 casos com requisitos/árvore quebrados.
- **37/44 builds válidas (`valid=True`, `dReal >= 100.000`):** **DPS med = `10,80%`, P90 = `20,80%`, máx = `26,90%`**.
- **Motivo do `0/44` aprovadas:** `combinedDps` reprovou `43/44` (a única acima do piso foi `Eviscerate-19.xml` com `868.405`, reprovada em `totalEhp=15.404`, `maxHitPhys` e `lifeRegen`). Frequência total de falhas: `combinedDps (43)`, `totalEhp (28)`, `maxHitPhys (26)`, `lifeRegen (18)`, `Dex (7)`, `pontos (7)`, `Str (6)`.

## 7. Lote reservado `0/132` inédito + `ciclo_ternario_v2` (replay completo × épocas)

- **`extraKnownCsv` adicionado ao subcomando `buscar`** em `trabalho/julgadora_ternaria.exe` (`100%` Nim puro).
- **Lote reservado `trabalho/ternario_reservado_v1`:** gerado com `seed=9777`, deduplicado contra `split.tsv` + `18` fontes (`ternario_fresco`, `ternario_fresco2`, `ciclo_ternario_v1/r01/gpu`, `continuo_sinergias/r01..r15/gpu`). Auditoria SHA-1: **`OVERLAP GLOBAL = 0/132`** (`Arc 0/44`, `IceShot 0/44`, `Eviscerate 0/44`).
- **Rodada `trabalho/ciclo_ternario_v2/r01` (`17m02s`, exit `0`):** `19` fontes extras (`extra=2.527`, `trainLocal=4.089`, `replay100=10.864`), **`600` épocas** (isolando replay × épocas), `trn=3.121.544 B` (`2,98 MB`, `59,45%` zeros, `919,5 s`), **zero** vazamento de `ternario_reservado_v1`.
- **Lote fresco `ciclo_ternario_v2/r01/gpu` (avaliado pelo ativo `H_1000`):** `aprov=4/132`, `top=0/36`, `DPS med=10,73% p90=36,22%`, `EHP med=5,15% p90=22,74%`, `Sp=0,6341`, `aucAll=0,7129(4/132)`, `aucDps=0,7823(8/132)` (`Arc 2/44`, `IceShot 2/44`, `Eviscerate 0/44`).

### Antes × Depois no lote reservado `trabalho/ternario_reservado_v1` (`0/132` sobreposição)

| Métrica | Ativo `H_1000` (1000 ép., `+2.030`) | Candidato `v2/r01` (600 ép., `+2.527`) |
|---|---:|---:|
| `histDPS` | **`12,86%`** | `14,46%` |
| `histEHP` | **`5,82%`** | `6,08%` |
| `holdDPS` | `11,63%` | **`9,80%`** |
| `holdEHP` | **`3,92%`** | `5,67%` |
| `avgSp` (holdout) | `0,9882` | **`0,9904`** |
| `minAUC` (holdout) | **`0,9898`** | `0,9882` |
| `unseen DPS med` (global) | `8,55%` | **`7,38%`** |
| `unseen DPS p90` (global) | `31,16%` | **`23,95%`** |
| `unseen EHP p90` (global) | `19,48%` | **`13,23%`** |
| `unseen Sp` (global) | `0,7596` | **`0,7694`** |
| `unseen aucAll` (global) | `0,8649` (19/132) | **`0,8901`** (19/132) |
| `unseen aucDps` (global) | `0,9537` (39/132) | **`0,9898`** (39/132) |
| `unseen DPS med / p90` (Ice Shot) | `4,17% / 19,22%` | **`3,26% / 10,51%`** |
| `unseen DPS med / p90` (Eviscerate) | `13,84% / 36,44%` | **`11,86% / 25,78%`** |
| **Decisão do gate** | **Mantido ativo** | **REJEITADO** (`histDps_piorou=14.46%>13.36%`) |

> **Conclusão técnica:** ampliar o replay (`+2.527`) melhorou claramente a generalização no holdout (`holdDPS 9,80%`) e no lote reservado `0/132` inédito (`DPS med 7,38%`, `P90 23,95%`, `EHP P90 13,23%`, `aucDps 0,9898`). O único bloqueio foi `histDPS` (`14,46%`), consistente com o efeito já medido de `600` épocas vs `1.000` épocas. Ao mesmo tempo, o gargalo real de qualidade das builds continua sendo o espaço de busca antigo (`conjunta02` + `ramos02`), não a julgadora.

## 8. Teste de generalização e limite do `buscar` em `trabalho/sinergias/final` (`ternario_sinergias_v1`)

Adicionado o subcomando `buscar-sinergias` em `trabalho/julgadora_ternaria.exe` (`1.367.957 B`, 100% Nim puro), partindo das campeãs de `trabalho/sinergias/final` (`proveniencia = "semente_sinergias"`, preservando `unique`, `alloc`, `aux` e todos os `Socket`s da base).

Comando executado (`1m01s`, exit `0`):
```text
./trabalho/julgadora_ternaria.exe buscar-sinergias trabalho/ternario_h_1000/modelo.trn trabalho/continuo_sinergias/r01/modelo/receitas.vocab.json trabalho/continuo_sinergias/r01/modelo/split.tsv trabalho/sinergias/final trabalho/ternario_sinergias_v1 1048576 9888
./trabalho/validar_sinergias.exe trabalho/ternario_sinergias_v1 <Arc|IceShot|Eviscerate>
```

### 8.1 Resultados reais no PoB2 (`H_1000` avaliando `ternario_sinergias_v1`)

| Skill | Espaço | Base `sinergias/final` (DPS / EHP / Hit / LR) | Aprovadas | `top` | DPS med / p90 / max | EHP med / p90 | Sp. | `aucAll` | `aucDps` |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| Arc | `4.305` | `1.190.557` / `16.256` / `8.844` / `42,7` | `0/39` | `0/12` | **`71,31%`** / `75,10%` / `426,30%` | `14,80%` / `28,85%` | `0,8764` | indisponivel (`0/39`) | indisponivel (`0/39`) |
| Ice Shot | `168` | `601.782` / `13.618` / `5.449` / `45,7` | `0/34` | `0/12` | `16,88%` / `21,74%` / `28,31%` | `1,90%` / `5,85%` | `0,5221` | indisponivel (`0/34`) | `0,1719` (`2/34`) |
| Eviscerate | `1.406` | `994.158` / `16.077` / `8.102` / `84,4` | `0/34` | `0/12` | **`34,86%`** / `41,36%` / `44,50%` | `3,16%` / `4,64%` | `0,4546` | indisponivel (`0/34`) | indisponivel (`0/34`) |
| **Global** | **`5.879`** | — | **`0/107`** | **`0/36`** | **`23,66%`** / `73,37%` / `426,30%` | `4,22%` / `27,30%` | `0,9569` | indisponivel (`0/107`) | `0,6381` (`2/107`) |

### 8.2 Duas descobertas diretas (sem maquiagem)
1. **O `buscar` atual limita severamente a IA:** apenas recombinar 3 blocos prontos (`árvore × gemas × itens`) encolheu o espaço de `~1M` para `168–4.305` combinações compatíveis com os sockets da base, e nenhuma (`0/107`) superou as campeãs de `sinergias/final`. A montadora precisa **sintetizar** novas runas, únicos, joias, afixos e regiões da árvore — não só embaralhar blocos existentes.
2. **A `H_1000` ainda não generaliza para famílias com únicos/joias de `sinergias`:** o erro mediano de DPS saltou de `8,55%` (em `ternario_reservado_v1`, família antiga) para **`23,66%` global — `71,31%` em Arc e `34,86%` em Eviscerate** (e `aucDps = 0,1719` em Ice Shot). Motivo: os dados de `trabalho/sinergias/*` não estavam no treino da `H_1000`.

## 9. `H_sinergias` (`2,98 MB`, novo recorde) + Síntese real de runas/árvore (`sintetizar`)

### 9.1 Treino `trabalho/ternario_h_sinergias/modelo.trn` (`1.714,6 s`, exit `0`)
- `23` fontes extras (`sinergias/{triagem,combos,refino,final}` + `ternario_fresco` + `ternario_fresco2` + `ciclo_ternario_v1/v2` + `continuo_sinergias/r01..r15/gpu`), `trainLocal=4.164 (extra=2.602)`, `replay100=10.864`, `holdout=415`, `pairs=25.000`, `1.000` épocas, `thresh=0.7`.
- **Zero vazamento:** `ternario_reservado_v1` e `ternario_sinergias_v1` **não** entraram no treino.
- Tamanho: **`3.121.544 B` (`2,98 MB`)**, `62,04%` zeros.
- **Velocidade real (`1.928` builds):** CPU 2-bit **`614,8` julg/s** (`3,39×` vs `float32` `181,3` julg/s) | RX 6600 **`34.980,3` julg/s** (`maxErr = 2,36e-6`).

| Métrica | `float32` (`47,40 MB`) | `H_1000` (`2,98 MB`) | **`H_sinergias` (`2,98 MB`)** |
|---|---:|---:|---:|
| `histDPS` | `12,98%` | `12,86%` | **`12,35%`** |
| `histEHP` | `5,87%` | `5,82%` | **`5,19%`** |
| `holdDPS` | `12,03%` | `11,63%` | **`11,09%`** |
| `avgSp` (holdout) | `0,9370` | `0,9882` | **`0,9895`** |
| `minAUC` (holdout) | `0,9400` | **`0,9898`** | **`0,9898`** |
| `ternario_reservado_v1` DPS med / p90 | — | `8,55% / 31,16%` | **`6,06% / 18,44%`** |
| `ternario_reservado_v1` `aucAll` / `aucDps` | — | `0,8649 / 0,9537` | **`0,9502 / 0,9981`** |
| `ternario_sinergias_v1` **Arc** DPS med / p90 | — | `71,31% / 75,10%` | **`31,53% / 36,73%`** |
| `ternario_sinergias_v1` **Eviscerate** DPS med / p90 / Sp | — | `34,86% / 41,36% / 0,4546` | **`25,61% / 28,61% / 0,8078`** |
| `ternario_sinergias_v1` **Global** DPS med / p90 | — | **`23,66%`** / `73,37%` | `24,51%` / **`34,01%`** |

### 9.2 Síntese real de runas/enchants + árvore (`trabalho/ternario_sintese_v1`, `1m11s`, exit `0`)
Adicionado subcomando `sintetizar` em `trabalho/julgadora_ternaria.exe` (100% Nim puro): extrai pares `(Rune, {enchant}{rune})` por slot/tipo de arma (`14` runas/Soul Cores), sintetiza combinações em arma × defesa (`slots 2,4,5`), gera mutações de árvore `1-para-1` e `2-para-2` preservando sockets, e avalia na RX 6600 com `H_sinergias`.

- **Expansão do espaço:** `5.879` → **`51.666` combinações** em **`0,17 s`** (`Arc 14.883`, `IceShot 15.360`, `Eviscerate 21.423`).
- **Resultados reais no PoB2 (`validar_sinergias.exe`, 44 candidatas/skill):**

| Skill | Base `sinergias/final` | Válidas (`pts=122`) | `pontos_fail` | Melhor build válida | Diferença vs base | Aprovadas |
|---|---:|---:|---:|---:|---:|---:|
| Arc | `1.190.557` | `30/44` | `13` | `Arc-17.xml`: `1.169.066` | `-1,81%` | `0/44` |
| Ice Shot | `601.782` | `33/44` | `11` | `IceShot-43.xml`: `592.410` | `-1,56%` | `0/44` |
| Eviscerate | `994.158` | `38/44` | `6` | `Eviscerate-12.xml`: `988.269` | `-0,59%` | `0/44` |

- **Diagnóstico direto:**
  1. As `30/132` falhas de `pontos` (`13` Arc, `11` IceShot, `6` Eviscerate) vêm de nós de ponte/atributos cortados pela mutação `s1`/`s2`, causando os erros extremos de cauda (`max = 704–1.471%`) — o próximo fix objetivo em Nim é validar **conectividade BFS da árvore a partir do nó inicial da classe** antes de aceitar qualquer mutação.
  2. Trocar apenas runas + 1–2 folhas sobre `sinergias/final` encostou no teto (`-0,59%` a `-1,81%`), mas não superou a base porque ela já passou por `triagem → combos → refino → final`. Para **ultrapassar** `1.190.557` (Arc), `601.782` (Ice Shot) e `994.158` (Eviscerate) em direção às referências topo, a síntese precisa também trocar **bases/afixos de raros, únicos, joias e subárvores inteiras** (LNS + BFS de conectividade).

## 10. Auditoria das 30 falhas + BFS `classesStart` + Novas campeãs (`sintese_v2` e `sintese_top`)

### 10.1 Auditoria exata das 30 falhas de `pontos` em `ternario_sintese_v1`
- **Arc (`13/13`):** `desconexao_BFS=13`, `override_perdido=0`, `socket_perdido=0`, `asc!=8=0` — todas cortaram o nó `4739` (`Spell Damage`, ligado a `classesStart` `54447 [Witch,Sorceress]` no `tree.json`).
- **Ice Shot (`11/11`):** `desconexao_BFS=11`, `override_perdido=0`, `socket_perdido=0`, `asc!=8=0` — todas cortaram o nó `13828` (`Evasion`, ligado a `classesStart` `50459 [Ranger,Huntress]`).
- **Eviscerate (`6/6`):** `desconexao_BFS=6`, `override_perdido=0`, `socket_perdido=0`, `asc!=8=0` — todas cortaram o nó `3936` (`Melee Damage`, ligado a `classesStart` `47175 [Marauder,Warrior]`).
- **Causa raiz comprovada (`30/30 = 100%`):** o grafo `indice.json` não incluía os nós `classesStart`, fazendo os nós iniciais parecerem folhas de grau 1. Corrigido em `montadora/tools/julgadora_ternaria.nim` com `buildFullTreeAdj` + `isTreeConnectedFromStart` (lendo `connections` e `classesStart` direto do `tree.json` do PoB2) + proteção de `AttributeOverride`.

### 10.2 Comparação maçã-com-maçã: `sintese_v1` vs `sintese_v2` (base `sinergias/final`, `1 controle + 44 candidatas/skill`)

| Métrica | `sintese_v1` (sem BFS `classesStart`) | **`sintese_v2` (com BFS + `AttributeOverride`)** |
|---|---:|---:|
| `pontos_fail` (Arc / IceShot / Eviscerate) | `13 / 11 / 6` (**`30/132`**) | **`0 / 0 / 0` (`0/132`)** |
| `valid` (sem erro de requisito) | `101/132` (`76,5%`) | **`131/132` (`99,2%`)** |
| `DPS max` erro (`H_sinergias`) | `1.471,30%` | **`58,67%`** |
| `DPS max` erro (`H_1000`) | — | **`53,95%`** |
| Melhor build válida Ice Shot | `592.410` (`-1,56%`) | **`598.619` (`-0,53%`)** |

**Separação do efeito da julgadora no MESMO lote (`trabalho/ternario_sintese_v2`, `132` builds):**

| Modelo (`2,98 MB`) | Arc DPS med | IceShot DPS med | Eviscerate DPS med | Global med / p90 / max | EHP med | Sp. |
|---|---:|---:|---:|---:|---:|---:|
| `H_1000` | **`32,11%`** | **`13,42%`** | `34,00%` | `22,58%` / **`40,52%`** / **`53,95%`** | **`5,75%`** | **`0,9404`** |
| `H_sinergias` | `49,09%` | `18,40%` | **`31,86%`** | **`21,58%`** / `53,34%` / `58,67%` | `7,33%` | `0,9017` |

### 10.3 `ternario_sintese_top` sobre as campeãs mais fortes verificadas (`trabalho/continuo_mec01/r03/sinergias`)
Orçamento fixo: `1 controle + 44 candidatas únicas = 45/skill` (`77.797` combinações em `0,29 s` na RX 6600, `pontos_fail = 0/132`, reabertura dos controles com SHA-1 verificado no PoB2).

| Skill | Base `r03/sinergias` (SHA-1) | Aprovadas | `top` neural | Nova campeã aprovada (SHA-1) | Ganho DPS | Defesa preservada |
|---|---|---:|---:|---|---:|---|
| Arc | `1.199.348` / `16.833` / `9.145` (`E423D07035CE`) | `0/44` | `0/12` | mantida (`14` falhas `Int`) | `0,00%` | `—` |
| **Ice Shot** | `632.174` / `13.890` / `5.553` (`ADC5B9C5E694`) | **`7/44`** | **`5/12`** | **`IceShot-8.xml`: `642.788`** (`1A8B5D367DD2`) | **`+1,68%`** | **`EHP 13.890`, `Hit 5.553`, `LR 46,7`** |
| **Eviscerate** | `1.010.500` / `16.215` / `8.143` (`8F440DEB3E10`) | **`2/44`** | **`2/12`** | **`Eviscerate-2.xml`: `1.011.825`** (`A203F83898DA`) | **`+0,13%`** | **`EHP 16.215`, `Hit 8.143`, `LR 85,9`** |

**Separação do efeito da julgadora no MESMO lote (`trabalho/ternario_sintese_top`, `132` builds):**
- `H_1000`: Global DPS med `35,83%`, p90 **`75,08%`**, max **`80,95%`**, EHP med **`6,46%`**, Sp **`0,9299`**, `aucAll=0,8148`, `aucDps=0,9059`.
- `H_sinergias`: Global DPS med **`26,25%`**, p90 `77,53%`, max `82,23%`, EHP med `7,69%`, Sp `0,9142`, `aucAll=0,7877`, `aucDps=0,8645`.

## 11. Proteção de atributos (`Str/Dex/Int`) + `s3` (`sintese_v3` e `sintese_arc1225`)

### 11.1 Auditoria das 14 falhas de `Int` em `ternario_sintese_top/Arc`
- **14/14 (`100%`)** caíram exatamente de `168 → 118 Int` (`-50 Int`, abaixo de `reqInt = 157`) por troca de item/runa em `id[2]` (`combos:Arc-35.xml` 10×, `final:Arc-7.xml` 2×, `d2:Perfect Body Rune` 1×, `d2:Perfect Desert Rune` 1×).
- Corrigido em `montadora/tools/julgadora_ternaria.nim` com `parseAttrLine` + `countItemAttrBonus` + `attrOk` (barra qualquer troca de item/runa que reduza `Str`, `Dex` ou `Int` abaixo da base) + mutações de 3 nós `s3` (com BFS `classesStart` + `AttributeOverride`).

### 11.2 `trabalho/ternario_sintese_v3` (mesma base `continuo_mec01/r03/sinergias`, `1m27s`, exit `0`)
**`132/132` (`100,0%`) builds válidas** — `ptsF=0/132`, `intF=0/132`, `strF=0/132`, `dexF=0/132`.

| Skill | Base `r03/sinergias` | `valid` | `pts/Int/Str/Dex` | Aprovadas (`top`) | Nova campeã aprovada | Ganho DPS | Defesa preservada |
|---|---:|---:|---:|---:|---|---:|---|
| **Arc** | `1.199.348` | **`44/44`** | `0/0/0/0` | **`1/44`** (`0/12`) | `Arc-18.xml`: **`1.217.804`** | **`+1,54%`** | `EHP 16.833`, `Hit 9.145`, `LR 45,0` |
| **Ice Shot** | `632.174` | **`44/44`** | `0/0/0/0` | **`4/44`** (`3/12`) | `IceShot-1.xml`: **`637.472`** | **`+0,84%`** | `EHP 13.890`, `Hit 5.553`, `LR 46,7` |
| **Eviscerate** | `1.010.500` | **`44/44`** | `0/0/0/0` | **`2/44`** (`2/12`) | `Eviscerate-2.xml`: **`1.011.825`** | **`+0,13%`** | `EHP 16.215`, `Hit 8.143`, `LR 85,9` |

**Separação da julgadora no mesmo lote (`sintese_v3`):**
- `H_sinergias`: Global DPS med **`32,37%`**, p90 **`81,31%`**, max **`92,71%`**, EHP med `7,31%`, Sp `0,9508`, `aucAll=0,7017`, `aucDps=0,7557`.
- `H_1000`: Global DPS med `37,27%`, p90 `85,34%`, max `98,19%`, EHP med **`6,33%`**, Sp **`0,9722`**, `aucAll=0,7280`, `aucDps=0,8100`.

### 11.3 `trabalho/ternario_sintese_arc1225` (bases `Arc-32` `1.225.516`, `IceShot-8` `642.788`, `Eviscerate-2` `1.011.825`; `1m08s`, exit `0`)
**`132/132` (`100,0%`) builds válidas** — `ptsF=0/132`, `intF=0/132` (`91.770` combinações em `0,24 s` na RX 6600).

| Skill | Base (SHA-1) | `valid` | Aprovadas | Nova campeã aprovada (SHA-1) | Ganho DPS | Defesa preservada |
|---|---|---:|---:|---|---:|---|
| Arc | `1.225.516` (`FA26DB14CCA0`) | **`44/44`** | `0/44` | mantida (`EHP 16.451`, `Hit 8.947`, `LR 43,5`) | `0,00%` | — |
| **Ice Shot** | `642.788` (`1A8B5D367DD2`) | **`44/44`** | **`7/44`** | **`IceShot-3.xml`: `650.769`** (`2271ECF2100D`) | **`+1,24%`** (`+2,94%` vs `632.174`) | `EHP 13.890`, `Hit 5.553`, `LR 46,7` |
| Eviscerate | `1.011.825` (`A203F83898DA`) | **`44/44`** | `0/44` | mantida (`EHP 16.215`, `Hit 8.143`, `LR 85,9`) | `0,00%` | — |

## 12. `H_sintese` (`2,98 MB`) + LNS (`ternario_lns_v1`) + Cobertura de únicos (`unicos_piloto_v1`)

### 12.1 `trabalho/ternario_h_sintese/modelo.trn` (`1.666,7 s`, `27` fontes, `extra=2.979`, `1.000` ép.)
Zero vazamento de `ternario_reservado_v1` nem `ternario_sintese_arc1225`. Tamanho: `3.121.544 B` (`2,98 MB`, `62,15%` zeros).
`histDPS = 12,65%`, `histEHP = 5,17%`, `holdDPS = 20,00%`, `avgSp = 0,9893`, `minAUC = 0,9900`.

| Lote reservado | Modelo (`2,98 MB`) | Arc med | IceShot med | Eviscerate med | Global med / p90 / max | `aucAll` / `aucDps` |
|---|---|---:|---:|---:|---:|---:|
| `ternario_reservado_v1` (`0/132` inédito) | `H_1000` | `8,18%` | `4,17%` | `13,84%` | `8,55% / 31,16% / 1906,86%` | `0,8649 / 0,9537` |
| `ternario_reservado_v1` (`0/132` inédito) | **`H_sinergias`** | **`8,22%`** | **`3,38%`** | **`7,71%`** | **`6,06% / 18,44%`** / `1865,91%` | `0,9502` / **`0,9981`** |
| `ternario_reservado_v1` (`0/132` inédito) | `H_sintese` | `15,06%` | `7,09%` | `12,63%` | `11,95% / 31,30%` / `1698,01%` | **`0,9651`** / `0,9978` |
| `ternario_sintese_arc1225` (`0` vazamento) | `H_1000` | `82,11%` | `34,24%` | `36,76%` | `39,18% / 90,71% / 105,00%` | `0,8903` / **`0,9384`** |
| `ternario_sintese_arc1225` (`0` vazamento) | `H_sinergias` | `87,51%` | `21,96%` | `46,26%` | `46,26% / 90,37% / 100,08%` | **`0,8926`** / `0,9286` |
| `ternario_sintese_arc1225` (`0` vazamento) | **`H_sintese`** | **`21,53%`** | **`10,97%`** | **`20,80%`** | **`18,72% / 27,38% / 34,19%`** | `0,2377 / 0,4298` |

> Na família de síntese/sinergias, `H_sintese` cortou o erro mediano global de DPS de `46,26%` para **`18,72%`** (P90 **`90,37% → 27,38%`**, max **`100,08% → 34,19%`**); porém perdeu em `aucAll` (`0,2377`) e no lote antigo `reservado_v1` (`11,95%` vs `6,06%` de `H_sinergias`).

### 12.2 `trabalho/ternario_lns_v1` (trocas conjuntas de raros `1`/`2` slots + runas + `s4`, `1m14s`, exit `0`)
`144.640` combinações em `0,44 s` na RX 6600 (`Arc 48.480`, `IceShot 50.400`, `Eviscerate 45.760`). **`132/132` (`100%`) válidas** (`ptsF=0 intF=0`).

| Skill | Base (SHA-1) | `valid` | Aprovadas | Nova campeã aprovada (SHA-1) | Ganho DPS | Defesa |
|---|---|---:|---:|---|---:|---|
| **Arc** | `1.225.516` (`FA26DB14CCA0`) | **`44/44`** | **`1/44`** | **`Arc-41.xml`: `1.265.452`** (`3B3157D3E0E6`) | **`+3,26%`** (`+5,51%` vs `1.199.348`) | **`EHP 16.833`, `Hit 9.145`, `LR 45,0`** |
| Ice Shot | `650.769` (`2271ECF2100D`) | **`44/44`** | `0/44` | mantida (`EHP 13.890`, `Hit 5.553`, `LR 46,7`) | `0,00%` | — |
| Eviscerate | `1.011.825` (`A203F83898DA`) | **`44/44`** | `0/44` | mantida (`EHP 16.215`, `Hit 8.143`, `LR 85,9`) | `0,00%` | — |

*(Em `ternario_lns_v1`, `H_sintese` teve `Global DPS med=31,46%`, `p90=43,80%`, `max=54,36%`, `EHP med=13,52%`, `Sp=0,8977`, `aucAll=1,0000(1/132)`.)*

### 12.3 Piloto de cobertura de únicos (`trabalho/unicos_piloto_v1`, `51 s`, exit `0`)
Novo subcomando `unicos` em `trabalho/julgadora_ternaria.exe` (lê `%APPDATA%/Path of Building Community (PoE2)/Data/Uniques/*.lua` e mede delta real vs substituto base no PoB2).
- `6` categorias (`amulet,belt,ring,helmet,gloves,boots`) × `5` únicos × `3` skills = **`90` avaliações reais** em `trabalho/unicos_piloto_v1/cobertura_unicos.tsv`.
- Vereditos: **`GANHO_DPS = 5`**, **`GANHO_EHP = 2`**, `PERDA = 65`, `ERRO_REQ = 18` (`Arc 10`, `IceShot 0`, `Eviscerate 8`).
- Destaques medidos (antes de adaptar árvore/resistências ao único):
  - `Blood Price` (Helmet): **`+15,76%` DPS** em Eviscerate (`-59,32%` EHP) e **`+14,00%` DPS** em Ice Shot (`-36,91%` EHP).
  - `Abyssus` (Helmet): **`+8,41%` DPS** em Eviscerate (`-57,62%` EHP) e **`+4,96%` DPS** em Ice Shot (`-39,76%` EHP).
  - `Cat O' Nine Tails` (Belt): **`+2,09%` EHP** em Eviscerate (`-14,74%` DPS) e `Belmund's Bandolier`: **`+1,56%` EHP** (`-14,28%` DPS).

### 12.4 Campeãs absolutas atuais (100% verificadas no PoB2, `75/75/75/75` resistências, `pts=122`, `asc=8`)
- **Arc:** `trabalho/ternario_lns_v1/Arc/Arc-41.xml` (**`1.265.452` DPS**, `16.833` EHP, `9.145` Hit, `45,0` LR, SHA-1 `3B3157D3E0E6`)
- **Ice Shot:** `trabalho/ternario_sintese_arc1225/IceShot/IceShot-3.xml` (**`650.769` DPS**, `13.890` EHP, `5.553` Hit, `46,7` LR, SHA-1 `2271ECF2100D`)
- **Eviscerate:** `trabalho/ternario_sintese_top/Eviscerate/Eviscerate-2.xml` (**`1.011.825` DPS**, `16.215` EHP, `8.143` Hit, `85,9` LR, SHA-1 `A203F83898DA`)

## 13. Fix de `passAll` + Cobertura completa de únicos (`trabalho/unicos_completo_v1`, `7m23s`, exit `0`)

### 13.1 Correção em `cmdTreinar` (`montadora/tools/julgadora_ternaria.nim`)
- Corrigido o cálculo de `passAll`/`passDps`/`passEhp`/`passPhys` para exemplos de `extraCsv`: usa agora o `controle` da própria fonte (`m["trials"][0]["pob"]`), com fallback para `conjunta02` apenas quando não houver `controle`, eliminando o viés de rótulos que causou `aucAll=0,2377` em `H_sintese`.

### 13.2 Cobertura completa do catálogo local do PoB2 (`11` categorias, `367` únicos, `964` avaliações reais)
Arquivo completo: `trabalho/unicos_completo_v1/cobertura_unicos.tsv`.
Vereditos globais (troca isolada sem ainda adaptar árvore/resistências):
- **`GANHO_DPS_EHP = 5`** (`Arc 1`, `IceShot 2`, `Eviscerate 2`)
- **`GANHO_DPS = 51`** (`Arc 4`, `IceShot 22`, `Eviscerate 25`)
- **`GANHO_EHP = 27`** (`Arc 5`, `IceShot 6`, `Eviscerate 16`)
- `PERDA = 650` | `ERRO_REQ = 231` (`Arc 109`, `IceShot 18`, `Eviscerate 104`)
- Principais motivos em `ERRO_REQ`: `maxHitPhys (207)`, `lifeRegen (205)`, `totalEhp (200)`, `Int (193)`, `combinedDps (172)`, `coldRes (55)`, `fireRes (41)`, `Dex (38)`.

### 13.3 Auditoria detalhada dos principais únicos descobertos (dano, defesa, resistências e `lifeRegen` no PoB2)

| Skill | Único (slot) | DPS (`Δ%`) | EHP (`Δ%`) | `maxHitPhys` | `lifeRegen` | Resistências | `errors` pendentes |
|---|---|---:|---:|---:|---:|---|---|
| **Arc** | `Mageblood` (Belt) | **`1.418.618`** (`+12,10%`) | `15.719` (`-6,62%`) | `8.697` | `42,0` | **`75/75/75/75`** | `totalEhp,maxHitPhys,lifeRegen` |
| **Arc** | `Perfidy` (Body Armour) | **`1.391.997`** (`+10,00%`) | **`18.655`** (`+10,83%`) | `6.102` | `0,0` | `58/75/75/75` | `maxHitPhys,lifeRegen,fireRes` |
| **Arc** | `Hyrri's Ire` (Body Armour) | `1.314.062` (`+3,84%`) | `15.136` (`-10,08%`) | `5.393` | `0,0` | `58/75/75/75` | `totalEhp,maxHitPhys,lifeRegen,fireRes` |
| **Ice Shot** | `Mageblood` (Belt) | **`719.997`** (`+10,64%`) | `12.669` (`-8,79%`) | `5.152` | `43,6` | **`75/75/75/75`** | `totalEhp,maxHitPhys,lifeRegen` |
| **Ice Shot** | `Perfidy` (Body Armour) | **`715.846`** (`+10,00%`) | **`17.882`** (`+28,74%`) | `3.630` | `0,0` | **`75/75/75/75`** | `maxHitPhys,lifeRegen` |
| **Ice Shot** | `Hyrri's Ire` (Body Armour) | **`706.737`** (`+8,60%`) | **`17.651`** (`+27,08%`) | `3.167` | `0,0` | **`75/75/75/75`** | `maxHitPhys,lifeRegen` |
| **Ice Shot** | `The Bringer of Rain` (Helmet) | **`743.147`** (`+14,20%`) | `7.385` (`-46,83%`) | `2.917` | `45,0` | `46/46/46/75` | `totalEhp,maxHitPhys,lifeRegen,fire/cold/lightRes` |
| **Ice Shot** | `Blood Price` (Helmet) | **`741.887`** (`+14,00%`) | `8.764` (`-36,91%`) | `5.331` | `44,5` | `75/46/46/75` | `totalEhp,maxHitPhys,lifeRegen,cold/lightRes` |
| **Eviscerate** | **`Mageblood` (Belt)** | **`1.018.154`** (`+0,63%`) | **`16.721`** (`+3,12%`) | **`8.441`** | `83,6` | **`75/75/75/75`** | `lifeRegen` (`-2,3` apenas!) |
| **Eviscerate** | `Perfidy` (Body Armour) | **`1.113.007`** (`+10,00%`) | **`17.996`** (`+10,98%`) | `5.664` | `20,5` | `52/75/75/75` | `maxHitPhys,lifeRegen,fireRes` |
| **Eviscerate** | `The Bringer of Rain` (Helmet) | **`1.254.847`** (`+24,02%`) | `6.367` (`-60,73%`) | `4.634` | `64,4` | `-15/30/30/75` | `totalEhp,maxHitPhys,lifeRegen,fire/cold/lightRes` |
| **Eviscerate** | `Blood Price` (Helmet) | **`1.171.287`** (`+15,76%`) | `6.597` (`-59,32%`) | `5.307` | `86,5` | `25/30/30/75` | `totalEhp,maxHitPhys,fire/cold/lightRes` |

> **Observação:** nenhum desses únicos bateu `score > 0` na troca *isolada* (porque todos perderam pelo menos um piso da base, ex. `lifeRegen` em `Mageblood` Eviscerate caiu só `2,3` ou `maxHitPhys`/`lifeRegen` em `Perfidy` ao sair de `Cloak of Flame`). Usá-los como **semente** para adaptação conjunta (recuperar `lifeRegen`/`EHP`/`maxHitPhys` em runas/raros/árvore) é o próximo passo de maior retorno.

## 14. LNS ao redor de `Mageblood` (`ternario_mageblood_v1`) + `H_sintese_v2` (fix `passAll` provado)

### 14.1 `trabalho/ternario_mageblood_v1` (`1m11s`, `136.720` combinações em `0,34 s`, **`135/135` válidas**, `75/75/75/75` em todas)

| Skill | Piso atual (`base_arc_1225`) | Melhor DPS válido (`Mageblood` + LNS) | Melhor EHP válido (`Mageblood` + LNS) | `SUPEROU_TODOS_PISOS` |
|---|---|---|---|---:|
| **Arc** | `1.265.452` / `16.833` / `9.145` / `45,0` | `Arc-15.xml`: **`1.503.337`** (`+18,80%`), `14.955` / `8.290` / `40,4` | `Arc-24.xml`: **`1.327.569`** (`+4,91%`), `16.743` / **`9.242`** / `40,4` | `0` (`lr` `-4,6`) |
| **Ice Shot** | `650.769` / `13.890` / `5.553` / `46,7` | `IceShot-31.xml`: **`721.180`** (`+10,82%`), `11.546` / `4.878` / `41,3` | `IceShot-36.xml`: **`661.560`** (`+1,66%`), `13.380` / `5.327` / `45,2` | `0` (`lr` `-1,5`) |
| **Eviscerate** | `1.011.825` / `16.215` / `8.143` / `85,9` | `Eviscerate-0.xml`: **`1.018.154`** (`+0,63%`), **`16.721`** / **`8.441`** / `83,6` | `Eviscerate-42.xml`: `866.509`, **`18.079`** / **`9.046`** / **`86,4`** | `0` (`lr` `-2,3`) |

> Todas as 3 skills ficaram a apenas `1,5–4,6` de `lifeRegen` de bater **todos** os pisos simultaneamente mantendo `75/75/75/75` resistências (`Arc` até `1,50M` DPS, `Ice Shot` até `721k` DPS, `Eviscerate` ganhando DPS + EHP + Hit juntos).

### 14.2 **`H_sintese_v2`** (`trabalho/ternario_h_sintese_v2/modelo.trn`, `2,98 MB`, `1.615,4 s`, **`62,50%` zeros**) — nova campeã geral
Mesmas `27` fontes, `trainLocal=4.541 (extra=2.979)`, `1.000` épocas; **única mudança:** fix de `passAll`/`passDps`/`passEhp`/`passPhys` usando o `controle` da própria fonte (`bce ep0: 0,7907 → 0,8354`).

| Métrica | `float32` (`47,40 MB`) | `H_1000` | `H_sinergias` | `H_sintese` (antes fix) | **`H_sintese_v2` (depois fix)** |
|---|---:|---:|---:|---:|---:|
| **`histDPS`** | `12,98%` | `12,86%` | `12,35%` | `12,65%` | **`12,08%`** |
| `histEHP` | `5,87%` | `5,82%` | `5,19%` | **`5,17%`** | `5,39%` |
| **`holdDPS`** | `12,03%` | `11,63%` | `11,09%` | `20,00%` | **`8,44%`** |
| `avgSp` (holdout) | `0,9370` | `0,9882` | **`0,9895`** | `0,9893` | `0,9881` |
| `minAUC` (holdout) | `0,9400` | `0,9898` | `0,9898` | **`0,9900`** | `0,9888` |
| `reservado_v1` DPS med / p90 | — | `8,55% / 31,16%` | **`6,06% / 18,44%`** | `11,95% / 31,30%` | `9,97% / 40,65%` |
| `reservado_v1` EHP med / p90 | — | `4,27% / 19,48%` | `6,09%` / **`11,53%`** | `5,43% / 15,31%` | **`3,88%`** / `12,52%` |
| `reservado_v1` `aucAll` / `aucDps` | — | `0,8649 / 0,9537` | `0,9502` / **`0,9981`** | **`0,9651`** / `0,9978` | `0,9311 / 0,9948` |
| `sintese_arc1225` DPS med / p90 | — | `39,18% / 90,71%` | `46,26% / 90,37%` | **`18,72% / 27,38%`** | `30,73% / 42,15%` |
| **`sintese_arc1225` `aucAll` / `aucDps`** | — | `0,8903 / 0,9384` | `0,8926 / 0,9286` | `0,2377 / 0,4298` | **`0,9520 / 0,9587`** |
| `sintese_arc1225` IceShot `aucAll` / `aucDps` | — | `0,6293 / 0,8382` | `0,6371 / 0,8676` | `0,4556 / 0,7588` | **`0,8726 / 0,8882`** |

> **Fix 100% comprovado:** no mesmo split, mesmas `27` fontes e mesmas `1.000` épocas, `aucAll` em `ternario_sintese_arc1225` saltou de **`0,2377` → `0,9520`**, `aucDps` de **`0,4298` → `0,9587`**, `histDPS` caiu ao recorde de **`12,08%`** e `holdDPS` despencou para **`8,44%`**.

## 15. Migração para PoB2 `0.28.1` (`check_pob_0281` e `ternario_mageblood_0281`)

### 15.1 Diferença medida `0.27.0 → 0.28.1` (`trabalho/check_pob_0281`, `14 s`, exit `0`)
Todas as defesas (`EHP`, `maxHitPhys`, `lifeRegen`, `res=75/75/75/75`) permaneceram **idênticas** entre `0.27.0` e `0.28.1`, mas o DPS mudou significativamente em `Ice Shot`:

| Skill | Build | DPS `0.27.0` | DPS `0.28.1` | Variação | EHP / Hit / LR (inalterados) |
|---|---|---:|---:|---:|---|
| Arc | `Arc-41.xml` (campeã atual) | `1.265.452` | **`1.278.069`** | `+1,00%` | `16.833 / 9.145 / 45,0` |
| Arc | `Arc-15.xml` (`Mageblood`) | `1.503.337` | **`1.518.299`** | `+1,00%` | `14.955 / 8.290 / 40,4` |
| Arc | `Arc-24.xml` (`Mageblood`) | `1.327.569` | **`1.341.433`** | `+1,04%` | `16.743 / 9.242 / 40,4` |
| **Ice Shot** | `IceShot-3.xml` (campeã atual) | `650.769` | **`1.339.818`** | **`+105,88%`** | `13.890 / 5.553 / 46,7` |
| **Ice Shot** | `IceShot-31.xml` (`Mageblood`) | `721.180` | **`1.484.782`** | **`+105,88%`** | `11.546 / 4.878 / 41,3` |
| **Ice Shot** | `IceShot-36.xml` (`Mageblood`) | `661.560` | **`1.362.036`** | **`+105,88%`** | `13.380 / 5.327 / 45,2` |
| Eviscerate | `Eviscerate-2.xml` (campeã atual) | `1.011.825` | `1.011.825` | `0,00%` | `16.215 / 8.143 / 85,9` |
| Eviscerate | `Eviscerate-0.xml` (`Mageblood`) | `1.018.154` | `1.018.154` | `0,00%` | `16.721 / 8.441 / 83,6` |

### 15.2 `trabalho/ternario_mageblood_0281` com `H_sintese_v2` (`1m10s`, `136.720` combinações em `0,44 s`, `135/135` válidas)

| Skill | Piso `0.28.1` (`check_pob_0281`) | Melhor DPS válido (`0.28.1`) | Maior LR acima do DPS ref (`0.28.1`) | `SUPEROU_TODOS_PISOS` |
|---|---|---|---|---:|
| Arc | `1.278.069` / `16.833` / `9.145` / `45,0` | `Arc-7.xml`: **`1.455.061`** (`14.955 / 8.290 / 40,4`) | `Arc-14.xml`: **`1.399.411`** (`15.719 / 8.697 / 42,0`) | `0` (`lr` `-3,0`) |
| Ice Shot | `1.339.818` / `13.890` / `5.553` / `46,7` | `IceShot-25.xml`: **`1.573.513`** (`11.313 / 4.873 / 41,3`) | `IceShot-37.xml`: **`1.427.360`** (`13.101 / 5.318 / 45,2`) | `0` (`lr` `-1,5`) |
| Eviscerate | `1.011.825` / `16.215` / `8.143` / `85,9` | `Eviscerate-0.xml`: **`1.018.154`** (`16.721 / 8.441 / 83,6`) | `Eviscerate-23.xml`: `1.011.825` (`15.924 / 8.007 / 84,4`) | `0` (`lr` `-1,5`) |

**Desempenho de `H_sintese_v2` (treinada na `0.27.0`) avaliando `ternario_mageblood_0281` (`0.28.1`):**
- **Arc (`+1%` de mudança de versão):** **`DPS med = 5,09%`, `p90 = 11,03%`, `max = 16,81%`, `Sp = 0,7148`, `aucDps = 0,8063`** (excelente precisão fora da amostra!).
- **Eviscerate (`0%` de mudança):** `DPS med = 25,97%`, `p90 = 34,07%`, `max = 36,24%`, `Sp = 0,5816`.
- **Ice Shot (`+105,88%` de mudança na `0.28.1`!):** `DPS med = 60,21%`, `Sp = -0,1169` — **deslocamento de versão do simulador**, não erro da rede! (Em `0.27.0` ela acertava `~650k`, que agora vale `~1,34M–1,57M` na `0.28.1`.)

> **Regra obrigatória daqui para frente:** nunca misturar rótulos `0.27.0` e `0.28.1` no mesmo treino ou comparação (especialmente para `Ice Shot`). O próximo retreino ternário na `0.28.1` deve re-rotular o conjunto de `Ice Shot` na `0.28.1`.
