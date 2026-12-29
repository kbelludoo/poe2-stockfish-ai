## Rede julgadora da receita completa (torchnim CUDA): prevê
## log1p(DPS) e log1p(EHP) a partir da receita crua codificada por
## poe2-stockfish-linux/tools/codificar_receita.nim (dataset RECIPE1):
## classe, ascendência, nós passivos, gems, itens e mods.
##
## Build (Kaggle/Colab T4):
##   nvcc -O3 -arch=sm_75 -shared -Xcompiler -fPIC \
##     src/torchnim/kernels.cu -o libtorchnim_cuda.so
##   nim c -d:release --mm:orc --path:src -o:receita_eval_cuda \
##     examples/receita_eval_cuda.nim
##   LD_LIBRARY_PATH=.:/usr/local/nvidia/lib64 ./receita_eval_cuda \
##     --data receitas-rotuladas.bin --epochs 3000 \
##     --out receita_eval_pesos.tnim
##
## Imprime erro relativo mediano de DPS e Spearman no holdout,
## EHP, e receitas/s inferindo lote
## de 65536 na GPU. Sem GPU: skip limpo, exit 0.

import std/[algorithm, math, os, parseopt, random, strformat, strutils, times]
import torchnim
import torchnim/cuda

var dataPath, outPath = ""
var epochs = 3000
var nNets = 5
var seedOffset = 0
# Etapa 12 (item 5 do estudo): perda de ranking pairwise dentro do
# lote junto da regressao. Default 0 = comportamento anterior.
var rankWeight = 0.0
var rankPairs = 2048
var rankTau = 0.5
var p = initOptParser()
while true:
  p.next()
  case p.kind
  of cmdEnd: break
  of cmdLongOption, cmdShortOption:
    case p.key
    of "data": dataPath = p.val
    of "out": outPath = p.val
    of "epochs": epochs = parseInt(p.val)
    of "nets": nNets = parseInt(p.val)
    of "seed-offset": seedOffset = parseInt(p.val)
    of "rank-weight": rankWeight = parseFloat(p.val)
    of "rank-pairs": rankPairs = parseInt(p.val)
    of "rank-tau": rankTau = parseFloat(p.val)
    else: discard
  of cmdArgument:
    if dataPath.len == 0: dataPath = p.key

if dataPath.len == 0:
  echo "uso: receita_eval_cuda --data receitas-rotuladas.bin " &
       "[--epochs N] [--out pesos.tnim]"
  quit(1)
if not cudaAvailable():
  echo "CUDA não disponível nesta máquina; nada a fazer."
  quit(0)

let raw = readFile(dataPath)
doAssert raw.len > 23 and raw[0 ..< 7] == "RECIPE1",
  "dataset inválido (magic RECIPE1 esperado)"
var pos = 7
proc readI32(): int =
  var v: int32
  copyMem(addr v, unsafeAddr raw[pos], 4)
  pos += 4
  int(v)
let version = readI32()
doAssert version == 1, &"versão RECIPE {version} não suportada"
let n = readI32(); let dim = readI32(); let nHold = readI32()
proc readF32s(count: int): seq[float32] =
  result = newSeq[float32](count)
  if count > 0:
    copyMem(addr result[0], unsafeAddr raw[pos], count * 4)
  pos += count * 4
let xAll = readF32s(n * dim)
let yAll = readF32s(n * 2)
let maskAll = readF32s(n * 2)
var isHold = newSeq[bool](n)
for i in 0 ..< n: isHold[i] = raw[pos + i] != '\0'
echo &"dataset: n={n} dim={dim} holdout={nHold} treino={n - nHold}"

var xTr, yTr, mTr, xHo, yHo, mHo: seq[float32]
for i in 0 ..< n:
  if isHold[i]:
    xHo.add xAll[i * dim ..< (i + 1) * dim]
    yHo.add yAll[i * 2 ..< i * 2 + 2]
    mHo.add maskAll[i * 2 ..< i * 2 + 2]
  else:
    xTr.add xAll[i * dim ..< (i + 1) * dim]
    yTr.add yAll[i * 2 ..< i * 2 + 2]
    mTr.add maskAll[i * 2 ..< i * 2 + 2]
let nTr = n - nHold

# Mini-lotes: dataset v5 (2872 x 1660) em lote cheio estoura a T4
# com o grafo do ensemble; 512 por passo cabe e treina igual.
# Etapa 9 (v7: 5335 x 2168): estourou a T4 por vazamento do
# storage do lote (cuda() temp=false); corrigido em tensor.nim
# (entrada sem gradiente e' temp) + devEmptyCache por lote.
const BatchSize = 512

# Ensemble de 5 seeds + weight decay forte + cosine: dataset pequeno
# overfita facil; media de redes reduz variancia da previsao.
type Net = object
  l1, l2, l3: Linear[float32]
var dropRng = initRand(987654321)
proc forwardNet(net: var Net, xv: Tensor[float32],
                training = false): Tensor[float32] =
  # 209 amostras x 1584 dims: dropout forte nas ocultas contra overfit
  var h = gelu(forward(net.l1, xv))
  if training: h = dropout(h, 0.30, dropRng)
  h = gelu(forward(net.l2, h))
  if training: h = dropout(h, 0.20, dropRng)
  forward(net.l3, h)
var nets: seq[Net]
let t0 = cpuTime()
for seedIdx in seedOffset ..< seedOffset + nNets:
  var rng = initRand(20261227 + seedIdx * 7919)
  var net = Net(l1: initLinear[float32](dim, 256, rng),
                l2: initLinear[float32](256, 128, rng),
                l3: initLinear[float32](128, 2, rng))
  for l in [addr net.l1, addr net.l2, addr net.l3]:
    l.weight = l.weight.cuda(); l.bias = l.bias.cuda()
  let params = parameters(net.l1) & parameters(net.l2) & parameters(net.l3)
  var opt = initAdamW(params, lr = 0.003, weightDecay = 0.10)
  var order: seq[int]
  for i in 0 ..< nTr: order.add i
  var shufRng = initRand(555000 + seedIdx)
  for epoch in 0 ..< epochs:
    opt.lr = 0.0003 + 0.0027 * 0.5 * (1 + cos(PI * epoch.float / epochs.float))
    shufRng.shuffle(order)
    var epochLoss = 0.0; var epochMask = 0.0
    var epochRank = 0.0; var epochRankW = 0.0
    var start = 0
    while start < nTr:
      let bs = min(BatchSize, nTr - start)
      var xb, yb, mb: seq[float32]
      var maskSum = 0.0
      for k in 0 ..< bs:
        let i = order[start + k]
        xb.add xTr[i * dim ..< (i + 1) * dim]
        yb.add yTr[i * 2 ..< i * 2 + 2]
        mb.add mTr[i * 2 ..< i * 2 + 2]
        maskSum += mTr[i * 2].float + mTr[i * 2 + 1].float
      let x = tensor(xb, @[bs, dim]).cuda()
      let y = tensor(yb, @[bs, 2]).cuda()
      let mask = tensor(mb, @[bs, 2]).cuda()
      let pred = forwardNet(net, x, training = true)
      let diff = (pred - y) * mask
      var loss = (diff * diff).sum() / max(maskSum, 1.0)
      if rankWeight > 0:
        # Pares (i,j) do lote: pune inverter a ordem real de DPS/EHP.
        # softplus(-sign*(pred_i-pred_j)/tau), peso 0 onde falta
        # rotulo ou a diferenca real e' <= 0,05 em log (~5%).
        var idxA, idxB: seq[int]
        var signV, wV: seq[float32]
        var wSum = 0.0
        for _ in 0 ..< rankPairs:
          let a = shufRng.rand(bs - 1)
          var b = shufRng.rand(bs - 1)
          if b == a: b = (b + 1) mod bs
          idxA.add a; idxB.add b
          for col in 0 .. 1:
            let ya = yb[a * 2 + col]; let ybb = yb[b * 2 + col]
            let ok = mb[a * 2 + col] > 0 and mb[b * 2 + col] > 0 and
                     abs(ya - ybb) > 0.05'f32
            signV.add(if ya > ybb: 1.0'f32 else: -1.0'f32)
            wV.add(if ok: 1.0'f32 else: 0.0'f32)
            if ok: wSum += 1.0
        if wSum > 0:
          let pd = (indexSelect(pred, 0, idxA) -
                    indexSelect(pred, 0, idxB)) *
                   tensor(signV, @[rankPairs, 2]).cuda()
          let z = pd * (-1.0 / rankTau)
          let sp = relu(z) + log(exp(abs(z) * -1.0) + 1.0)
          let rankLoss = (sp * tensor(wV, @[rankPairs, 2]).cuda()).sum() /
                         wSum
          loss = loss + rankLoss * rankWeight
          epochRank += rankLoss.item * wSum; epochRankW += wSum
      zeroGrad(params)
      loss.backward()
      opt.step()
      epochLoss += loss.item * maskSum; epochMask += maskSum
      start += bs
      devEmptyCache()
    if epoch mod 100 == 0 or epoch == epochs - 1:
      echo &"  epoch {epoch}: loss {epochLoss / max(epochMask, 1.0):.5f}" &
           (if epochRankW > 0:
              &" rank {epochRank / epochRankW:.5f}" else: "")
  nets.add net
echo &"treino: ensemble {nNets}x {epochs} epochs em {cpuTime() - t0:.2f}s"
proc forwardAll(xv: Tensor[float32]): Tensor[float32] =
  result = forwardNet(nets[0], xv)
  for i in 1 ..< nets.len: result = result + forwardNet(nets[i], xv)
  result = result / nets.len.float32

# Holdout na CPU a partir das previsões da GPU
var predHo: seq[float32]
block:
  var start = 0
  while start < nHold:
    let bs = min(512, nHold - start)
    predHo.add forwardAll(tensor(xHo[start * dim ..< (start + bs) * dim],
                                 @[bs, dim]).cuda()).cpu().data
    start += bs
proc median(v: seq[float]): float =
  if v.len == 0: return -1
  var s = v.sorted
  s[s.len div 2]
proc ranks(v: seq[float]): seq[float] =
  var order = newSeq[int](v.len)
  for i in 0 ..< v.len: order[i] = i
  order.sort(proc(a, b: int): int = cmp(v[a], v[b]))
  result = newSeq[float](v.len)
  var i = 0
  while i < v.len:
    var j = i
    while j + 1 < v.len and v[order[j + 1]] == v[order[i]]: inc j
    let r = (i + j).float / 2 + 1
    for k in i .. j: result[order[k]] = r
    i = j + 1
proc spearman(a, b: seq[float]): float =
  if a.len < 3: return -1
  let ra = ranks(a); let rb = ranks(b)
  var ma, mb = 0.0
  for i in 0 ..< a.len: ma += ra[i]; mb += rb[i]
  ma /= a.len.float; mb /= b.len.float
  var num, da, db = 0.0
  for i in 0 ..< a.len:
    num += (ra[i] - ma) * (rb[i] - mb)
    da += (ra[i] - ma) ^ 2; db += (rb[i] - mb) ^ 2
  if da == 0 or db == 0: -1 else: num / sqrt(da * db)

for (col, nome) in [(0, "DPS"), (1, "EHP")]:
  var relErr, predV, realV: seq[float]
  for i in 0 ..< nHold:
    if mHo[i * 2 + col] > 0:
      let real = exp(yHo[i * 2 + col].float) - 1
      let pred = exp(predHo[i * 2 + col].float) - 1
      if real > 0:
        relErr.add abs(pred - real) / real
        predV.add pred; realV.add real
  if relErr.len > 0:
    echo &"HOLDOUT_{nome} n={relErr.len} " &
         &"erro_rel_mediano={median(relErr) * 100:.1f}% " &
         &"spearman={spearman(predV, realV):.3f}"
  else:
    echo &"HOLDOUT_{nome} sem rótulo no holdout"

# Benchmark: inferência em lote grande na GPU
let batch = 1024
var xb = newSeq[float32](batch * dim)
for i in 0 ..< batch:
  let src = i mod n
  for j in 0 ..< dim: xb[i * dim + j] = xAll[src * dim + j]
let xBig = tensor(xb, @[batch, dim]).cuda()
discard forwardAll(xBig).cpu().data  # aquecimento
let tb = cpuTime()
let reps = 20
var sink = 0.0
for _ in 0 ..< reps:
  sink += forwardAll(xBig).cpu().data[0].float
let dt = cpuTime() - tb
echo &"INFERENCIA lote={batch} reps={reps} " &
     &"receitas_por_s={batch.float * reps.float / dt:.0f} (sink={sink:.3f})"

if outPath.len > 0:
  var sd: seq[(string, Tensor[float32])]
  for ii, net in nets:
    let i = seedOffset + ii
    sd.add (&"net{i}.l1.weight", net.l1.weight.cpu())
    sd.add (&"net{i}.l1.bias", net.l1.bias.cpu())
    sd.add (&"net{i}.l2.weight", net.l2.weight.cpu())
    sd.add (&"net{i}.l2.bias", net.l2.bias.cpu())
    sd.add (&"net{i}.l3.weight", net.l3.weight.cpu())
    sd.add (&"net{i}.l3.bias", net.l3.bias.cpu())
  saveStateDict(outPath, sd)
  echo &"pesos salvos: {outPath} ({getFileSize(outPath)} bytes)"
