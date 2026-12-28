## Exporta o dataset P2NN do treinador do usuário (poe2-stockfish-ai)
## para binário, sem alterar o repo dele: o treinador é incluído como
## fonte (o `main` dele é `when isMainModule`, não roda no include) e
## reusamos generateItemDataset + augmentDatasetFromRealCatalog +
## randPerm exatamente como em src/train_poe2_nnue.nim.
##
## Uso:
##   nim c -d:release --mm:orc -o:/tmp/export_p2nn colab/export_p2nn_dataset.nim
##   /tmp/export_p2nn --repo-root ~/workspace/poe2-stockfish-ai \
##     --out /tmp/p2nn_dataset.bin [--samples 14000] [--seed 20261221]
##
## Formato binário (little-endian nativo):
##   magic "P2NN1" (5 bytes), u32 versão=1, i32 n, i32 featDim,
##   i64 seed, i32 split (85%),
##   x:       n*featDim float32 (linha por amostra)
##   yScore:  n float32 (score/100)
##   yCls:    n int32   (0..3)
##   yLogEx:  n float32 (log1p(exalted)/6)
##   yTier:   n int32   (0..4)
##   permItem:  n int32 (randPerm com initRand(seed), como trainItemNnue)
##   permPrice: n int32 (randPerm com initRand(seed+19), como trainPriceNnue)
import std/[os, parseopt, strutils]
import ./p2nn_trainer_include

var repoRoot = getCurrentDir()
var outPath = "/tmp/p2nn_dataset.bin"
var samples = 14000
var seed: int64 = 20261221
var pending = ""
var p = initOptParser(commandLineParams())
while true:
  p.next()
  case p.kind
  of cmdEnd: break
  of cmdLongOption, cmdShortOption:
    if p.val.len > 0:
      case p.key
      of "repo-root": repoRoot = p.val
      of "out": outPath = p.val
      of "samples": samples = parseInt(p.val)
      of "seed": seed = parseBiggestInt(p.val).int64
      else: discard
    else:
      pending = p.key
  of cmdArgument:
    case pending
    of "repo-root": repoRoot = p.key
    of "out": outPath = p.key
    of "samples": samples = parseInt(p.key)
    of "seed": seed = parseBiggestInt(p.key).int64
    else: discard
    pending = ""

exportP2nnDataset(repoRoot, outPath, samples, seed)
