## Validador local do poe2_nnue.poe2nn v2 (formato do poe2-stockfish-ai).
##
## Confere magic, header (13 uint32), tamanho exato 281096 e as 9
## camadas quantizadas (escala f32 > 0 finita, q int8 [out,in], bias
## f32 finito) na ordem item3 intent3 price3. Com --data
## p2nn_dataset.bin, avalia item/price quantizados no holdout 85/15
## (perm do dataset) nas escalas do treinador: MAE item score*100,
## MAE preço log x6.
##
## Uso:
##   nim c -d:release --mm:orc -o:/tmp/validate_poe2nn \
##     colab/validate_poe2nn.nim
##   /tmp/validate_poe2nn arquivo.poe2nn [--data p2nn_dataset.bin]
import std/[math, os, parseopt, streams, strformat]

type QuantLayer = object
  rows, cols: int
  scale: float32
  q: seq[int8]
  b: seq[float32]

const Dims: array[9, tuple[rows, cols: int]] = [
  (64, 32), (32, 64), (5, 32),        # item
  (128, 2048), (64, 128), (8, 64),    # intent
  (64, 32), (32, 64), (6, 32)]        # price
const ExpectedHeader: array[13, uint32] = [
  2'u32, 0'u32, 32, 64, 32, 5, 2048, 128, 64, 8, 64, 32, 6]
const ExpectedBytes = 281096

var poe2nnPath = ""
var dataPath = ""
var pending = ""
var p = initOptParser(commandLineParams())
while true:
  p.next()
  case p.kind
  of cmdEnd: break
  of cmdLongOption, cmdShortOption:
    if p.val.len > 0:
      if p.key == "data": dataPath = p.val
    else:
      pending = p.key
  of cmdArgument:
    if pending == "data":
      dataPath = p.key
      pending = ""
    elif poe2nnPath.len == 0:
      poe2nnPath = p.key

if poe2nnPath.len == 0:
  stderr.writeLine("uso: validate_poe2nn arquivo.poe2nn " &
                   "[--data p2nn_dataset.bin]")
  quit(1)

var errors = 0
proc fail(msg: string) =
  inc errors
  stderr.writeLine("ERRO: " & msg)

let raw = readFile(poe2nnPath)
if raw.len != ExpectedBytes:
  fail(&"tamanho {raw.len}, esperado {ExpectedBytes}")
  quit(1)
if raw.len < 4 or raw[0 ..< 4] != "P2NN":
  fail("magic inválido (esperado P2NN)")
  quit(1)

let fs = newStringStream(raw)
fs.setPosition(4)
for i, exp in ExpectedHeader:
  let v = fs.readUint32()
  if v != exp:
    fail(&"header[{i}]={v}, esperado {exp}")

var layers: array[9, QuantLayer]
for li, d in Dims:
  var q: QuantLayer
  q.rows = d.rows
  q.cols = d.cols
  q.scale = fs.readFloat32()
  if not (q.scale > 0) or q.scale == Inf or q.scale != q.scale:
    fail(&"camada {li}: escala inválida {q.scale}")
  q.q = newSeq[int8](d.rows * d.cols)
  if fs.readData(addr q.q[0], q.q.len) != q.q.len:
    fail(&"camada {li}: q truncado")
  q.b = newSeq[float32](d.rows)
  for i in 0 ..< d.rows:
    q.b[i] = fs.readFloat32()
    if q.b[i] == Inf or q.b[i] == NegInf or q.b[i] != q.b[i]:
      fail(&"camada {li}: bias[{i}] não finito")
  layers[li] = q
if fs.getPosition() != raw.len:
  fail(&"consumidos {fs.getPosition()} de {raw.len} bytes")
fs.close()

echo &"formato: {poe2nnPath} {raw.len} bytes, 9 camadas, " &
     &"escalas item={layers[0].scale:.6f}/{layers[1].scale:.6f}/" &
     &"{layers[2].scale:.6f} price={layers[6].scale:.6f}/" &
     &"{layers[7].scale:.6f}/{layers[8].scale:.6f}"

proc forwardQuant(q: QuantLayer, x: openArray[float32],
                  dst: var openArray[float32], useRelu: bool) =
  for r in 0 ..< q.rows:
    let base = r * q.cols
    var acc = 0.0'f32
    for c in 0 ..< q.cols:
      let xv = x[c]
      if xv != 0.0'f32:
        acc += float32(q.q[base + c]) * xv
    let v = acc * q.scale + q.b[r]
    dst[r] = if useRelu and v < 0.0'f32: 0.0'f32 else: v

if dataPath.len > 0:
  let ds = newFileStream(dataPath, fmRead)
  if ds.isNil:
    stderr.writeLine("ERRO: dataset não encontrado: " & dataPath)
    quit(1)
  doAssert ds.readStr(5) == "P2NN1", "dataset: magic inválido"
  doAssert ds.readUint32() == 1
  let n = int(ds.readInt32())
  let featDim = int(ds.readInt32())
  discard ds.readInt64()  # seed
  let split = int(ds.readInt32())
  doAssert featDim == 32
  var xData = newSeq[float32](n * featDim)
  for i in 0 ..< xData.len: xData[i] = ds.readFloat32()
  var yScore = newSeq[float32](n)
  for i in 0 ..< n: yScore[i] = ds.readFloat32()
  var yCls = newSeq[int](n)
  for i in 0 ..< n: yCls[i] = int(ds.readInt32())
  var yLogEx = newSeq[float32](n)
  for i in 0 ..< n: yLogEx[i] = ds.readFloat32()
  var yTier = newSeq[int](n)
  for i in 0 ..< n: yTier[i] = int(ds.readInt32())
  var permItem = newSeq[int](n)
  for i in 0 ..< n: permItem[i] = int(ds.readInt32())
  var permPrice = newSeq[int](n)
  for i in 0 ..< n: permPrice[i] = int(ds.readInt32())
  ds.close()

  proc evalHead(name: string, base, outDim, nCls: int,
                perm, yClsAll: seq[int]) =
    var a1 = newSeq[float32](64)
    var a2 = newSeq[float32](32)
    var outV = newSeq[float32](outDim)
    var ok = 0
    var errSum = 0.0
    let vaIdx = perm[split ..< n]
    for gi in vaIdx:
      forwardQuant(layers[base], xData.toOpenArray(
        gi * featDim, gi * featDim + featDim - 1), a1, true)
      forwardQuant(layers[base + 1], a1, a2, true)
      forwardQuant(layers[base + 2], a2, outV, false)
      if name == "ITEM":
        let pred = clamp(float(outV[0]), 0.0, 1.0) * 100.0
        errSum += abs(pred - float(yScore[gi]) * 100.0)
      else:
        errSum += abs(clamp(float(outV[0]), 0.0, 1.2) -
                      float(yLogEx[gi])) * 6.0
      var best = 0
      for c in 1 ..< nCls:
        if outV[1 + c] > outV[1 + best]: best = c
      if best == yClsAll[gi]: inc ok
    let acc = float(ok) * 100.0 / float(vaIdx.len)
    let mae = errSum / float(vaIdx.len)
    if name == "ITEM":
      echo &"ITEM_QUANT  val_acc={acc:.2f}% val_mae={mae:.2f} " &
           &"(holdout {vaIdx.len})"
    else:
      echo &"PRICE_QUANT val_acc={acc:.2f}% val_mae_log={mae:.3f} " &
           &"(holdout {vaIdx.len})"

  evalHead("ITEM", 0, 5, 4, permItem, yCls)
  evalHead("PRICE", 6, 6, 5, permPrice, yTier)

if errors > 0:
  echo &"VALIDACAO: {errors} erro(s) de formato"
  quit(1)
echo "VALIDACAO: 0 erros de formato"
