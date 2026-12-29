# Estado atual da IA julgadora/montadora — 2026-12-29

Protocolo: `../FONTE-UNICA.md`. Quem for treinar (PC/Antigravity ou
Muse) baixa esta versão, confere os hashes e só então treina.

## Versão atual

- **Dataset v20** — 12.207 receitas, 11.859 rotuladas no PoB,
  dim 8.994. É o dataset oficial para o próximo treino.
- **Pesos v19** — ensemble de 5 redes (dim 7.410), treinados no
  dataset v19. Holdout: DPS erro mediano 9,7–13,3%, Spearman
  0,986–0,988; EHP erro mediano 6,2–6,9%, Spearman 0,937–0,941.
  Ainda não existem pesos v20; o próximo treino gera os pesos v20.
- Código da montadora neste repo, pasta `montadora/` (commits
  `2912d73` e `620fbd2` trouxeram a etapa 18).

## Arquivos e hashes SHA-256

| Arquivo | Bytes | SHA-256 |
|---|---:|---|
| `pesos-receita-v19.bin` | 38.608.249 | `48f7bb7ba3044454257d70231e2298a191eade684ec92749beb56935e51c7df1` |
| `receitas-v20.bin` | 439.366.574 | `d71c6195700e9b16359c660dd86d3b676cb84985759ed60ddfc6636b39dfb0ed` |
| `receitas-v20.manifesto.txt` (original) | 3.715.249 | `c32b9b104929bf83490abddfb6811604c60f97aaabbf17ed76679f0b9344a338` |
| `receitas-v20.vocab.json` | 176.769 | `d02643f6ecc6904234481368f506cb696a8acf62d9013f093251b8d1513164a8` |

Observações:

- `receitas-v20.bin` é esparso: gzip ≈ 6,9 MB. Distribuir como
  `receitas-v20.bin.gz` e conferir o hash **depois** de descompactar.
- Pesos v19 não comprimem (gzip ≈ 36 MB); distribuir como estão.
- O manifesto versionado neste repo
  (`estado/receitas-v20.manifesto.txt`, SHA-256
  `b980d2efbffb83b40b1be467e14ce8d9f8a6d305a1f5809564c53a12d8e8fc50`)
  é o original com os caminhos absolutos locais encurtados para
  relativos; as 12.207 linhas e os rótulos são os mesmos. O pacote
  baixável traz o manifesto original, com o hash da tabela acima.

## Onde baixar os binários

Binário não sobe pelo push de texto (só UTF-8 até 16 MiB). O caminho
definitivo é anexo de release deste repo, um por versão — criar a
release é decisão do usuário e ainda **não** foi feita. Até lá, o
pacote `ia-julgadora-fonte-unica-v20.zip` (pesos v19 + dataset v20
`.bin.gz` + manifesto original + vocabulário + protocolo + este
estado) é entregue como arquivo baixável; conferir os hashes da
tabela depois de descompactar.

## Próximo passo combinado

Treinar a julgadora no dataset v20 (de qualquer lado, seguindo o
protocolo), gerando os **pesos v20**, e publicar dataset+pesos
juntos com manifesto, métricas e hashes atualizados neste arquivo.
Desenho sugerido na etapa 18: fitness na régua padronizada,
pessimismo recalibrado, semear nas builds externas novas de ~2M DPS
que entraram no v20.
