## Julgadora da receita completa, treinador CPU esparso (Nim puro).
##
## Por que existe: o treinador CUDA (receita_eval_cuda.nim) morreu de
## OOM (exit=137) no Kaggle nas versoes 21-24 com o vocabulario
## expandido (dim 3044 podado / 7410 cheio): ele mantem o dataset
## denso em 3 copias (raw + xAll + xTr/xHo) e o grafo do torchnim
## por lote. Aqui nao ha grafo nem copia densa: o RECIPE1 e lido
## uma vez, convertido para CSR esparso (~centenas de ativos por
## receita em vez de dim floats) e o buffer denso e liberado.
## Forward/backward sao loops esparsos escritos a mao; AdamW e
## preguicoso na primeira camada (so linhas tocadas no lote, com
## correcao de decaimento pelo tempo parado). Memoria: dezenas de
## MB, nao GB. Mesma arquitetura da julgadora das etapas
## (dim->256->128->2, GELU, dropout 0,30/0,20, AdamW lr 0,003
## cosine, wd 0,10), mesmos pesos de saida (net{i}.l1/l2/l3) para a
## montadora carregar sem mudanca.
##
## Uso: receita_eval_cpu_esparso --data=receitas-v19.bin
##        --epochs=300 --seed-offset=0 --out=pesos-net0.bin
## Uma rede por processo; ensemble = 5 processos + merge_pesos.

import std/[algorithm, math, os, random, strformat, strutils, times]

var dataPath, outPath = ""
var epochs = 300
var seedIdx = 0
var batchSize = 256
for a in commandLineParams():
  if a.startsWith("--data="): dataPath = a[7 .. ^1]
  elif a.startsWith("--out="): outPath = a[6 .. ^1]
  elif a.startsWith("--epochs="): epochs = parseInt(a[9 .. ^1])
  elif a.startsWith("--seed-offset="): seedIdx = parseInt(a[14 .. ^1])
  elif a.startsWith("--batch="): batchSize = parseInt(a[8 .. ^1])
if dataPath.len == 0:
  echo "uso: receita_eval_cpu_esparso --data=RECIPE1.bin [--epochs=N] ",
       "[--seed-offset=I] [--out=pesos.bin]"
  quit(1)

const H1 = 256
const H2 = 128

# --- carga esparsa: le denso uma vez, guarda so CSR ---
var raw = readFile(dataPath)
doAssert raw.len > 23 and raw[0 ..< 7] == "RECIPE1", "magic RECIPE1 esperado"
proc getI32(off: int): int =
  var v: int32; copyMem(addr v, unsafeAddr raw[off], 4); int(v)
doAssert getI32(7) == 1, "versao RECIPE nao suportada"
let n = getI32(11); let dim = getI32(15); let nHold = getI32(19)
let xOff = 23
let yOff = xOff + n * dim * 4
let mOff = yOff + n * 2 * 4
let hOff = mOff + n * 2 * 4
var csrIdx: seq[int32]
var csrVal: seq[float32]
var csrStart = newSeq[int](n + 1)
var yAll = newSeq[float32](n * 2)
var mAll = newSeq[float32](n * 2)
var isHold = newSeq[bool](n)
copyMem(addr yAll[0], unsafeAddr raw[yOff], n * 2 * 4)
copyMem(addr mAll[0], unsafeAddr raw[mOff], n * 2 * 4)
for i in 0 ..< n:
  isHold[i] = raw[hOff + i] != '\0'
  csrStart[i] = csrIdx.len
  let base = xOff + i * dim * 4
  for j in 0 ..< dim:
    var v: float32
    copyMem(addr v, unsafeAddr raw[base + j * 4], 4)
    if v != 0:
      csrIdx.add int32(j); csrVal.add v
csrStart[n] = csrIdx.len
raw = ""  # libera o denso: e o conserto do OOM
let nnzMed = csrIdx.len.float / n.float
echo &"dataset: n={n} dim={dim} holdout={nHold} treino={n - nHold} " &
     &"nnz_medio={nnzMed:.1f} esparso_MB=" &
     &"{(csrIdx.len * 8).float / 1048576.0:.1f}"

var trainIdx, holdIdx: seq[int]
for i in 0 ..< n:
  if isHold[i]: holdIdx.add i else: trainIdx.add i

# --- parametros ---
var rng = initRand(20261227 + seedIdx * 7919)
proc gauss(): float32 =
  var u1 = rng.rand(1.0)
  if u1 < 1e-12: u1 = 1e-12
  float32(sqrt(-2.0 * ln(u1)) * cos(2.0 * PI * rng.rand(1.0)))
proc initW(fanIn, fanOut: int): seq[float32] =
  let scale = float32(sqrt(2.0 / (fanIn + fanOut).float))
  result = newSeq[float32](fanIn * fanOut)
  for i in 0 ..< result.len: result[i] = gauss() * scale
var w1 = initW(dim, H1); var b1 = newSeq[float32](H1)
var w2 = initW(H1, H2);  var b2 = newSeq[float32](H2)
var w3 = initW(H2, 2);   var b3 = newSeq[float32](2)
var gw1 = newSeq[float32](w1.len); var gb1 = newSeq[float32](H1)
var gw2 = newSeq[float32](w2.len); var gb2 = newSeq[float32](H2)
var gw3 = newSeq[float32](w3.len); var gb3 = newSeq[float32](2)
var mw1 = newSeq[float32](w1.len); var vw1 = newSeq[float32](w1.len)
var mb1 = newSeq[float32](H1); var vb1 = newSeq[float32](H1)
var mw2 = newSeq[float32](w2.len); var vw2 = newSeq[float32](w2.len)
var mb2 = newSeq[float32](H2); var vb2 = newSeq[float32](H2)
var mw3 = newSeq[float32](w3.len); var vw3 = newSeq[float32](w3.len)
var mb3 = newSeq[float32](2); var vb3 = newSeq[float32](2)
var rowStep = newSeq[int](dim)  # ultimo passo Adam de cada linha de w1
var rowMark = newSeq[int](dim)  # marca de lote p/ linhas tocadas

proc gelu(x: float32): float32 {.inline.} =
  0.5'f32 * x * (1 + tanh(0.79788456'f32 * (x + 0.044715'f32 * x * x * x)))
proc geluDeriv(x: float32): float32 {.inline.} =
  # derivada aproximada (forma erf), suficiente p/ treino
  let cdf = 0.5'f32 * (1 + erf(x * 0.70710678'f32))
  cdf + x * 0.39894228'f32 * exp(-0.5'f32 * x * x)

var dropRng = initRand(987654321 + seedIdx * 104729)
var shufRng = initRand(555000 + seedIdx)
var order = trainIdx
let t0 = cpuTime()
var step = 0
var h1pre, h1, h2pre, h2: array[max(H1, H2), float32]
var dh1, dh2: array[max(H1, H2), float32]
var drop1: array[H1, float32]
var drop2: array[H2, float32]

for epoch in 0 ..< epochs:
  let lr = 0.0003 + 0.0027 * 0.5 *
           (1 + cos(PI * epoch.float / epochs.float))
  shufRng.shuffle(order)
  var epochLoss = 0.0; var epochMask = 0.0
  var start = 0
  while start < order.len:
    let bs = min(batchSize, order.len - start)
    var maskSum = 0.0
    for k in 0 ..< bs:
      let i = order[start + k]
      maskSum += mAll[i * 2].float + mAll[i * 2 + 1].float
    if maskSum == 0: start += bs; continue
    inc step
    var touched: seq[int]
    for k in 0 ..< bs:
      let i = order[start + k]
      # forward esparso
      for j in 0 ..< H1: h1pre[j] = b1[j]
      for p in csrStart[i] ..< csrStart[i + 1]:
        let idx = csrIdx[p].int; let v = csrVal[p]
        if rowMark[idx] != step:
          rowMark[idx] = step; touched.add idx
        let base = idx * H1
        for j in 0 ..< H1: h1pre[j] += v * w1[base + j]
      for j in 0 ..< H1:
        drop1[j] = if dropRng.rand(1.0) < 0.30: 0.0'f32
                   else: 1.0'f32 / 0.70'f32
        h1[j] = gelu(h1pre[j]) * drop1[j]
      for j in 0 ..< H2: h2pre[j] = b2[j]
      for a in 0 ..< H1:
        let v = h1[a]
        if v != 0:
          let base = a * H2
          for j in 0 ..< H2: h2pre[j] += v * w2[base + j]
      for j in 0 ..< H2:
        drop2[j] = if dropRng.rand(1.0) < 0.20: 0.0'f32
                   else: 1.0'f32 / 0.80'f32
        h2[j] = gelu(h2pre[j]) * drop2[j]
      var outp: array[2, float32]
      outp[0] = b3[0]; outp[1] = b3[1]
      for a in 0 ..< H2:
        outp[0] += h2[a] * w3[a * 2]
        outp[1] += h2[a] * w3[a * 2 + 1]
      var dout: array[2, float32]
      for c in 0 .. 1:
        let diff = (outp[c] - yAll[i * 2 + c]) * mAll[i * 2 + c]
        epochLoss += diff.float * diff.float
        dout[c] = float32(2.0 * diff.float / maskSum)
      epochMask += mAll[i * 2].float + mAll[i * 2 + 1].float
      # backward
      for a in 0 ..< H2:
        gw3[a * 2] += h2[a] * dout[0]
        gw3[a * 2 + 1] += h2[a] * dout[1]
        dh2[a] = (w3[a * 2] * dout[0] + w3[a * 2 + 1] * dout[1]) *
                 drop2[a] * geluDeriv(h2pre[a])
      gb3[0] += dout[0]; gb3[1] += dout[1]
      for j in 0 ..< H2: gb2[j] += dh2[j]
      for a in 0 ..< H1: dh1[a] = 0
      for a in 0 ..< H1:
        let base = a * H2
        var s = 0.0'f32
        for j in 0 ..< H2:
          gw2[base + j] += h1[a] * dh2[j]
          s += w2[base + j] * dh2[j]
        dh1[a] = s * drop1[a] * geluDeriv(h1pre[a])
      for j in 0 ..< H1: gb1[j] += dh1[j]
      for p in csrStart[i] ..< csrStart[i + 1]:
        let idx = csrIdx[p].int; let v = csrVal[p]
        let base = idx * H1
        for j in 0 ..< H1: gw1[base + j] += v * dh1[j]
    # AdamW: w1 preguicoso por linha tocada, resto denso
    let bc1 = 1.0 - pow(0.9, step.float)
    let bc2 = 1.0 - pow(0.999, step.float)
    template adamDense(w, g, m, v: var seq[float32]) =
      for t in 0 ..< w.len:
        let gr = g[t].float
        m[t] = float32(0.9 * m[t].float + 0.1 * gr)
        v[t] = float32(0.999 * v[t].float + 0.001 * gr * gr)
        let mh = m[t].float / bc1
        let vh = v[t].float / bc2
        w[t] = float32(w[t].float - lr * 0.10 * w[t].float -
                       lr * mh / (sqrt(vh) + 1e-8))
        g[t] = 0
    for idx in touched:
      let dt = step - rowStep[idx]
      rowStep[idx] = step
      let decayM = pow(0.9, dt.float)
      let decayV = pow(0.999, dt.float)
      let wdFactor = pow(1.0 - lr * 0.10, dt.float)
      let base = idx * H1
      for j in 0 ..< H1:
        let t = base + j
        let gr = gw1[t].float
        mw1[t] = float32(decayM * mw1[t].float + 0.1 * gr)
        vw1[t] = float32(decayV * vw1[t].float + 0.001 * gr * gr)
        let mh = mw1[t].float / bc1
        let vh = vw1[t].float / bc2
        w1[t] = float32(wdFactor * w1[t].float -
                        lr * mh / (sqrt(vh) + 1e-8))
        gw1[t] = 0
    adamDense(b1, gb1, mb1, vb1)
    adamDense(w2, gw2, mw2, vw2)
    adamDense(b2, gb2, mb2, vb2)
    adamDense(w3, gw3, mw3, vw3)
    adamDense(b3, gb3, mb3, vb3)
    start += bs
  if epoch mod 50 == 0 or epoch == epochs - 1:
    echo &"  seed{seedIdx} epoch {epoch}: loss " &
         &"{epochLoss / max(epochMask, 1.0):.5f} ({cpuTime() - t0:.0f}s)"
echo &"treino seed{seedIdx}: {epochs} epochs em {cpuTime() - t0:.1f}s"

# --- holdout (sem dropout) ---
proc predict(i: int): (float, float) =
  var a1: array[H1, float32]; var a2: array[H2, float32]
  for j in 0 ..< H1: a1[j] = b1[j]
  for p in csrStart[i] ..< csrStart[i + 1]:
    let base = csrIdx[p].int * H1; let v = csrVal[p]
    for j in 0 ..< H1: a1[j] += v * w1[base + j]
  for j in 0 ..< H1: a1[j] = gelu(a1[j])
  for j in 0 ..< H2: a2[j] = b2[j]
  for a in 0 ..< H1:
    let base = a * H2
    for j in 0 ..< H2: a2[j] += a1[a] * w2[base + j]
  for j in 0 ..< H2: a2[j] = gelu(a2[j])
  var o0 = b3[0].float; var o1 = b3[1].float
  for a in 0 ..< H2:
    o0 += a2[a].float * w3[a * 2].float
    o1 += a2[a].float * w3[a * 2 + 1].float
  (exp(o0) - 1, exp(o1) - 1)

proc median(v: seq[float]): float =
  if v.len == 0: return -1
  var s = v.sorted; s[s.len div 2]
proc ranks(v: seq[float]): seq[float] =
  var ord = newSeq[int](v.len)
  for i in 0 ..< v.len: ord[i] = i
  ord.sort(proc(a, b: int): int = cmp(v[a], v[b]))
  result = newSeq[float](v.len)
  var i = 0
  while i < v.len:
    var j = i
    while j + 1 < v.len and v[ord[j + 1]] == v[ord[i]]: inc j
    let r = (i + j).float / 2 + 1
    for k in i .. j: result[ord[k]] = r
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
  for i in holdIdx:
    if mAll[i * 2 + col] > 0:
      let real = exp(yAll[i * 2 + col].float) - 1
      let (pd, pe) = predict(i)
      let pred = if col == 0: pd else: pe
      if real > 0:
        relErr.add abs(pred - real) / real
        predV.add pred; realV.add real
  if relErr.len > 0:
    echo &"HOLDOUT_{nome} seed{seedIdx} n={relErr.len} " &
         &"erro_rel_mediano={median(relErr) * 100:.1f}% " &
         &"spearman={spearman(predV, realV):.3f}"

if outPath.len > 0:
  # mesmo formato TNIM1 do serialize.nim, escrito direto dos buffers
  var buf = "TNIM1"
  proc addU32(v: int) =
    for shift in [0, 8, 16, 24]: buf.add char((v shr shift) and 0xff)
  let entries = [
    (&"net{seedIdx}.l1.weight", @[dim, H1], w1),
    (&"net{seedIdx}.l1.bias", @[H1], b1),
    (&"net{seedIdx}.l2.weight", @[H1, H2], w2),
    (&"net{seedIdx}.l2.bias", @[H2], b2),
    (&"net{seedIdx}.l3.weight", @[H2, 2], w3),
    (&"net{seedIdx}.l3.bias", @[2], b3)]
  addU32(entries.len)
  for (nome, shape, dados) in entries:
    addU32(nome.len); buf.add nome; buf.add char(4)
    addU32(shape.len)
    for d in shape: addU32(d)
    let ini = buf.len
    buf.setLen(ini + dados.len * 4)
    copyMem(addr buf[ini], unsafeAddr dados[0], dados.len * 4)
  writeFile(outPath, buf)
  echo &"pesos salvos: {outPath} ({buf.len} bytes)"
