import std/[os, osproc, math, random, tables, sets, json, algorithm, strutils, sha1, times, monotimes, sequtils]
import torchnim
import torchnim/opencl
import codificar_receita
import ../examples/ensemble_gpu24

const
  TrnMagic = "TRN1"
  OutDim = 6
  Floors = ["combinedDps", "totalEhp", "maxHitPhys", "lifeRegen", "fireRes", "coldRes", "lightRes", "chaosRes"]
  BatchGpu = 8192

type
  TrnLayer = object
    inDim, outDim: int
    packed: seq[uint8]
    alpha: seq[float32]
    bias: seq[float32]
  TrnNet = object
    layers: array[3, TrnLayer]
  TrnModel = object
    dim, h1, h2, outDim, nNets: int
    nets: seq[TrnNet]
  Sample = object
    skill, path, hash: string
    hold, isLocal: bool
    x: seq[float32]
    d, e, s: float
    pass: array[4, float]
  Pair = tuple[a, b: int]
  NetObj = object
    l1, l2, l3: Linear[float32]
  AdamBuf = object
    m, v: seq[float32]
  Panel = object
    part: array[3, seq[string]]
    tags: array[3, seq[string]]
    itemUnique: seq[JsonNode]
    itemAlloc: seq[JsonNode]
    aux: JsonNode
    proveniencia: string
    baseXml: string
  Hit = tuple[score: float, rawScore: float, id: array[3, int], pred: Pred24]
  EvalMetrics = object
    n, aprov, topN, topAprov: int
    dpsMed, dpsP90, dpsMax, ehpMed, ehpP90, sp, aucAll, aucDps, bestDps, bestEhp: float
    yAll, yDps: seq[int]
  EvalSummary = object
    global: EvalMetrics
    bySkill: Table[string, EvalMetrics]

proc ensure(ok: bool, msg: string) =
  if not ok: raise newException(ValueError, msg)

proc sigmoid(x: float): float =
  if x >= 0.0:
    let e = exp(-x)
    1.0 / (1.0 + e)
  else:
    let e = exp(x)
    e / (1.0 + e)

# -------------------- Pure Nim stats (zero Python!) --------------------
proc ranks(vals: seq[float]): seq[float] =
  let n = vals.len
  var idx = newSeq[int](n)
  for i in 0..<n: idx[i] = i
  idx.sort(proc(a, b: int): int = cmp(vals[a], vals[b]))
  result = newSeq[float](n)
  var i = 0
  while i < n:
    var j = i
    while j + 1 < n and vals[idx[j + 1]] == vals[idx[i]]: inc j
    let avg = (i + j).float / 2.0 + 1.0
    for k in i..j: result[idx[k]] = avg
    i = j + 1

proc spearman(a, b: seq[float]): float =
  if a.len < 2 or a.len != b.len: return 0.0
  let ra = ranks(a)
  let rb = ranks(b)
  var ma, mb = 0.0
  for i in 0..<a.len:
    ma += ra[i]; mb += rb[i]
  ma /= a.len.float; mb /= b.len.float
  var num, dx2, dy2 = 0.0
  for i in 0..<a.len:
    let dx = ra[i] - ma
    let dy = rb[i] - mb
    num += dx * dy
    dx2 += dx * dx
    dy2 += dy * dy
  if dx2 == 0.0 or dy2 == 0.0: return 0.0
  num / sqrt(dx2 * dy2)

proc aucScore(y: seq[int], p: seq[float]): float =
  var pos, neg: seq[float]
  for i in 0..<y.len:
    if y[i] == 1: pos.add p[i] else: neg.add p[i]
  if pos.len == 0 or neg.len == 0: return NaN
  var wins = 0.0
  for a in pos:
    for b in neg:
      if a > b: wins += 1.0
      elif a == b: wins += 0.5
  wins / (pos.len * neg.len).float

proc fmtAuc(y: seq[int], a: float): string =
  var pos = 0
  for v in y:
    if v == 1: inc pos
  if a.isNaN: "indisponivel(" & $pos & "/" & $y.len & ")"
  else: formatFloat(a, ffDecimal, 4) & "(" & $pos & "/" & $y.len & ")"

proc p90Val(vals: seq[float]): float =
  if vals.len == 0: return 0.0
  var s = vals
  s.sort()
  s[min(s.high, int(0.9 * (s.len - 1).float))]

proc maxVal(vals: seq[float]): float =
  if vals.len == 0: return 0.0
  result = vals[0]
  for v in vals:
    if v > result: result = v

proc medianVal(vals: seq[float]): float =
  if vals.len == 0: return 0.0
  var s = vals
  s.sort()
  let m = s.len div 2
  (s[m] + s[(s.len - 1) div 2]) / 2.0

# -------------------- TRN1 2-bit packed format --------------------
proc packTernaryLayer(w: seq[float32], b: seq[float32], inDim, outDim: int, thresh = 0.7): TrnLayer =
  result.inDim = inDim
  result.outDim = outDim
  result.bias = b
  result.alpha = newSeq[float32](outDim)
  var colSumAbs = newSeq[float](outDim)
  for r in 0..<inDim:
    let base = r * outDim
    for c in 0..<outDim: colSumAbs[c] += abs(w[base + c].float)
  var delta = newSeq[float32](outDim)
  for c in 0..<outDim: delta[c] = float32(thresh * colSumAbs[c] / max(1, inDim).float)
  var nzSum = newSeq[float](outDim)
  var nzCnt = newSeq[int](outDim)
  let total = inDim * outDim
  result.packed = newSeq[uint8]((total + 3) div 4)
  for r in 0..<inDim:
    let base = r * outDim
    for c in 0..<outDim:
      let idx = base + c
      let x = w[idx]
      var code: uint8 = 0
      if x > delta[c]:
        code = 1'u8; nzSum[c] += x.float; inc nzCnt[c]
      elif x < -delta[c]:
        code = 2'u8; nzSum[c] += -x.float; inc nzCnt[c]
      if code != 0:
        result.packed[idx shr 2] = result.packed[idx shr 2] or (code shl ((idx and 3) * 2))
  for c in 0..<outDim:
    if nzCnt[c] > 0: result.alpha[c] = float32(nzSum[c] / nzCnt[c].float)

proc expandLayer(l: TrnLayer): seq[float32] =
  let total = l.inDim * l.outDim
  result = newSeq[float32](total)
  for r in 0..<l.inDim:
    let base = r * l.outDim
    for c in 0..<l.outDim:
      let idx = base + c
      let code = (l.packed[idx shr 2] shr ((idx and 3) * 2)) and 3'u8
      if code == 1'u8: result[idx] = l.alpha[c]
      elif code == 2'u8: result[idx] = -l.alpha[c]

proc saveTrn(path: string, m: TrnModel) =
  var f = open(path, fmWrite)
  defer: f.close()
  f.write(TrnMagic)
  var hdr = [m.dim.int32, m.h1.int32, m.h2.int32, m.outDim.int32, m.nNets.int32]
  discard f.writeBuffer(addr hdr[0], 20)
  for net in m.nets:
    for l in net.layers:
      discard f.writeBuffer(unsafeAddr l.packed[0], l.packed.len)
      discard f.writeBuffer(unsafeAddr l.alpha[0], l.alpha.len * 4)
      discard f.writeBuffer(unsafeAddr l.bias[0], l.bias.len * 4)

proc loadTrn(path: string): TrnModel =
  let raw = readFile(path)
  ensure(raw.len >= 24 and raw[0..3] == TrnMagic, "Arquivo TRN1 invalido: " & path)
  var pos = 4
  proc readI32(): int =
    var v: int32
    copyMem(addr v, unsafeAddr raw[pos], 4)
    pos += 4
    v.int
  result.dim = readI32()
  result.h1 = readI32()
  result.h2 = readI32()
  result.outDim = readI32()
  result.nNets = readI32()
  result.nets = newSeq[TrnNet](result.nNets)
  let dims = [(result.dim, result.h1), (result.h1, result.h2), (result.h2, result.outDim)]
  for ni in 0..<result.nNets:
    for li, (inD, outD) in dims:
      let pLen = (inD * outD + 3) div 4
      var l = TrnLayer(inDim: inD, outDim: outD)
      l.packed = newSeq[uint8](pLen)
      l.alpha = newSeq[float32](outD)
      l.bias = newSeq[float32](outD)
      ensure(pos + pLen + outD * 8 <= raw.len, "TRN1 truncado")
      copyMem(addr l.packed[0], unsafeAddr raw[pos], pLen); pos += pLen
      copyMem(addr l.alpha[0], unsafeAddr raw[pos], outD * 4); pos += outD * 4
      copyMem(addr l.bias[0], unsafeAddr raw[pos], outD * 4); pos += outD * 4
      result.nets[ni].layers[li] = l
  ensure(pos == raw.len, "Bytes extras em TRN1")

proc trnStats(m: TrnModel): tuple[zerosPct: float, totalWeights: int] =
  var zeros = 0
  var total = 0
  for net in m.nets:
    for l in net.layers:
      let nW = l.inDim * l.outDim
      total += nW
      for idx in 0..<nW:
        if ((l.packed[idx shr 2] shr ((idx and 3) * 2)) and 3'u8) == 0'u8: inc zeros
  result = (100.0 * zeros.float / max(1, total).float, total)

# Direct 2-bit packed CPU inference — zero float32 matrix expansion!
proc evalTrnSparse(m: TrnModel, ativos: seq[(int, float32)]): Pred24 =
  var scores = newSeq[float](m.nNets)
  var probs: array[4, float]
  var acc1 = newSeq[float32](m.h1)
  var acc2 = newSeq[float32](m.h2)
  var acc3 = newSeq[float32](m.outDim)
  for ni in 0..<m.nNets:
    let l1 = m.nets[ni].layers[0]
    let l2 = m.nets[ni].layers[1]
    let l3 = m.nets[ni].layers[2]
    zeroMem(addr acc1[0], m.h1 * 4)
    for (r, v) in ativos:
      let base = r * m.h1
      for c in 0..<m.h1:
        let idx = base + c
        let code = (l1.packed[idx shr 2] shr ((idx and 3) * 2)) and 3'u8
        if code == 1'u8: acc1[c] += v
        elif code == 2'u8: acc1[c] -= v
    for c in 0..<m.h1:
      let val = acc1[c] * l1.alpha[c] + l1.bias[c]
      acc1[c] = if val > 0.0'f32: val else: 0.0'f32
    zeroMem(addr acc2[0], m.h2 * 4)
    for r in 0..<m.h1:
      let v = acc1[r]
      if v == 0.0'f32: continue
      let base = r * m.h2
      for c in 0..<m.h2:
        let idx = base + c
        let code = (l2.packed[idx shr 2] shr ((idx and 3) * 2)) and 3'u8
        if code == 1'u8: acc2[c] += v
        elif code == 2'u8: acc2[c] -= v
    for c in 0..<m.h2:
      let val = acc2[c] * l2.alpha[c] + l2.bias[c]
      acc2[c] = if val > 0.0'f32: val else: 0.0'f32
    zeroMem(addr acc3[0], m.outDim * 4)
    for r in 0..<m.h2:
      let v = acc2[r]
      if v == 0.0'f32: continue
      let base = r * m.outDim
      for c in 0..<m.outDim:
        let idx = base + c
        let code = (l3.packed[idx shr 2] shr ((idx and 3) * 2)) and 3'u8
        if code == 1'u8: acc3[c] += v
        elif code == 2'u8: acc3[c] -= v
    var o: array[OutDim, float]
    for c in 0..<OutDim:
      o[c] = (acc3[c] * l3.alpha[c] + l3.bias[c]).float
    result.meanD += o[0]
    result.meanE += o[1]
    scores[ni] = 2.0 * o[0] + o[1]
    for k in 0..3:
      result.logits[k] += o[2 + k]
      probs[k] += sigmoid(o[2 + k])
  let nf = m.nNets.float
  result.meanD /= nf; result.meanE /= nf
  let meanS = 2.0 * result.meanD + result.meanE
  var varS = 0.0
  for s in scores: varS += (s - meanS) * (s - meanS)
  result.stdScore = sqrt(varS / nf)
  for k in 0..3:
    result.logits[k] /= nf; probs[k] /= nf
  result.pDps = probs[0]; result.pEhp = probs[1]; result.pPhys = probs[2]; result.pAll = probs[3]

# -------------------- AdamW & Per-col ternarization --------------------
proc initAdamBuf(n: int): AdamBuf =
  result.m = newSeq[float32](n)
  result.v = newSeq[float32](n)

proc adamwStepCpu(w: var seq[float32], g: seq[float32], buf: var AdamBuf, lr, wd: float32, step: int) =
  const b1 = 0.9'f32
  const b2 = 0.999'f32
  const eps = 1e-8'f32
  let bc1 = 1.0'f32 - pow(b1, step.float32)
  let bc2 = 1.0'f32 - pow(b2, step.float32)
  for i in 0..<w.len:
    let gi = g[i]
    buf.m[i] = b1 * buf.m[i] + (1.0'f32 - b1) * gi
    buf.v[i] = b2 * buf.v[i] + (1.0'f32 - b2) * gi * gi
    let mHat = buf.m[i] / bc1
    let vHat = buf.v[i] / bc2
    w[i] = w[i] * (1.0'f32 - lr * wd) - lr * mHat / (sqrt(vHat) + eps)

proc ternarizePerCol(w: seq[float32], inDim, outDim: int, thresh = 0.7): seq[float32] =
  var colSumAbs = newSeq[float](outDim)
  for r in 0..<inDim:
    let base = r * outDim
    for c in 0..<outDim: colSumAbs[c] += abs(w[base + c].float)
  var delta = newSeq[float32](outDim)
  for c in 0..<outDim: delta[c] = float32(thresh * colSumAbs[c] / max(1, inDim).float)
  var nzSum = newSeq[float](outDim)
  var nzCnt = newSeq[int](outDim)
  var signs = newSeq[int8](w.len)
  for r in 0..<inDim:
    let base = r * outDim
    for c in 0..<outDim:
      let x = w[base + c]
      if x > delta[c]:
        signs[base + c] = 1; nzSum[c] += x.float; inc nzCnt[c]
      elif x < -delta[c]:
        signs[base + c] = -1; nzSum[c] += -x.float; inc nzCnt[c]
  var alpha = newSeq[float32](outDim)
  for c in 0..<outDim:
    if nzCnt[c] > 0: alpha[c] = float32(nzSum[c] / nzCnt[c].float)
  result = newSeq[float32](w.len)
  for r in 0..<inDim:
    let base = r * outDim
    for c in 0..<outDim:
      let s = signs[base + c]
      if s > 0: result[base + c] = alpha[c]
      elif s < 0: result[base + c] = -alpha[c]

proc uploadInto(dst: Tensor[float32], data: seq[float32]) =
  let tmp = clDevUpload(data)
  clDevCopy(dst.dataPtrCuda, tmp, data.len)
  clDevFree(tmp, data.len)

# -------------------- Historical dataset helper --------------------
proc loadHist(v: JsonNode): tuple[
  histX: seq[seq[(int, float32)]], histD, histE: seq[float],
  replayX: seq[seq[float32]], replayD, replayE: seq[float]
] =
  let base = getEnv("TORCHNIM_ROOT", "D:/projetos/torchnim") / "trabalho/v22"
  let orig = parseFile(base / "receitas-v22.vocab.json")
  let data = readFile(base / "receitas-v22.bin")
  proc intAt(i: int): int =
    var val: int32
    copyMem(addr val, unsafeAddr data[i], 4)
    val.int
  proc flt(i: int): float =
    var val: float32
    copyMem(addr val, unsafeAddr data[i], 4)
    val.float
  let n = intAt(11)
  let od = intAt(15)
  let dim = v["dim"].getInt
  let start = 23 + n * od * 4
  var remap = newSeq[int](od)
  for (group, key) in [("classe", "classes"), ("ascendencia", "ascendencias"), ("nivel", ""), ("nos", "nos"), ("gems", "gems"), ("skillPrincipal", "gems"), ("slotRaridade", "slots"), ("bases", "bases"), ("mods", "mods"), ("modsValor", "mods")]:
    let before = orig["layout"][group].getInt
    let after = v["layout"][group].getInt
    if group == "nivel": remap[before] = after
    else:
      let width = if key == "slots": orig["raridades"].len else: 1
      for i, elem in orig[key].getElems:
        let j = v[key].getElems.find(elem)
        ensure(j >= 0, "Token ausente no vocab: " & elem.getStr)
        for k in 0..<width: remap[before + i * width + k] = after + j * width + k
  for i in 0..<n:
    let dLog = flt(start + 8 * i)
    let eLog = flt(start + 8 * i + 4)
    let dm = flt(start + 8 * n + 8 * i)
    let em = flt(start + 8 * n + 8 * i + 4)
    if dm <= 0 or em <= 0: continue
    if data[data.len - n + i] != '\0':
      let d = exp(dLog) - 1.0
      let e = exp(eLog) - 1.0
      if min(d, e) <= 0: continue
      var sp: seq[(int, float32)]
      for k, j in remap:
        let val = float32(flt(23 + (i * od + k) * 4))
        if val != 0: sp.add (j, val)
      result.histX.add sp
      result.histD.add d
      result.histE.add e
    else:
      var x = newSeq[float32](dim)
      for k, newId in remap: x[newId] = float32(flt(23 + (i * od + k) * 4))
      result.replayX.add x
      result.replayD.add dLog
      result.replayE.add eLog

# -------------------- Subcommand 1: treinar --------------------
proc cmdTreinar(modelDir, outDir: string, epochs, h1, h2: int, extraCsv: string, thresh = 0.7) =
  ensure(openclAvailable(), "Sem OpenCL")
  ensure(epochs > 0 and h1 > 0 and h2 > 0, "Parametros invalidos")
  createDir(outDir)
  let v = parseFile(modelDir / "receitas.vocab.json")
  let dim = v["dim"].getInt

  var trainRows, holdRows: seq[Sample]
  var idByHash: Table[string, int]
  var seenHashes: HashSet[string]
  var holdHashes: HashSet[string]
  for line in lines(modelDir / "split.tsv"):
    if line.len == 0 or line.startsWith("skill\t"): continue
    let parts = line.split('\t')
    let isHold = parts[4] == "true"
    var s = Sample(
      skill: parts[0], path: parts[1], hash: parts[2],
      hold: isHold, isLocal: true,
      x: codificarComVocab(readFile(parts[1]), v, false, true),
      d: parseFloat(parts[6]), e: parseFloat(parts[7]), s: parseFloat(parts[8]),
      pass: [parseFloat(parts[9]), parseFloat(parts[10]), parseFloat(parts[11]), parseFloat(parts[12])]
    )
    seenHashes.incl s.hash
    if isHold:
      holdHashes.incl s.hash
      holdRows.add s
    else:
      idByHash[s.hash] = trainRows.len
      trainRows.add s

  # Optional extra PoB2-labeled sources (strictly excluding frozen holdout!)
  var extraAdded = 0
  if extraCsv.len > 0:
    var controls: Table[string, JsonNode]
    for slug in ["Arc", "IceShot", "Eviscerate"]:
      controls[slug] = parseFile("trabalho/conjunta02" / slug / "memoria.json")["campea"]["pob"]
    for rawSrc in extraCsv.split(','):
      let src = rawSrc.strip
      if src.len == 0 or not dirExists(src): continue
      for slug in ["Arc", "IceShot", "Eviscerate"]:
        let dir = src / slug
        if not fileExists(dir / "memoria.json"): continue
        let m = parseFile(dir / "memoria.json")
        if not m.hasKey("trials"): continue
        let trialsArr = m["trials"]
        let ctrl =
          if trialsArr.len > 0 and trialsArr[0].hasKey("stage") and trialsArr[0]["stage"].getStr == "controle" and
              trialsArr[0].hasKey("pob") and trialsArr[0]["pob"].kind == JObject:
            trialsArr[0]["pob"]
          else:
            controls[slug]
        for t in trialsArr:
          if not t.hasKey("pob") or t["pob"].kind != JObject: continue
          let p = t["pob"]
          if t.hasKey("valid") and t["valid"].kind == JBool and not t["valid"].getBool: continue
          if p.hasKey("errors") and p["errors"].getElems.anyIt(it.getStr notin ["combinedDps", "totalEhp", "lifeRegen", "maxHitPhys", "fireRes", "coldRes", "lightRes", "chaosRes", "sem ganho de recuperacao"]): continue
          let d = p{"combinedDps"}.getFloat
          let e = p{"totalEhp"}.getFloat
          let h = p{"maxHitPhys"}.getFloat
          if min(d, min(e, h)) <= 0 or p{"effectivePassivePoints"}.getInt != 122 or p{"ascPointsUsed"}.getInt != 8: continue
          let fname =
            if t.hasKey("file") and t["file"].kind == JString and t["file"].getStr.len > 0: t["file"].getStr
            elif t.hasKey("id"): "teste" & $t["id"].getInt & ".xml"
            else: ""
          if fname.len == 0 or not fileExists(dir / fname): continue
          let xmlPath = dir / fname
          let hash = $secureHashFile(xmlPath)
          if hash in holdHashes or hash in seenHashes: continue
          seenHashes.incl hash
          let pDps = if d >= ctrl["combinedDps"].getFloat - 1e-6: 1.0 else: 0.0
          let pEhp = if e >= ctrl["totalEhp"].getFloat - 1e-6: 1.0 else: 0.0
          let pPhys = if h >= ctrl["maxHitPhys"].getFloat - 1e-6: 1.0 else: 0.0
          var pAll = 1.0
          for fk in Floors:
            if p{fk} == nil or p{fk}.getFloat < ctrl[fk].getFloat - 1e-6:
              pAll = 0.0; break
          let idx = trainRows.len
          idByHash[hash] = idx
          trainRows.add Sample(
            skill: slug, path: xmlPath, hash: hash, hold: false, isLocal: true,
            x: codificarComVocab(readFile(xmlPath), v, false, true),
            d: ln(1.0 + d), e: ln(1.0 + e), s: 2.0 * ln(d) + ln(e) + ln(h),
            pass: [pDps, pEhp, pPhys, pAll]
          )
          inc extraAdded

  let nLocal = trainRows.len
  var posCounts: array[4, int]
  for r in trainRows:
    for k in 0..3:
      if r.pass[k] > 0.5: inc posCounts[k]
  var posWeight: array[4, float]
  for k in 0..3:
    posWeight[k] = clamp((nLocal - posCounts[k]).float / max(1, posCounts[k]).float, 1.0, 10.0)

  var pairs: seq[Pair]
  for line in lines(modelDir / "pairs.tsv"):
    if line.len == 0 or line.startsWith("winner\t"): continue
    let parts = line.split('\t')
    if parts[0] in idByHash and parts[1] in idByHash:
      pairs.add (idByHash[parts[0]], idByHash[parts[1]])
  # Add pairs from extra PoB2 samples if any
  if extraAdded > 0:
    var prng = initRand(9901)
    for i in (nLocal - extraAdded)..<nLocal:
      var others: seq[int]
      for j in 0..<nLocal:
        if trainRows[j].skill == trainRows[i].skill and abs(trainRows[j].s - trainRows[i].s) > 0.02: others.add j
      prng.shuffle(others)
      for j in others[0..<min(others.len, 16)]:
        pairs.add (if trainRows[i].s > trainRows[j].s: (i, j) else: (j, i))
  if pairs.len > 25000:
    var prng = initRand(9900)
    prng.shuffle(pairs)
    pairs.setLen(25000)

  let hd = loadHist(v)
  for i in 0..<hd.replayX.len:
    trainRows.add Sample(x: hd.replayX[i], d: hd.replayD[i], e: hd.replayE[i], isLocal: false)
  let size = trainRows.len
  echo "TREINAR dim=", dim, " h1=", h1, " h2=", h2, " thresh=", thresh, " trainLocal=", nLocal, " (extra=", extraAdded, ") replay100=", hd.replayX.len, " hold=", holdRows.len, " pairs=", pairs.len, " epochs=", epochs

  var flat = newSeq[float32](size * dim)
  for i, t in trainRows: copyMem(addr flat[i * dim], unsafeAddr t.x[0], dim * 4)
  let xGpu = tensor(flat, @[size, dim], false).opencl()
  defer: clDevFree(xGpu.dataPtrCuda, xGpu.numel)

  var model = TrnModel(dim: dim, h1: h1, h2: h2, outDim: OutDim, nNets: 5, nets: newSeq[TrnNet](5))
  let started = epochTime()
  setSyncAllGrads(false)
  defer: setSyncAllGrads(true)
  for idx in 0..4:
    var rng = initRand(7700 + idx)
    proc initLat(cnt: int, scale: float): seq[float32] =
      result = newSeq[float32](cnt)
      for i in 0..<cnt: result[i] = float32(rng.rand(-scale..scale))
    var w1 = initLat(dim * h1, sqrt(2.0 / dim.float))
    var b1 = newSeq[float32](h1)
    var w2 = initLat(h1 * h2, sqrt(2.0 / h1.float))
    var b2 = newSeq[float32](h2)
    var w3 = initLat(h2 * OutDim, sqrt(2.0 / h2.float))
    var b3 = newSeq[float32](OutDim)
    var sumD, sumE = 0.0
    for t in trainRows: sumD += t.d; sumE += t.e
    b3[0] = float32(sumD / size.float)
    b3[1] = float32(sumE / size.float)
    var aw1 = initAdamBuf(w1.len); var ab1 = initAdamBuf(b1.len)
    var aw2 = initAdamBuf(w2.len); var ab2 = initAdamBuf(b2.len)
    var aw3 = initAdamBuf(w3.len); var ab3 = initAdamBuf(b3.len)
    var net: NetObj
    net.l1.weight = tensor(ternarizePerCol(w1, dim, h1, thresh), @[dim, h1], true).openclLeaf()
    net.l1.bias = tensor(b1, @[h1], true).openclLeaf()
    net.l2.weight = tensor(ternarizePerCol(w2, h1, h2, thresh), @[h1, h2], true).openclLeaf()
    net.l2.bias = tensor(b2, @[h2], true).openclLeaf()
    net.l3.weight = tensor(ternarizePerCol(w3, h2, OutDim, thresh), @[h2, OutDim], true).openclLeaf()
    net.l3.bias = tensor(b3, @[OutDim], true).openclLeaf()
    let params = parameters(net.l1) & parameters(net.l2) & parameters(net.l3)
    for epoch in 0..<epochs:
      let lr = float32(0.00005 + 0.00245 * 0.5 * (1.0 + cos(PI * epoch.float / epochs.float)))
      if epoch > 0:
        uploadInto(net.l1.weight, ternarizePerCol(w1, dim, h1, thresh))
        uploadInto(net.l1.bias, b1)
        uploadInto(net.l2.weight, ternarizePerCol(w2, h1, h2, thresh))
        uploadInto(net.l2.bias, b2)
        uploadInto(net.l3.weight, ternarizePerCol(w3, h2, OutDim, thresh))
        uploadInto(net.l3.bias, b3)
      let pred = forward(net.l3, relu(forward(net.l2, relu(forward(net.l1, xGpu)))))
      let y = clDevDownload(pred.dataPtrCuda, size * OutDim)
      var grad = newSeq[float32](size * OutDim)
      var mse, bce, rank: float
      for i, t in trainRows:
        let bi = i * OutDim
        for k in 0..1:
          let errR = y[bi + k].float - (if k == 0: t.d else: t.e)
          mse += errR * errR
          grad[bi + k] = float32(errR / size.float)
        if t.isLocal:
          for k in 0..3:
            let p = sigmoid(y[bi + 2 + k].float)
            let tgt = t.pass[k]
            let wp = if tgt > 0.5: posWeight[k] else: 1.0
            bce += -wp * (tgt * ln(p + 1e-7) + (1.0 - tgt) * ln(1.0 - p + 1e-7))
            grad[bi + 2 + k] = float32(wp * (p - tgt) / (2.0 * nLocal.float))
      for (a, b) in pairs:
        let margin = (2 * (y[a * OutDim] - y[b * OutDim]) + (y[a * OutDim + 1] - y[b * OutDim + 1])).float * 4.0
        let bounded = clamp(margin, -50.0, 50.0)
        rank += ln(1.0 + exp(-bounded))
        let g = float32(-0.12 * 4.0 / (1.0 + exp(bounded)) / pairs.len.float)
        for k in 0..1:
          grad[a * OutDim + k] += g * float32(2 - k)
          grad[b * OutDim + k] -= g * float32(2 - k)
      ensure(classify(mse + rank + bce) notin {fcNan, fcInf, fcNegInf}, "NaN")
      if epoch mod 200 == 0 or epoch == epochs - 1:
        echo "net", idx, " ep", epoch, " mse=", mse / (2 * size).float, " rank=", rank / max(1, pairs.len).float, " bce=", bce / (4 * nLocal).float
      let dy = tensor(grad, @[size, OutDim], false).opencl()
      let loss = (pred * dy).sum()
      zeroGrad(params)
      loss.backward()
      for p in params: syncGrad(p)
      let gw1 = net.l1.weight.grad; let gb1 = net.l1.bias.grad
      let gw2 = net.l2.weight.grad; let gb2 = net.l2.bias.grad
      let gw3 = net.l3.weight.grad; let gb3 = net.l3.bias.grad
      freeGraph(loss)
      clDevFree(dy.dataPtrCuda, dy.numel)
      let step = epoch + 1
      adamwStepCpu(w1, gw1, aw1, lr, 0.001'f32, step)
      adamwStepCpu(b1, gb1, ab1, lr, 0.0'f32, step)
      adamwStepCpu(w2, gw2, aw2, lr, 0.001'f32, step)
      adamwStepCpu(b2, gb2, ab2, lr, 0.0'f32, step)
      adamwStepCpu(w3, gw3, aw3, lr, 0.001'f32, step)
      adamwStepCpu(b3, gb3, ab3, lr, 0.0'f32, step)
    for p in params: clDevFree(p.dataPtrCuda, p.numel)
    clDevEmptyCache()
    model.nets[idx].layers[0] = packTernaryLayer(w1, b1, dim, h1, thresh)
    model.nets[idx].layers[1] = packTernaryLayer(w2, b2, h1, h2, thresh)
    model.nets[idx].layers[2] = packTernaryLayer(w3, b3, h2, OutDim, thresh)
  let elapsed = epochTime() - started
  let trnPath = outDir / "modelo.trn"
  saveTrn(trnPath, model)
  copyFile(modelDir / "receitas.vocab.json", outDir / "receitas.vocab.json")
  let fileBytes = getFileSize(trnPath)
  let stats = trnStats(model)

  # Evaluate strictly from reloaded 2-bit packed file!
  let reloaded = loadTrn(trnPath)
  var report = "skill\tsha1\tlogD\tlogE\tlogScore\tpassDps\tpassEhp\tpassPhys\tpassAll\tpredD\tpredE\tstdScore\tpDps\tpEhp\tpPhys\tpAll\n"
  var holdErrD, holdErrE: seq[float]
  var bySkillY, bySkillP: Table[string, seq[float]]
  var bySkillPassAll, bySkillPassDps: Table[string, seq[int]]
  var bySkillPAll, bySkillPDps: Table[string, seq[float]]
  for r in holdRows:
    var sp: seq[(int, float32)]
    for k, val in r.x:
      if val != 0: sp.add (k, val)
    let pred = evalTrnSparse(reloaded, sp)
    holdErrD.add 100.0 * abs((exp(pred.meanD) - 1.0) / (exp(r.d) - 1.0) - 1.0)
    holdErrE.add 100.0 * abs((exp(pred.meanE) - 1.0) / (exp(r.e) - 1.0) - 1.0)
    bySkillY.mgetOrPut(r.skill, @[]).add r.s
    bySkillP.mgetOrPut(r.skill, @[]).add 2.0 * pred.meanD + pred.meanE
    bySkillPassAll.mgetOrPut(r.skill, @[]).add int(r.pass[3])
    bySkillPassDps.mgetOrPut(r.skill, @[]).add int(r.pass[0])
    bySkillPAll.mgetOrPut(r.skill, @[]).add pred.pAll
    bySkillPDps.mgetOrPut(r.skill, @[]).add pred.pDps
    report.add [r.skill, r.hash, $r.d, $r.e, $r.s, $int(r.pass[0]), $int(r.pass[1]), $int(r.pass[2]), $int(r.pass[3]),
      $pred.meanD, $pred.meanE, $pred.stdScore, $pred.pDps, $pred.pEhp, $pred.pPhys, $pred.pAll].join("\t") & "\n"
  writeFile(outDir / "holdout.tsv", report)
  var histErrD, histErrE = newSeq[float](hd.histX.len)
  for i in 0..<hd.histX.len:
    let pred = evalTrnSparse(reloaded, hd.histX[i])
    histErrD[i] = 100.0 * abs((exp(pred.meanD) - 1.0) / hd.histD[i] - 1.0)
    histErrE[i] = 100.0 * abs((exp(pred.meanE) - 1.0) / hd.histE[i] - 1.0)
  let histDps = medianVal(histErrD)
  let histEhp = medianVal(histErrE)
  let holdDps = medianVal(holdErrD)
  let holdEhp = medianVal(holdErrE)
  var spSum = 0.0
  var minAuc = NaN
  var skillJson = newJObject()
  for sk in ["Arc", "IceShot", "Eviscerate"]:
    let sp = spearman(bySkillY[sk], bySkillP[sk])
    let aa = aucScore(bySkillPassAll[sk], bySkillPAll[sk])
    let ad = aucScore(bySkillPassDps[sk], bySkillPDps[sk])
    spSum += sp
    for av in [aa, ad]:
      if not av.isNaN:
        minAuc = if minAuc.isNaN: av else: min(minAuc, av)
    skillJson[sk] = %*{"n": bySkillY[sk].len, "spearman": sp,
      "aucAll": (if aa.isNaN: newJNull() else: %aa),
      "aucDps": (if ad.isNaN: newJNull() else: %ad)}
  let avgSp = spSum / 3.0
  let sizeMb = fileBytes.float / (1024.0 * 1024.0)
  echo "DONE ", outDir, " | ", elapsed, " s | trn=", fileBytes, " B (", sizeMb, " MB) | zeros=", stats.zerosPct, "% | histDPS=", histDps, "% histEHP=", histEhp, "% | holdDPS=", holdDps, "% holdEHP=", holdEhp, "% | avgSp=", avgSp, " minAUC=", minAuc
  writeFile(outDir / "summary.json", pretty(%*{
    "dim": dim, "h1": h1, "h2": h2, "thresh": thresh, "epochs": epochs, "trainLocal": nLocal, "extraAdded": extraAdded,
    "replay": hd.replayX.len, "holdout": holdRows.len, "pairs": pairs.len, "seconds": elapsed,
    "trnFile": trnPath, "trnBytes": fileBytes, "sizeMb": sizeMb, "sparsityPct": stats.zerosPct,
    "histDps": histDps, "histEhp": histEhp, "holdDps": holdDps, "holdEhp": holdEhp,
    "avgSpearman": avgSp, "minAuc": minAuc, "skills": skillJson
  }))

# -------------------- Subcommand 2: bench --------------------
proc cmdBench(trnPath, vocabPath, modelDir: string, lote: int) =
  ensure(openclAvailable(), "Sem OpenCL")
  let m = loadTrn(trnPath)
  let v = parseFile(vocabPath)
  let hd = loadHist(v)
  let nBench = min(lote, hd.histX.len)
  let xs = hd.histX[0..<nBench]
  echo "BENCH trn=", trnPath, " (", getFileSize(trnPath), " B) dim=", m.dim, " h1=", m.h1, " h2=", m.h2, " lote=", nBench

  # 1) CPU 2-bit packed (no expansion)
  discard evalTrnSparse(m, xs[0])
  let t0 = getMonoTime()
  var outCpu = newSeq[Pred24](nBench)
  for i in 0..<nBench: outCpu[i] = evalTrnSparse(m, xs[i])
  let dtCpu2 = (getMonoTime() - t0).inNanoseconds.float / 1e9
  echo "CPU_2BIT_PACKED: ", dtCpu2, " s | ", nBench.float / dtCpu2, " julgamentos/s"

  # 2) CPU float32 teacher (if same architecture)
  let teacherPath = modelDir / "pesos-receita.bin"
  if m.h1 == 256 and m.h2 == 128 and fileExists(teacherPath):
    let f32 = carregarEnsemble24(teacherPath, m.dim, "relu")
    discard f32.avaliar24(xs[0])
    let t1 = getMonoTime()
    for i in 0..<nBench: discard f32.avaliar24(xs[i])
    let dtF32 = (getMonoTime() - t1).inNanoseconds.float / 1e9
    echo "CPU_FLOAT32:     ", dtF32, " s | ", nBench.float / dtF32, " julgamentos/s"

  # 3) RX 6600 OpenCL (same batch)
  var flat = newSeq[float32](nBench * m.dim)
  for i in 0..<nBench:
    for (j, val) in xs[i]: flat[i * m.dim + j] = val
  let xGpu = clDevUpload(flat)
  let h1Buf = clDevAlloc(nBench * m.h1)
  let h2Buf = clDevAlloc(nBench * m.h2)
  let outBuf = clDevAlloc(nBench * m.outDim)
  defer:
    clDevFree(xGpu, flat.len)
    clDevFree(h1Buf, nBench * m.h1)
    clDevFree(h2Buf, nBench * m.h2)
    clDevFree(outBuf, nBench * m.outDim)
  type GpuNet = object
    w1, b1, w2, b2, w3, b3: ptr float32
  var gNets = newSeq[GpuNet](m.nNets)
  for ni in 0..<m.nNets:
    gNets[ni] = GpuNet(
      w1: clDevUpload(expandLayer(m.nets[ni].layers[0])), b1: clDevUpload(m.nets[ni].layers[0].bias),
      w2: clDevUpload(expandLayer(m.nets[ni].layers[1])), b2: clDevUpload(m.nets[ni].layers[1].bias),
      w3: clDevUpload(expandLayer(m.nets[ni].layers[2])), b3: clDevUpload(m.nets[ni].layers[2].bias)
    )
  defer:
    for ni in 0..<m.nNets:
      let l = m.nets[ni].layers
      clDevFree(gNets[ni].w1, l[0].inDim * l[0].outDim); clDevFree(gNets[ni].b1, l[0].outDim)
      clDevFree(gNets[ni].w2, l[1].inDim * l[1].outDim); clDevFree(gNets[ni].b2, l[1].outDim)
      clDevFree(gNets[ni].w3, l[2].inDim * l[2].outDim); clDevFree(gNets[ni].b3, l[2].outDim)
  proc runGpuPass(): seq[Pred24] =
    result = newSeq[Pred24](nBench)
    for ni in 0..<m.nNets:
      tnClMatmul(xGpu, gNets[ni].w1, h1Buf, nBench.cint, m.dim.cint, m.h1.cint)
      tnClBinary(0, 1, h1Buf, gNets[ni].b1, h1Buf, (nBench * m.h1).cint, m.h1.cint)
      tnClUnary(0, h1Buf, h1Buf, (nBench * m.h1).cint, 0)
      tnClMatmul(h1Buf, gNets[ni].w2, h2Buf, nBench.cint, m.h1.cint, m.h2.cint)
      tnClBinary(0, 1, h2Buf, gNets[ni].b2, h2Buf, (nBench * m.h2).cint, m.h2.cint)
      tnClUnary(0, h2Buf, h2Buf, (nBench * m.h2).cint, 0)
      tnClMatmul(h2Buf, gNets[ni].w3, outBuf, nBench.cint, m.h2.cint, m.outDim.cint)
      tnClBinary(0, 1, outBuf, gNets[ni].b3, outBuf, (nBench * m.outDim).cint, m.outDim.cint)
      let vals = clDevDownload(outBuf, nBench * m.outDim)
      for i in 0..<nBench:
        let bi = i * m.outDim
        result[i].meanD += vals[bi].float / m.nNets.float
        result[i].meanE += vals[bi + 1].float / m.nNets.float
        for k in 0..3: result[i].logits[k] += vals[bi + 2 + k].float / m.nNets.float
  discard runGpuPass()
  clDevSync()
  let t2 = getMonoTime()
  let outGpu = runGpuPass()
  clDevSync()
  let dtGpu = (getMonoTime() - t2).inNanoseconds.float / 1e9
  var maxErr = 0.0
  for i in 0..<nBench:
    maxErr = max(maxErr, max(abs(outCpu[i].meanD - outGpu[i].meanD), abs(outCpu[i].meanE - outGpu[i].meanE)))
    for k in 0..3: maxErr = max(maxErr, abs(outCpu[i].logits[k] - outGpu[i].logits[k]))
  echo "GPU_RX6600:      ", dtGpu, " s | ", nBench.float / dtGpu, " julgamentos/s | maxErr=", maxErr
  ensure(maxErr < 0.001, "Divergencia CPU 2-bit vs GPU: " & $maxErr)

# -------------------- Subcommand 3: buscar --------------------
proc chunk(s, left, right: string): string =
  let a = s.find(left)
  let b = s.find(right, a + left.len)
  ensure(a >= 0 and b >= 0, left)
  s[a..<b + right.len]
proc field(s, k: string): string = chunk(s, k & "=\"", "\"").split('"')[1]
proc splitXml(x: string): array[3, string] =
  let i = x.find("<Skills "); let j = x.find("<Items ")
  ensure(i > 0 and j > i, "XML invalido")
  [x[0..<i], x[i..<j], x[j..^1]]
proc assemble(p: Panel, id: array[3, int]): string = p.part[0][id[0]] & p.part[1][id[1]] & p.part[2][id[2]]

proc loadPanels(dir, branch: string): Panel =
  let m = parseFile(dir / "memoria.json")
  let r = parseFile(branch / "memoria.json")
  let xml = readFile(dir / "campea.xml")
  let base = splitXml(xml)
  let asc0 = m["trials"][0]["ascNodes"].getElems.mapIt($it.getInt)
  var ascs: seq[(string, string, seq[string])]
  var changes: array[3, seq[(string, string)]]
  proc lines(s: string): seq[string] = chunk(s, "<Skill enabled=", "</Skill>").splitLines.filterIt("<Gem " in it)
  let original = lines(base[1])
  var gemLines = original[1..^1]
  for k in 0..2: changes[k].add ("", "")
  let raw0 = splitXml(readFile(dir / "teste0.xml"))
  for t in m["trials"]:
    if t["stage"].getStr notin ["controle", "isolada"]: continue
    let raw = readFile(dir / ("teste" & $t["id"].getInt & ".xml"))
    let x = splitXml(raw)
    if t["genes"][5].getInt != 0 or t["id"].getInt == 0:
      ascs.add (field(x[0], "ascendClassName"), field(x[0], "ascendClassId"), t["ascNodes"].getElems.mapIt($it.getInt))
    if t["genes"][4].getInt != 0 and t["merit"].getFloat > 0:
      for l in lines(x[1])[1..^1]:
        if l notin gemLines: gemLines.add l
    for k in 0..2:
      if t["genes"][k + 1].getInt == 0: continue
      var prev, newVal: string
      for i in 1..14:
        let token = "<Item id=\"" & $i & "\">"
        if token notin x[2]: continue
        let a = chunk(raw0[2], token, "</Item>")
        let b = chunk(x[2], token, "</Item>")
        if a != b:
          if prev == "": prev = a
          newVal = b
      let start = raw0[2].find(prev)
      let stop = x[2].find(newVal) + newVal.len
      changes[k].add (raw0[2][start..<raw0[2].len - (x[2].len - stop)], x[2][start..<stop])
  var p: Panel
  for k in 0..2: p.part[k].add base[k]; p.tags[k].add "controle"
  var seen: array[3, HashSet[string]]
  proc add(k: int, s, key, tag: string) =
    if not seen[k].containsOrIncl(key): p.part[k].add s; p.tags[k].add tag
  seen[2].incl base[2]
  for i, a in changes[0]:
    for j, b in changes[1]:
      for h, c in changes[2]:
        var s = raw0[2]
        for pair in [a, b, c]:
          if pair[0] != "":
            ensure(pair[0] in s, "Sobreposicao")
            s = s.replace(pair[0], pair[1])
        add(2, s, s, $[i, j, h])
  proc treeKey(s: string): string = field(s, "ascendClassId") & ":" & field(s, "nodes").split(',').sorted.join(",")
  seen[0].incl treeKey(base[0])
  for t in r["trials"]:
    let s = splitXml(readFile(branch / ("teste" & $t["id"].getInt & ".xml")))[0]
    let ns = field(s, "nodes").split(',')
    let normal = ns.filterIt(it notin asc0)
    for i, (name, aid, an) in ascs:
      let merged = normal & an
      if merged.toHashSet.len != 130: continue
      let head = s.replace(ns.join(","), merged.join(",")).replace("ascendClassName=\"" & field(s, "ascendClassName") & "\"", "ascendClassName=\"" & name & "\"").replace("ascendClassId=\"" & field(s, "ascendClassId") & "\"", "ascendClassId=\"" & aid & "\"")
      add(0, head, treeKey(head), $t["id"].getInt & "/" & $i)
  var graph: Table[int, JsonNode]
  for n in parseFile(dir / "indice.json")["arvore"]: graph[n["id"].getInt] = n
  let ns = field(base[0], "nodes").split(',').mapIt(parseInt(it))
  let normal = ns.filterIt(it notin m["campea"]["ascNodes"].getElems.mapIt(it.getInt))
  let sk = field(xml, "className")
  var leaves: seq[(int, int)]
  var attack, defense: seq[int]
  let rawTree = parseFile(getEnv("APPDATA") / "Path of Building Community (PoE2)" / "TreeData" / field(xml, "treeVersion") / "tree.json")["nodes"]
  proc neighbours(id: int): seq[int] = graph[id]["adjacentes"].getElems.mapIt(it.getInt)
  for n in normal:
    let key = graph[n]["nome"].getStr
    let txt = graph[n]["mods"].getElems.mapIt(it.getStr).join(" ").toLowerAscii
    if neighbours(n).countIt(it in normal) == 1 and key notin ["Attribute", "Jewel Socket"] and
        not rawTree[$n].hasKey("isAttribute") and "strength" notin txt and "maximum" notin txt and
        "energy shield" notin txt and "evasion" notin txt and "resistances" notin txt:
      let penalty = if " if " in txt or "cost life" in txt or "last eight seconds" in txt or "reduced attack speed" in txt or (sk == "Ranger" and "lightning damage" in txt): 0
        elif not rawTree[$n].hasKey("isNotable"): 1 else: 2
      leaves.add (penalty, n)
    for nb in neighbours(n):
      if nb in ns or nb notin graph or $nb notin rawTree: continue
      let data = rawTree[$nb]
      if ["isAttribute", "ascendancyName", "isJewelSocket", "isKeystone", "isMastery", "isAscendancyStart", "isOnlyImage", "isMultipleChoiceOption", "unlockConstraint", "isOnlyWeaponSet", "isQuestReward"].anyIt(data.hasKey(it)): continue
      let text = graph[nb]["mods"].getElems.mapIt(it.getStr).join(" ").toLowerAscii
      if ["minion", "companion", "while", " if ", "recently", "totem", "shapeshift", "with lightning skills"].anyIt(it in text): continue
      let speed = if sk == "Sorceress": "cast speed" else: "attack speed"
      let guard = if sk == "Sorceress": "increased maximum energy shield" elif sk == "Ranger": "increased evasion rating" else: "increased armour"
      if speed in text and nb notin attack: attack.add nb
      if guard in text and "break" notin text and nb notin defense: defense.add nb
  leaves.sort(); attack.sort(); defense.sort()
  proc mutate(cut, grow: seq[int], kind: string) =
    let kept = normal.filterIt(it notin cut)
    for n in grow:
      if not neighbours(n).anyIt(it in kept): return
    let merged = ns.filterIt(it notin cut) & grow
    if merged.toHashSet.len != 130: return
    let tree = base[0].replace(field(base[0], "nodes"), merged.mapIt($it).join(","))
    add(0, tree, treeKey(tree), kind & ":" & $cut & ">" & $grow)
  for i in 0..<min(6, leaves.len):
    for a in attack[0..<min(4, attack.len)]:
      mutate(@[leaves[i][1]], @[a], "speed")
      for j in 0..<i:
        for b in defense[0..<min(3, defense.len)]:
          mutate(@[leaves[i][1], leaves[j][1]], @[a, b], "pair")
  seen[1].incl original[1..^1].sorted.join("|")
  proc choose(start: int, chosen: seq[string]) =
    if chosen.len == 5:
      let s = base[1].replace(original[1..^1].join("\n"), chosen.join("\n"))
      add(1, s, chosen.sorted.join("|"), chosen.mapIt(field(it, "nameSpec")).join("|"))
    else:
      for i in start..gemLines.len - (5 - chosen.len): choose(i + 1, chosen & gemLines[i])
  choose(0, @[])
  result = p

proc extractOverrideNodes(headXml: string): HashSet[int] =
  for attrName in ["strNodes", "dexNodes", "intNodes"]:
    let key = attrName & "=\""
    let a = headXml.find(key)
    if a < 0: continue
    let b = headXml.find('"', a + key.len)
    if b < 0: continue
    for tok in headXml[a + key.len ..< b].split(','):
      let t = tok.strip
      if t.len > 0: result.incl parseInt(t)

proc buildFullTreeAdj(rawTree: JsonNode, className: string): tuple[startId: int, rootNeighbors: HashSet[int], adj: Table[int, seq[int]]] =
  var seenEdge: HashSet[(int, int)]
  var adj: Table[int, seq[int]]
  var startId = 0
  for idStr, nd in rawTree:
    var id: int
    try: id = parseInt(idStr)
    except ValueError: continue
    if nd.hasKey("classesStart"):
      for cs in nd["classesStart"].getElems:
        if cs.getStr == className: startId = id
    if nd.hasKey("connections"):
      for c in nd["connections"].getElems:
        if c.hasKey("id"):
          let nb = c["id"].getInt
          if id != nb:
            if not seenEdge.containsOrIncl((id, nb)): adj.mgetOrPut(id, @[]).add nb
            if not seenEdge.containsOrIncl((nb, id)): adj.mgetOrPut(nb, @[]).add id
  var rootNeighbors: HashSet[int]
  if startId > 0 and startId in adj:
    for nb in adj[startId]:
      rootNeighbors.incl nb
  result = (startId, rootNeighbors, adj)

proc isTreeConnectedFromStart(ns: seq[int], rawTree: JsonNode, startId: int, adj: Table[int, seq[int]]): bool =
  if startId <= 0 or startId notin adj: return true
  var normSet: HashSet[int]
  for n in ns:
    let k = $n
    if k in rawTree:
      let nd = rawTree[k]
      if nd.hasKey("ascendancyName") or nd.hasKey("isAscendancyStart"): continue
    normSet.incl n
  if normSet.len == 0: return false
  var vis: HashSet[int]
  var q: seq[int]
  for nb in adj[startId]:
    if nb in normSet and not vis.containsOrIncl(nb):
      q.add nb
  var qi = 0
  while qi < q.len:
    let cur = q[qi]; inc qi
    if cur in adj:
      for nb in adj[cur]:
        if nb in normSet and not vis.containsOrIncl(nb):
          q.add nb
  vis.len == normSet.len

proc parseAttrLine(ln: string, totals: var array[3, int]) =
  var s = ln.strip.toLowerAscii
  if s.len == 0 or s.startsWith("rarity:") or s.startsWith("item level:") or s.startsWith("quality:") or s.startsWith("sockets:") or s.startsWith("implicits:") or s.startsWith("rune:") or s.startsWith("variant:"): return
  # Strip leading {tags:...} / {enchant} / {rune} / {crafted}
  while s.startsWith("{"):
    let e = s.find('}')
    if e < 0: break
    s = s[e + 1 ..^ 1].strip
  if not s.startsWith("+"): return
  var i = 1
  while i < s.len and s[i] in Digits: inc i
  if i == 1: return
  let val = parseInt(s[1 ..< i])
  let rest = s[i ..^ 1].strip
  if rest.startsWith("to strength"): totals[0] += val
  elif rest.startsWith("to dexterity"): totals[1] += val
  elif rest.startsWith("to intelligence"): totals[2] += val
  elif rest.startsWith("to all attributes"):
    totals[0] += val; totals[1] += val; totals[2] += val
  elif rest.startsWith("to strength and dexterity"):
    totals[0] += val; totals[1] += val
  elif rest.startsWith("to strength and intelligence"):
    totals[0] += val; totals[2] += val
  elif rest.startsWith("to dexterity and intelligence"):
    totals[1] += val; totals[2] += val

proc countItemAttrBonus(itemsXml: string): array[3, int] =
  var pos = 0
  while true:
    let a = itemsXml.find("<Item id=\"", pos)
    if a < 0: break
    let b = itemsXml.find("</Item>", a)
    if b < 0: break
    for ln in itemsXml[a ..< b].splitLines:
      parseAttrLine(ln, result)
    pos = b + 7

proc attrOk(candItemsXml: string, baseBonus: array[3, int]): bool =
  let cb = countItemAttrBonus(candItemsXml)
  cb[0] >= baseBonus[0] and cb[1] >= baseBonus[1] and cb[2] >= baseBonus[2]

proc loadPanelsFromBase(baseDir, slug: string): Panel =
  let baseMem = parseFile(baseDir / slug / "memoria.json")["campea"]
  let baseXmlPath = baseDir / slug / "campea.xml"
  let xml = readFile(baseXmlPath)
  let base = splitXml(xml)
  var p: Panel
  p.proveniencia = "semente_sinergias"
  p.baseXml = baseXmlPath.replace('\\', '/')
  p.aux = if baseMem.hasKey("aux"): baseMem["aux"] else: newJArray()
  for k in 0..2:
    p.part[k].add base[k]
    p.tags[k].add "base"
  let baseUnique = if baseMem.hasKey("unique"): baseMem["unique"] else: newJObject()
  let baseAlloc = if baseMem.hasKey("alloc"): baseMem["alloc"] else: newJArray()
  p.itemUnique.add baseUnique
  p.itemAlloc.add baseAlloc

  var seen: array[3, HashSet[string]]
  proc treeKey(s: string): string = field(s, "ascendClassId") & ":" & field(s, "nodes").split(',').sorted.join(",")
  proc addPart(k: int, s, key, tag: string): bool =
    if not seen[k].containsOrIncl(key):
      p.part[k].add s; p.tags[k].add tag
      return true
    false
  seen[0].incl treeKey(base[0])
  seen[2].incl base[2]

  # Sockets required by base unique jewels so tree swaps never drop jewel sockets
  var reqSockets: HashSet[string]
  if baseUnique.kind == JObject:
    for slot, _ in baseUnique:
      if slot.startsWith("Jewel "):
        let sid = slot.split(' ')[^1]
        reqSockets.incl sid
  let baseAscId = field(base[0], "ascendClassId")
  let reqOvr = extractOverrideNodes(base[0])
  let baseAttrBonus = countItemAttrBonus(base[2])
  let baseClassName = field(xml, "className")
  let baseTreeJsonPath = getEnv("APPDATA") / "Path of Building Community (PoE2)" / "TreeData" / field(xml, "treeVersion") / "tree.json"
  var fullRawTree: JsonNode
  var fullStartId = 0
  var fullRootNbs: HashSet[int]
  var fullAdj: Table[int, seq[int]]
  if fileExists(baseTreeJsonPath):
    fullRawTree = parseFile(baseTreeJsonPath)["nodes"]
    (fullStartId, fullRootNbs, fullAdj) = buildFullTreeAdj(fullRawTree, baseClassName)

  proc hasReqSockets(headXml: string): bool =
    let nsStr = field(headXml, "nodes").split(',')
    let ns = nsStr.toHashSet
    if ns.len != 130: return false
    for sid in reqSockets:
      if sid notin ns: return false
    for oid in reqOvr:
      if $oid notin ns: return false
    if fullStartId > 0:
      var nsInt = newSeq[int](nsStr.len)
      for i, s in nsStr: nsInt[i] = parseInt(s)
      if not isTreeConnectedFromStart(nsInt, fullRawTree, fullStartId, fullAdj): return false
    true

  proc sameSockets(u: JsonNode): bool =
    if u == nil or u.kind != JObject: return false
    var uSocks: HashSet[string]
    for slot, _ in u:
      if slot.startsWith("Jewel "): uSocks.incl slot.split(' ')[^1]
    uSocks == reqSockets

  # Collect trees, support gems, and compatible item blocks from sinergias phases
  proc gemLinesOf(s: string): seq[string] =
    chunk(s, "<Skill enabled=", "</Skill>").splitLines.filterIt("<Gem " in it)
  let origGems = gemLinesOf(base[1])
  var gemPool = origGems[1..^1]
  seen[1].incl origGems[1..^1].sorted.join("|")

  for fase in ["triagem", "combos", "refino", "final"]:
    let fdir = "trabalho/sinergias" / fase / slug
    if not fileExists(fdir / "memoria.json"): continue
    let mem = parseFile(fdir / "memoria.json")
    if not mem.hasKey("trials"): continue
    for t in mem["trials"]:
      if not t.hasKey("file") or t["file"].kind != JString: continue
      let fp = fdir / t["file"].getStr
      if not fileExists(fp): continue
      let xRaw = readFile(fp)
      let x = splitXml(xRaw)
      # Trees: must have 130 unique nodes, same ascendancy, and keep all required jewel sockets
      if field(x[0], "ascendClassId") == baseAscId and hasReqSockets(x[0]):
        discard addPart(0, x[0], treeKey(x[0]), fase & ":" & t["file"].getStr)
      # Support gems pool (always keep main gem origGems[0] and aux skills untouched)
      for l in gemLinesOf(x[1])[1..^1]:
        if l notin gemPool and gemPool.len < 12:
          gemPool.add l
      # Item blocks: only accept if jewel sockets match base AND attributes never drop below base
      let u = if t.hasKey("unique"): t["unique"] else: baseUnique
      let al = if t.hasKey("alloc"): t["alloc"] else: baseAlloc
      if sameSockets(u) and attrOk(x[2], baseAttrBonus):
        if addPart(2, x[2], x[2], fase & ":" & t["file"].getStr):
          p.itemUnique.add u
          p.itemAlloc.add al

  # Local safe tree mutations on base[0] (preserve attributes, jewel sockets, and 130 distinct nodes)
  let idxPath = "trabalho/conjunta02" / slug / "indice.json"
  let treeJsonPath = getEnv("APPDATA") / "Path of Building Community (PoE2)" / "TreeData" / field(xml, "treeVersion") / "tree.json"
  if fileExists(idxPath) and fileExists(treeJsonPath):
    var graph: Table[int, JsonNode]
    for n in parseFile(idxPath)["arvore"]: graph[n["id"].getInt] = n
    let rawTree = parseFile(treeJsonPath)["nodes"]
    let ns = field(base[0], "nodes").split(',').mapIt(parseInt(it))
    let nsSet = ns.toHashSet
    let baseClass = field(xml, "className")
    proc neighbours(id: int): seq[int] =
      if id in graph: graph[id]["adjacentes"].getElems.mapIt(it.getInt) else: @[]
    var leaves: seq[(int, int)]
    var attack, defense: seq[int]
    for n in ns:
      if n notin graph or $n notin rawTree: continue
      if $n in reqSockets or n in reqOvr or n in fullRootNbs: continue
      let data = rawTree[$n]
      if data.hasKey("ascendancyName") or data.hasKey("isAscendancyStart") or data.hasKey("isJewelSocket") or data.hasKey("isAttribute"): continue
      let txt = graph[n]["mods"].getElems.mapIt(it.getStr).join(" ").toLowerAscii
      if neighbours(n).countIt(it in nsSet) == 1 and
          "strength" notin txt and "dexterity" notin txt and "intelligence" notin txt and
          "maximum" notin txt and "energy shield" notin txt and "evasion" notin txt and "resistances" notin txt:
        let penalty = if " if " in txt or "cost life" in txt or "last eight seconds" in txt: 0
          elif not data.hasKey("isNotable"): 1 else: 2
        leaves.add (penalty, n)
      for nb in neighbours(n):
        if nb in nsSet or nb notin graph or $nb notin rawTree: continue
        let nd = rawTree[$nb]
        if ["isAttribute", "ascendancyName", "isJewelSocket", "isKeystone", "isMastery", "isAscendancyStart", "isOnlyImage", "isMultipleChoiceOption", "unlockConstraint", "isOnlyWeaponSet", "isQuestReward"].anyIt(nd.hasKey(it)): continue
        let nt = graph[nb]["mods"].getElems.mapIt(it.getStr).join(" ").toLowerAscii
        if ["minion", "companion", "while", " if ", "recently", "totem", "shapeshift"].anyIt(it in nt): continue
        let speed = if baseClass == "Sorceress": "cast speed" else: "attack speed"
        let guard = if baseClass == "Sorceress": "increased maximum energy shield" elif baseClass == "Ranger": "increased evasion rating" else: "increased armour"
        if speed in nt and nb notin attack: attack.add nb
        if guard in nt and "break" notin nt and nb notin defense: defense.add nb
    leaves.sort(); attack.sort(); defense.sort()
    proc mutate(cut, grow: seq[int], kind: string) =
      let kept = ns.filterIt(it notin cut)
      for g in grow:
        if not neighbours(g).anyIt(it in kept): return
      let merged = kept & grow
      if merged.toHashSet.len != 130: return
      let tree = base[0].replace(field(base[0], "nodes"), merged.mapIt($it).join(","))
      if hasReqSockets(tree):
        discard addPart(0, tree, treeKey(tree), kind & ":" & $cut & ">" & $grow)
    for i in 0..<min(8, leaves.len):
      for a in attack[0..<min(5, attack.len)]:
        mutate(@[leaves[i][1]], @[a], "speed")
        for j in 0..<i:
          for b in defense[0..<min(4, defense.len)]:
            mutate(@[leaves[i][1], leaves[j][1]], @[a, b], "pair")

  # All 5-of-N support gem combinations (preserving main gem + all aux skills)
  let origBlock = origGems[1..^1].join("\n")
  proc choose(start: int, chosen: seq[string]) =
    if chosen.len == 5:
      let s = base[1].replace(origBlock, chosen.join("\n"))
      discard addPart(1, s, chosen.sorted.join("|"), chosen.mapIt(field(it, "nameSpec")).join("|"))
    else:
      for i in start..gemPool.len - (5 - chosen.len): choose(i + 1, chosen & gemPool[i])
  choose(0, @[])
  result = p

proc replaceItemRunes(itemXml: string, newRunes: seq[(string, string)]): string =
  let lines = itemXml.splitLines
  var outLines: seq[string]
  var runesDone = false
  var enchDone = false
  for ln in lines:
    let tr = ln.strip
    if tr.startsWith("Rune:"):
      if not runesDone:
        for (rName, _) in newRunes:
          outLines.add("Rune: " & rName)
        runesDone = true
    elif tr.startsWith("{enchant}{rune}"):
      if not enchDone:
        for (_, rEnch) in newRunes:
          outLines.add(rEnch)
        enchDone = true
    else:
      outLines.add(ln)
  if not runesDone or not enchDone: return itemXml
  outLines.join("\n")

proc extractRunePairs(xmlText, targetItemId: string): seq[(string, string)] =
  let token = "<Item id=\"" & targetItemId & "\">"
  let a = xmlText.find(token)
  if a < 0: return
  let b = xmlText.find("</Item>", a + token.len)
  if b < 0: return
  let body = xmlText[a + token.len ..< b]
  var rNames, rEnch: seq[string]
  for ln in body.splitLines:
    let tr = ln.strip
    if tr.startsWith("Rune:"): rNames.add(tr[5..^1].strip)
    elif tr.startsWith("{enchant}{rune}"): rEnch.add(tr)
  if rNames.len > 0 and rNames.len == rEnch.len:
    for i in 0..<rNames.len:
      result.add (rNames[i], rEnch[i])

proc collectItemBlocks(itemsXml: string): Table[string, string] =
  var pos = 0
  while true:
    let a = itemsXml.find("<Item id=\"", pos)
    if a < 0: break
    let idEnd = itemsXml.find("\"", a + 10)
    if idEnd < 0: break
    let id = itemsXml[a + 10 ..< idEnd]
    let b = itemsXml.find("</Item>", idEnd)
    if b < 0: break
    result[id] = itemsXml[a ..< b + 7]
    pos = b + 7

proc loadSynthPanel(baseDir, slug: string): Panel =
  # Start from loadPanelsFromBase (preserves base[0..2], unique, alloc, aux, reqSockets, safe tree mutations, support gems)
  var p = loadPanelsFromBase(baseDir, slug)
  p.proveniencia = "sintese_sinergias"
  let baseXml = p.part[0][0] & p.part[1][0] & p.part[2][0]
  let baseItems = collectItemBlocks(p.part[2][0])
  let baseUnique = p.itemUnique[0]
  let baseAlloc = p.itemAlloc[0]
  let baseClass = field(baseXml, "className")
  let isSpell = (baseClass == "Sorceress")

  # 1) Harvest compatible (runeName, enchantLine) pairs from local PoB2 XMLs for this slug + universal damage runes
  var weaponRunes: seq[(string, string)]
  var armorRunes: seq[(string, string)]
  var seenW, seenA: HashSet[string]
  proc addRune(dst: var seq[(string, string)], seen: var HashSet[string], pair: (string, string)) =
    if pair[0].len == 0 or pair[1].len == 0: return
    if not seen.containsOrIncl(pair[0] & "|" & pair[1]): dst.add pair

  let scanRoots = [
    "trabalho/sinergias/triagem" / slug,
    "trabalho/sinergias/combos" / slug,
    "trabalho/sinergias/refino" / slug,
    "trabalho/sinergias/final" / slug,
    "trabalho/estrategia01" / slug,
    "trabalho/estrategia-continua" / slug,
    "trabalho/conjunta02" / slug
  ]
  for root in scanRoots:
    if not dirExists(root): continue
    var countFiles = 0
    for kind, fp in walkDir(root):
      if kind != pcFile or not fp.endsWith(".xml"): continue
      inc countFiles
      if countFiles > 60: break
      let raw = readFile(fp)
      for rp in extractRunePairs(raw, "1"):
        let el = rp[1].toLowerAscii
        if isSpell and ("attack" in el or "physical damage" in el): continue
        if (not isSpell) and ("spell" in el): continue
        addRune(weaponRunes, seenW, rp)
      for aid in ["2", "3", "4", "5"]:
        for rp in extractRunePairs(raw, aid):
          addRune(armorRunes, seenA, rp)

  # Ensure strong universal weapon runes from local catalog are always explored
  let universalAttack = [
    ("Farrul&apos;s Rune of the Hunt", "{enchant}{rune}50% increased Attack Damage against Rare or Unique Enemies"),
    ("Fenumus&apos; Rune of Agony", "{enchant}{rune}Gain 13% of Damage as Extra Chaos Damage"),
    ("Perfect Glacial Rune", "{enchant}{rune}Gain 18% of Damage as Extra Cold Damage"),
    ("Perfect Storm Rune", "{enchant}{rune}Gain 18% of Damage as Extra Lightning Damage"),
    ("Saqawal&apos;s Rune of the Sky", "{enchant}{rune}Gain 5% of Damage as Extra Damage of all Elements"),
    ("Soul Core of Citaqualotl", "{enchant}{rune}40% increased Elemental Damage with Attacks"),
    ("Soul Core of Quipolatl", "{enchant}{rune}5% increased Attack Speed"),
    ("Soul Core of Ticaba", "{enchant}{rune}+5% to Critical Damage Bonus")
  ]
  let universalSpell = [
    ("Hedgewitch Assandra&apos;s Rune of Wisdom", "{enchant}{rune}+1 to Level of all Spell Skills"),
    ("Perfect Iron Rune", "{enchant}{rune}60% increased Spell Damage"),
    ("Fenumus&apos; Rune of Agony", "{enchant}{rune}Gain 13% of Damage as Extra Chaos Damage"),
    ("Perfect Glacial Rune", "{enchant}{rune}Gain 18% of Damage as Extra Cold Damage"),
    ("Perfect Storm Rune", "{enchant}{rune}Gain 18% of Damage as Extra Lightning Damage"),
    ("Saqawal&apos;s Rune of the Sky", "{enchant}{rune}Gain 5% of Damage as Extra Damage of all Elements"),
    ("Perfect Vision Rune", "{enchant}{rune}28% increased Critical Hit Chance for Spells"),
    ("Soul Core of Vizoma", "{enchant}{rune}20% increased Critical Hit Chance for Spells")
  ]
  if isSpell:
    for rp in universalSpell: addRune(weaponRunes, seenW, rp)
  else:
    for rp in universalAttack: addRune(weaponRunes, seenW, rp)

  addRune(armorRunes, seenA, ("Perfect Body Rune", "{enchant}{rune}+90 to maximum Life"))
  addRune(armorRunes, seenA, ("Perfect Desert Rune", "{enchant}{rune}+22% to Fire Resistance"))
  addRune(armorRunes, seenA, ("Tecrod&apos;s Gaze", "{enchant}{rune}+90 to maximum Life"))

  # 2) Synthesize new <Items> blocks by swapping weapon runes (pairs) x armor/helm/gloves/boots runes x whole RARE slot swaps
  let baseAttrBonus = countItemAttrBonus(p.part[2][0])
  var seenItems: HashSet[string]
  for x in p.part[2]: seenItems.incl x
  proc addSynthItem(newItemsXml, tag: string) =
    if p.part[2].len >= 900: return
    if not attrOk(newItemsXml, baseAttrBonus): return
    if not seenItems.containsOrIncl(newItemsXml):
      p.part[2].add newItemsXml
      p.tags[2].add tag
      p.itemUnique.add baseUnique
      p.itemAlloc.add baseAlloc

  # 2a) Harvest distinct RARE item blocks per slot id from local folders for the same slug (preserves base UNIQUEs)
  var rarePool: Table[string, seq[string]]
  var seenRare: HashSet[string]
  let rareRoots = [
    "trabalho/continuo_mec01/r03/sinergias" / slug,
    "trabalho/sinergias/final" / slug,
    "trabalho/sinergias/refino" / slug,
    "trabalho/sinergias/combos" / slug,
    "trabalho/sinergias/triagem" / slug,
    "trabalho/estrategia01" / slug,
    "trabalho/estrategia-continua" / slug,
    "trabalho/conjunta02" / slug
  ]
  for root in rareRoots:
    if not dirExists(root): continue
    var cnt = 0
    for kind, fp in walkDir(root):
      if kind != pcFile or not fp.endsWith(".xml"): continue
      inc cnt
      if cnt > 40: break
      let raw = readFile(fp)
      let iPos = raw.find("<Items ")
      if iPos < 0: continue
      let blocks = collectItemBlocks(raw[iPos ..^ 1])
      for idStr, blk in blocks:
        if idStr notin baseItems: continue
        if "Rarity: RARE" notin baseItems[idStr]: continue
        if "Rarity: RARE" notin blk: continue
        if blk == baseItems[idStr]: continue
        if not seenRare.containsOrIncl(idStr & "|" & blk):
          if rarePool.mgetOrPut(idStr, @[]).len < 12:
            rarePool[idStr].add blk

  # Add single-slot rare swaps and 2-slot joint rare swaps
  var rareSlotIds: seq[string]
  for idStr, list in rarePool:
    if list.len > 0: rareSlotIds.add idStr
  rareSlotIds.sort()
  for idStr in rareSlotIds:
    let origBlk = baseItems[idStr]
    for ri, newBlk in rarePool[idStr]:
      addSynthItem(p.part[2][0].replace(origBlk, newBlk), "r" & idStr & ":" & $ri)
  for i in 0..<rareSlotIds.len:
    let id1 = rareSlotIds[i]
    for j in (i+1)..<rareSlotIds.len:
      let id2 = rareSlotIds[j]
      let orig1 = baseItems[id1]
      let orig2 = baseItems[id2]
      for a in 0..<min(4, rarePool[id1].len):
        for b in 0..<min(4, rarePool[id2].len):
          addSynthItem(p.part[2][0].replace(orig1, rarePool[id1][a]).replace(orig2, rarePool[id2][b]), "rr:" & id1 & "[" & $a & "]+" & id2 & "[" & $b & "]")

  if "1" in baseItems:
    let wOrig = baseItems["1"]
    let wOrigRunes = extractRunePairs(p.part[2][0], "1")
    let nSockets = wOrigRunes.len
    if nSockets >= 1:
      var wVariants: seq[(string, string)] # (newBlock, tag)
      if nSockets == 1:
        for r1 in weaponRunes:
          let nb = replaceItemRunes(wOrig, @[r1])
          if nb != wOrig: wVariants.add (nb, "w:" & r1[0])
      else:
        for i, r1 in weaponRunes:
          for j in i..<weaponRunes.len:
            let r2 = weaponRunes[j]
            var rs = @[r1, r2]
            while rs.len < nSockets: rs.add r1
            let nb = replaceItemRunes(wOrig, rs)
            if nb != wOrig: wVariants.add (nb, "w:" & r1[0] & "+" & r2[0])
      # First add pure weapon rune variants
      for (nb, tg) in wVariants:
        addSynthItem(p.part[2][0].replace(wOrig, nb), tg)
      # Then combine top weapon variants with single-slot defense/res rune swaps on slots 2,4,5
      var defVariants: seq[(string, string, string)] # (oldBlock, newBlock, tag)
      for aid in ["2", "4", "5"]:
        if aid notin baseItems: continue
        let aOrig = baseItems[aid]
        let aRunes = extractRunePairs(p.part[2][0], aid)
        if aRunes.len != 1: continue
        if "Rarity: UNIQUE" in aOrig and aid != "2": continue
        for r in armorRunes:
          let nb = replaceItemRunes(aOrig, @[r])
          if nb != aOrig: defVariants.add (aOrig, nb, "d" & aid & ":" & r[0])
      for (aOrig, aNew, dtg) in defVariants:
        addSynthItem(p.part[2][0].replace(aOrig, aNew), dtg)
        for vi in 0..<min(20, wVariants.len):
          let (wNew, wtg) = wVariants[vi]
          addSynthItem(p.part[2][0].replace(wOrig, wNew).replace(aOrig, aNew), wtg & "|" & dtg)

  # 3) Expand tree part[0] with more safe 1-for-1 and 2-for-2 mutations (preserving reqSockets, attributes, 130 nodes)
  let baseAscId = field(p.part[0][0], "ascendClassId")
  var seenTrees: HashSet[string]
  proc tKey(s: string): string = field(s, "ascendClassId") & ":" & field(s, "nodes").split(',').sorted.join(",")
  for t in p.part[0]: seenTrees.incl tKey(t)
  var reqSockets: HashSet[string]
  if baseUnique.kind == JObject:
    for slot, _ in baseUnique:
      if slot.startsWith("Jewel "): reqSockets.incl slot.split(' ')[^1]
  let reqOvr = extractOverrideNodes(p.part[0][0])
  let idxPath = "trabalho/conjunta02" / slug / "indice.json"
  let treeJsonPath = getEnv("APPDATA") / "Path of Building Community (PoE2)" / "TreeData" / field(baseXml, "treeVersion") / "tree.json"
  if fileExists(idxPath) and fileExists(treeJsonPath):
    var graph: Table[int, JsonNode]
    for n in parseFile(idxPath)["arvore"]: graph[n["id"].getInt] = n
    let rawTree = parseFile(treeJsonPath)["nodes"]
    let (sStartId, sRootNbs, sAdj) = buildFullTreeAdj(rawTree, baseClass)
    let ns = field(p.part[0][0], "nodes").split(',').mapIt(parseInt(it))
    let nsSet = ns.toHashSet
    proc neighbours(id: int): seq[int] =
      if id in graph: graph[id]["adjacentes"].getElems.mapIt(it.getInt) else: @[]
    var leaves: seq[int]
    var grows: seq[int]
    for n in ns:
      if n notin graph or $n notin rawTree or $n in reqSockets or n in reqOvr or n in sRootNbs: continue
      let data = rawTree[$n]
      if data.hasKey("ascendancyName") or data.hasKey("isAscendancyStart") or data.hasKey("isJewelSocket") or data.hasKey("isAttribute"): continue
      let txt = graph[n]["mods"].getElems.mapIt(it.getStr).join(" ").toLowerAscii
      if neighbours(n).countIt(it in nsSet) == 1 and
          "strength" notin txt and "dexterity" notin txt and "intelligence" notin txt and
          "maximum life" notin txt and "energy shield" notin txt and "resistances" notin txt:
        leaves.add n
      for nb in neighbours(n):
        if nb in nsSet or nb notin graph or $nb notin rawTree: continue
        let nd = rawTree[$nb]
        if ["isAttribute", "ascendancyName", "isJewelSocket", "isKeystone", "isMastery", "isAscendancyStart", "isOnlyImage", "isMultipleChoiceOption", "unlockConstraint", "isOnlyWeaponSet", "isQuestReward"].anyIt(nd.hasKey(it)): continue
        let nt = graph[nb]["mods"].getElems.mapIt(it.getStr).join(" ").toLowerAscii
        if ["minion", "companion", "totem", "shapeshift"].anyIt(it in nt): continue
        if (["damage", "critical", "cast speed", "attack speed", "life", "energy shield", "evasion", "armour"].anyIt(it in nt)) and nb notin grows:
          grows.add nb
    leaves.sort(); grows.sort()
    proc addMutTree(cut, grow: seq[int], tag: string) =
      if p.part[0].len >= 240: return
      let kept = ns.filterIt(it notin cut)
      for g in grow:
        if not neighbours(g).anyIt(it in kept): return
      let merged = kept & grow
      if merged.toHashSet.len != 130: return
      if not isTreeConnectedFromStart(merged, rawTree, sStartId, sAdj): return
      let head = p.part[0][0].replace(field(p.part[0][0], "nodes"), merged.mapIt($it).join(","))
      let hSet = field(head, "nodes").split(',').toHashSet
      if field(head, "ascendClassId") != baseAscId: return
      for sid in reqSockets:
        if sid notin hSet: return
      for oid in reqOvr:
        if $oid notin hSet: return
      let k = tKey(head)
      if not seenTrees.containsOrIncl(k):
        p.part[0].add head; p.tags[0].add tag
    for l in leaves[0..<min(12, leaves.len)]:
      for g in grows[0..<min(12, grows.len)]:
        addMutTree(@[l], @[g], "s1:" & $l & ">" & $g)
    for i in 0..<min(8, leaves.len):
      for j in (i+1)..<min(8, leaves.len):
        for gi in 0..<min(6, grows.len):
          for gj in (gi+1)..<min(6, grows.len):
            addMutTree(@[leaves[i], leaves[j]], @[grows[gi], grows[gj]], "s2:" & $leaves[i] & "," & $leaves[j] & ">" & $grows[gi] & "," & $grows[gj])
    for i in 0..<min(5, leaves.len):
      for j in (i+1)..<min(5, leaves.len):
        for h in (j+1)..<min(5, leaves.len):
          for gi in 0..<min(5, grows.len):
            for gj in (gi+1)..<min(5, grows.len):
              for gk in (gj+1)..<min(5, grows.len):
                addMutTree(@[leaves[i], leaves[j], leaves[h]], @[grows[gi], grows[gj], grows[gk]], "s3:" & $leaves[i] & "," & $leaves[j] & "," & $leaves[h] & ">" & $grows[gi] & "," & $grows[gj] & "," & $grows[gk])
    for i in 0..<min(5, leaves.len):
      for j in (i+1)..<min(5, leaves.len):
        for h in (j+1)..<min(5, leaves.len):
          for q in (h+1)..<min(5, leaves.len):
            for gi in 0..<min(4, grows.len):
              for gj in (gi+1)..<min(4, grows.len):
                for gk in (gj+1)..<min(4, grows.len):
                  for gl in (gk+1)..<min(4, grows.len):
                    addMutTree(@[leaves[i], leaves[j], leaves[h], leaves[q]], @[grows[gi], grows[gj], grows[gk], grows[gl]], "s4:" & $leaves[i] & "," & $leaves[j] & "," & $leaves[h] & "," & $leaves[q] & ">" & $grows[gi] & "," & $grows[gj] & "," & $grows[gk] & "," & $grows[gl])
  result = p

proc cmdBuscarImpl(trnPath, vocabPath, splitPath, outDir: string, count, seed: int, extraKnownDirs: seq[string], sinBaseDir: string, useSynth = false) =
  ensure(not dirExists(outDir), "Escolha pasta nova: " & outDir)
  ensure(openclAvailable(), "Sem OpenCL")
  let m = loadTrn(trnPath)
  let vocab = parseFile(vocabPath)
  var known: HashSet[string]
  for line in lines(splitPath):
    if line.len > 0 and not line.startsWith("skill\t"): known.incl line.split('\t')[3]
  var knownXmlHashes: HashSet[string]
  for kd in extraKnownDirs:
    if not dirExists(kd): continue
    for slug in ["Arc", "IceShot", "Eviscerate"]:
      let memPath = kd / slug / "memoria.json"
      if not fileExists(memPath): continue
      let mem = parseFile(memPath)
      if not mem.hasKey("trials"): continue
      for t in mem["trials"]:
        if t.hasKey("stage") and t["stage"].getStr == "controle": continue
        if t.hasKey("hash") and t["hash"].kind == JString:
          knownXmlHashes.incl t["hash"].getStr
  createDir(outDir)
  for rawSlug in ["Arc", "IceShot", "Eviscerate"]:
    let slug = rawSlug
    let dest = outDir / slug
    createDir(dest)
    var panel = if useSynth: loadSynthPanel(sinBaseDir, slug) elif sinBaseDir.len > 0: loadPanelsFromBase(sinBaseDir, slug) else: loadPanels("trabalho/conjunta02" / slug, "trabalho/ramos02" / slug)
    var sizes = [panel.part[0].len, panel.part[1].len, panel.part[2].len]
    proc encode(id: array[3, int]): seq[float32] = codificarComVocab(panel.assemble(id), vocab, true, true)
    let original = encode([0, 0, 0])
    var blocks: array[3, seq[Sparse]]
    for k in 0..2:
      var distinctIn: HashSet[seq[(int, float32)]]
      var kept: seq[int]
      for i in 0..<sizes[k]:
        var id: array[3, int]; id[k] = i
        let f = encode(id)
        var sp: Sparse
        for j, val in f:
          let delta = if k == 0: val else: val - original[j]
          if delta != 0: sp.add (j, delta)
        if not distinctIn.containsOrIncl(sp):
          blocks[k].add sp; kept.add i
      panel.part[k] = kept.mapIt(panel.part[k][it])
      panel.tags[k] = kept.mapIt(panel.tags[k][it])
      if k == 2 and panel.itemUnique.len == sizes[2]:
        panel.itemUnique = kept.mapIt(panel.itemUnique[it])
        panel.itemAlloc = kept.mapIt(panel.itemAlloc[it])
      sizes[k] = kept.len
    let space = sizes[0] * sizes[1] * sizes[2]
    let targetCount = min(count, space)
    # GPU block projection buffers for arbitrary h1/h2
    type ProjNet = object
      proj: array[3, ptr float32]
      w2, b2, w3, b3: ptr float32
    var pNets = newSeq[ProjNet](m.nNets)
    let h1Buf = clDevAlloc(BatchGpu * m.h1)
    let tmpBuf = clDevAlloc(BatchGpu * m.h1)
    let h2Buf = clDevAlloc(BatchGpu * m.h2)
    let outBuf = clDevAlloc(BatchGpu * m.outDim)
    for ni in 0..<m.nNets:
      let w1 = expandLayer(m.nets[ni].layers[0])
      let b1 = m.nets[ni].layers[0].bias
      for k in 0..2:
        var table = newSeq[float32](blocks[k].len * m.h1)
        for r, feats in blocks[k]:
          if k == 0:
            for j in 0..<m.h1: table[r * m.h1 + j] = b1[j]
          for (idx, val) in feats:
            for j in 0..<m.h1: table[r * m.h1 + j] += val * w1[idx * m.h1 + j]
        pNets[ni].proj[k] = clDevUpload(table)
      pNets[ni].w2 = clDevUpload(expandLayer(m.nets[ni].layers[1]))
      pNets[ni].b2 = clDevUpload(m.nets[ni].layers[1].bias)
      pNets[ni].w3 = clDevUpload(expandLayer(m.nets[ni].layers[2]))
      pNets[ni].b3 = clDevUpload(m.nets[ni].layers[2].bias)
    defer:
      clDevSync()
      for ni in 0..<m.nNets:
        for k in 0..2: clDevFree(pNets[ni].proj[k], blocks[k].len * m.h1)
        clDevFree(pNets[ni].w2, m.h1 * m.h2); clDevFree(pNets[ni].b2, m.h2)
        clDevFree(pNets[ni].w3, m.h2 * m.outDim); clDevFree(pNets[ni].b3, m.outDim)
      clDevFree(h1Buf, BatchGpu * m.h1); clDevFree(tmpBuf, BatchGpu * m.h1)
      clDevFree(h2Buf, BatchGpu * m.h2); clDevFree(outBuf, BatchGpu * m.outDim)
    proc predictIds(ids: seq[array[3, int]]): seq[Pred24] =
      let n = ids.len.cint
      var keys: array[3, ptr int32]
      for k in 0..2:
        var a = newSeq[int](n)
        for i, id in ids: a[i] = id[k]
        keys[k] = clDevUploadI32(a)
      defer:
        for k in 0..2: clDevFreeI32(keys[k], n)
      result = newSeq[Pred24](n)
      var sumS = newSeq[float](n)
      var sumS2 = newSeq[float](n)
      var sumP = newSeq[array[4, float]](n)
      for ni in 0..<m.nNets:
        tnClEmbedding(pNets[ni].proj[0], keys[0], h1Buf, n, m.h1.cint)
        for k in 1..2:
          tnClEmbedding(pNets[ni].proj[k], keys[k], tmpBuf, n, m.h1.cint)
          tnClBinary(0, 0, h1Buf, tmpBuf, h1Buf, n * m.h1.cint, 1)
        tnClUnary(0, h1Buf, h1Buf, n * m.h1.cint, 0)
        tnClMatmul(h1Buf, pNets[ni].w2, h2Buf, n, m.h1.cint, m.h2.cint)
        tnClBinary(0, 1, h2Buf, pNets[ni].b2, h2Buf, n * m.h2.cint, m.h2.cint)
        tnClUnary(0, h2Buf, h2Buf, n * m.h2.cint, 0)
        tnClMatmul(h2Buf, pNets[ni].w3, outBuf, n, m.h2.cint, m.outDim.cint)
        tnClBinary(0, 1, outBuf, pNets[ni].b3, outBuf, n * m.outDim.cint, m.outDim.cint)
        let vals = clDevDownload(outBuf, n * m.outDim)
        for i in 0..<n:
          let bi = i * m.outDim
          let d = vals[bi].float; let e = vals[bi + 1].float
          result[i].meanD += d; result[i].meanE += e
          let s = 2.0 * d + e
          sumS[i] += s; sumS2[i] += s * s
          for k in 0..3:
            let lg = vals[bi + 2 + k].float
            result[i].logits[k] += lg
            sumP[i][k] += sigmoid(lg)
      let nf = m.nNets.float
      for i in 0..<n:
        result[i].meanD /= nf; result[i].meanE /= nf
        let mu = sumS[i] / nf
        result[i].stdScore = sqrt(max(0.0, sumS2[i] / nf - mu * mu))
        for k in 0..3:
          result[i].logits[k] /= nf; sumP[i][k] /= nf
        result[i].pDps = sumP[i][0]; result[i].pEhp = sumP[i][1]
        result[i].pPhys = sumP[i][2]; result[i].pAll = sumP[i][3]

    var rng = initRand(seed)
    var usedBits = newSeq[uint64]((space + 63) div 64)
    var usedCount = 0
    proc index(id: array[3, int]): int = (id[0] * sizes[1] + id[1]) * sizes[2] + id[2]
    proc markUsed(idx: int): bool =
      let w = idx shr 6; let mask = 1'u64 shl (idx and 63)
      if (usedBits[w] and mask) != 0: return false
      usedBits[w] = usedBits[w] or mask; inc usedCount; true
    var elite, local, disagree, randomPool: seq[Hit]
    var basePred: Pred24
    proc keep(top: var seq[Hit], h: Hit, lim = 256) =
      if top.len == lim and h.score <= top[^1].score: return
      var i = top.len
      while i > 0 and top[i - 1].score < h.score: dec i
      top.insert(h, i)
      if top.len > lim: top.setLen(lim)
    let started = epochTime()
    while usedCount < targetCount:
      var ids: seq[array[3, int]]
      let lim = min(BatchGpu, targetCount - usedCount)
      while ids.len < lim:
        var id: array[3, int]
        if usedCount == 0: id = [0, 0, 0]
        else:
          for k in 0..2: id[k] = rng.rand(sizes[k] - 1)
        if markUsed(index(id)): ids.add id
      let preds = predictIds(ids)
      if usedCount <= BatchGpu: basePred = preds[0]
      for i, v in preds:
        let id = ids[i]
        if id == [0, 0, 0]: continue
        let rawS = 2.0 * (v.meanD - basePred.meanD) + (v.meanE - basePred.meanE)
        let sc = rawS - 0.5 * v.stdScore + 2.0 * ln(max(0.01, v.pAll * v.pDps))
        keep(elite, (sc, rawS, id, v))
        if 0 in id: keep(local, (sc, rawS, id, v))
        keep(disagree, (v.stdScore, rawS, id, v), 128)
        if randomPool.len < 20 and rng.rand(1000) == 0: randomPool.add (sc, rawS, id, v)
    let elapsed = epochTime() - started
    var manifest = newJArray()
    var saved: HashSet[int]
    var skipped = 0
    proc save(h: Hit, stage: string) =
      if saved.containsOrIncl(index(h.id)): return
      let xml = panel.assemble(h.id)
      let xmlHash = $secureHash(xml)
      let vec = encode(h.id)
      if stage != "controle":
        var bytes = newString(vec.len * 4)
        copyMem(addr bytes[0], unsafeAddr vec[0], bytes.len)
        if ($secureHash(bytes) in known) or (xmlHash in knownXmlHashes):
          inc skipped; return
      var sp: Sparse
      for j, val in vec:
        if val != 0: sp.add (j, val)
      let cpu = evalTrnSparse(m, sp)
      ensure(max(abs(cpu.meanD - h.pred.meanD), abs(cpu.meanE - h.pred.meanE)) < 0.001, "CPU 2-bit vs GPU divergiu")
      let file = slug & "-" & $manifest.len & ".xml"
      writeFile(dest / file, xml)
      var entry = %*{
        "file": file, "id": h.id, "stage": stage,
        "logD": cpu.meanD, "logE": cpu.meanE, "stdScore": cpu.stdScore,
        "pDps": cpu.pDps, "pEhp": cpu.pEhp, "pPhys": cpu.pPhys, "pAll": cpu.pAll,
        "rawScore": h.rawScore, "score": h.score, "hash": xmlHash
      }
      if sinBaseDir.len > 0:
        entry["unique"] = panel.itemUnique[h.id[2]]
        entry["alloc"] = panel.itemAlloc[h.id[2]]
        entry["aux"] = panel.aux
        entry["proveniencia"] = %panel.proveniencia
      manifest.add(entry)
    save((0.0, 0.0, [0, 0, 0], basePred), "controle")
    for h in elite:
      if manifest.len >= 13: break
      save(h, "top")
    for h in local:
      if manifest.len >= 25: break
      save(h, "local")
    for h in disagree:
      if manifest.len >= 35: break
      save(h, "discordancia")
    for h in randomPool:
      if manifest.len >= 45: break
      save(h, "aleatoria")
    writeFile(outDir / (slug & ".json"), pretty(%*{
      "model": trnPath, "sizes": sizes, "space": space, "count": usedCount,
      "seconds": elapsed, "skippedKnown": skipped,
      "proveniencia": (if sinBaseDir.len > 0: panel.proveniencia else: "conjunta02_ramos02"),
      "baseXml": panel.baseXml,
      "tags": panel.tags, "trials": manifest
    }))
    echo "BUSCA ", slug, " ", usedCount, "/", space, " em ", elapsed, " s | XMLs=", manifest.len, " puladas=", skipped

proc cmdBuscar(trnPath, vocabPath, splitPath, outDir: string, count: int, seed = 8801, extraKnownDirs: seq[string] = @[]) =
  cmdBuscarImpl(trnPath, vocabPath, splitPath, outDir, count, seed, extraKnownDirs, "")

# -------------------- Subcommand 4: avaliar --------------------
proc evalDirMetrics(m: TrnModel, vocab: JsonNode, gpuDir: string): EvalSummary =
  var allErrD, allErrE, allY, allP: seq[float]
  var allPassAll, allPassDps: seq[int]
  var allPAll, allPDps: seq[float]
  var totTop, aprTop, totAll, aprAll = 0
  var globalBestDps, globalBestEhp = 0.0
  for slug in ["Arc", "IceShot", "Eviscerate"]:
    let mem = parseFile(gpuDir / slug / "memoria.json")
    var errD, errE, ys, ps: seq[float]
    var yAll, yDps: seq[int]
    var pAll, pDps: seq[float]
    var skTop, skAprTop, skAll, skAprAll = 0
    var bestDps, bestEhp = 0.0
    for t in mem["trials"]:
      if t["stage"].getStr == "controle": continue
      let p = t["pob"]
      let dReal = p["combinedDps"].getFloat
      let eReal = p["totalEhp"].getFloat
      let hReal = p["maxHitPhys"].getFloat
      let vec = codificarComVocab(readFile(gpuDir / slug / t["file"].getStr), vocab, false, true)
      var sp: Sparse
      for j, val in vec:
        if val != 0: sp.add (j, val)
      let pred = evalTrnSparse(m, sp)
      let dPred = exp(pred.meanD) - 1.0
      let ePred = exp(pred.meanE) - 1.0
      errD.add 100.0 * abs(dPred / max(1.0, dReal) - 1.0)
      errE.add 100.0 * abs(ePred / max(1.0, eReal) - 1.0)
      let yr = 2.0 * ln(max(1.0, dReal)) + ln(max(1.0, eReal)) + ln(max(1.0, hReal))
      let pr = 2.0 * pred.meanD + pred.meanE
      ys.add yr; ps.add pr
      let okAll = if t["score"].getFloat > 0: 1 else: 0
      let okDps = if "combinedDps" notin p["errors"].getElems.mapIt(it.getStr): 1 else: 0
      yAll.add okAll; yDps.add okDps
      pAll.add pred.pAll; pDps.add pred.pDps
      inc skAll; inc totAll
      if okAll == 1:
        inc skAprAll; inc aprAll
        if dReal > bestDps:
          bestDps = dReal; bestEhp = eReal
        if dReal > globalBestDps:
          globalBestDps = dReal; globalBestEhp = eReal
      if t["stage"].getStr == "top":
        inc skTop; inc totTop
        if okAll == 1: inc skAprTop; inc aprTop
      allErrD.add errD[^1]; allErrE.add errE[^1]; allY.add yr; allP.add pr
      allPassAll.add okAll; allPassDps.add okDps; allPAll.add pred.pAll; allPDps.add pred.pDps
    result.bySkill[slug] = EvalMetrics(
      n: skAll, aprov: skAprAll, topN: skTop, topAprov: skAprTop,
      dpsMed: medianVal(errD), dpsP90: p90Val(errD), dpsMax: maxVal(errD),
      ehpMed: medianVal(errE), ehpP90: p90Val(errE),
      sp: spearman(ys, ps),
      aucAll: aucScore(yAll, pAll), aucDps: aucScore(yDps, pDps),
      bestDps: bestDps, bestEhp: bestEhp,
      yAll: yAll, yDps: yDps
    )
  result.global = EvalMetrics(
    n: totAll, aprov: aprAll, topN: totTop, topAprov: aprTop,
    dpsMed: medianVal(allErrD), dpsP90: p90Val(allErrD), dpsMax: maxVal(allErrD),
    ehpMed: medianVal(allErrE), ehpP90: p90Val(allErrE),
    sp: spearman(allY, allP),
    aucAll: aucScore(allPassAll, allPAll), aucDps: aucScore(allPassDps, allPDps),
    bestDps: globalBestDps, bestEhp: globalBestEhp,
    yAll: allPassAll, yDps: allPassDps
  )

proc printEvalSummary(es: EvalSummary) =
  for slug in ["Arc", "IceShot", "Eviscerate"]:
    let s = es.bySkill[slug]
    echo slug, " | n=", s.n, " | aprov=", s.aprov, "/", s.n, " top=", s.topAprov, "/", s.topN,
      " | DPS med=", formatFloat(s.dpsMed, ffDecimal, 2), "% p90=", formatFloat(s.dpsP90, ffDecimal, 2), "% max=", formatFloat(s.dpsMax, ffDecimal, 2),
      "% | EHP med=", formatFloat(s.ehpMed, ffDecimal, 2), "% p90=", formatFloat(s.ehpP90, ffDecimal, 2),
      "% | Sp=", formatFloat(s.sp, ffDecimal, 4),
      " | aucAll=", fmtAuc(s.yAll, s.aucAll), " aucDps=", fmtAuc(s.yDps, s.aucDps)
  let g = es.global
  echo "GLOBAL | n=", g.n, " | aprov=", g.aprov, "/", g.n, " top=", g.topAprov, "/", g.topN,
    " | DPS med=", formatFloat(g.dpsMed, ffDecimal, 2), "% p90=", formatFloat(g.dpsP90, ffDecimal, 2), "% max=", formatFloat(g.dpsMax, ffDecimal, 2),
    "% | EHP med=", formatFloat(g.ehpMed, ffDecimal, 2), "% p90=", formatFloat(g.ehpP90, ffDecimal, 2),
    "% | Sp=", formatFloat(g.sp, ffDecimal, 4),
    " | aucAll=", fmtAuc(g.yAll, g.aucAll), " aucDps=", fmtAuc(g.yDps, g.aucDps)

proc cmdAvaliar(trnPath, vocabPath, gpuDir: string) =
  let m = loadTrn(trnPath)
  let vocab = parseFile(vocabPath)
  echo "AVALIAR trn=", trnPath, " gpuDir=", gpuDir
  printEvalSummary(evalDirMetrics(m, vocab, gpuDir))

# -------------------- Subcommand 5: ciclo --------------------
proc normDirKey(p: string): string =
  absolutePath(p).replace('\\', '/').strip(chars = {'/'}).toLowerAscii

proc loadSkillSp(summary: JsonNode): Table[string, float] =
  for sk in ["Arc", "IceShot", "Eviscerate"]:
    result[sk] = summary["skills"][sk]["spearman"].getFloat

proc cmdCiclo(baseDir, modelDir, initTrn: string, rodadas, epocas, quantidade: int, extraCsv, unseenDir: string) =
  ensure(rodadas > 0 and epocas > 0 and quantidade > 0, "Parametros de ciclo invalidos")
  ensure(fileExists(initTrn), "Modelo inicial ausente: " & initTrn)
  ensure(dirExists(unseenDir), "Diretorio reservado unseenDir ausente: " & unseenDir)
  let vocabPath = modelDir / "receitas.vocab.json"
  let splitPath = modelDir / "split.tsv"
  ensure(fileExists(vocabPath) and fileExists(splitPath), "modelDir invalido: " & modelDir)
  let initSummaryPath = initTrn.parentDir / "summary.json"
  ensure(fileExists(initSummaryPath), "summary.json ausente junto de initTrn: " & initSummaryPath)
  let pobExe = if fileExists("trabalho/validar_gpu.exe"): "trabalho/validar_gpu.exe" else: absolutePath("trabalho/validar_gpu.exe")
  ensure(fileExists(pobExe), "validar_gpu.exe ausente")

  createDir(baseDir)
  let unseenKey = normDirKey(unseenDir)
  let histPath = baseDir / "historico.tsv"
  if not fileExists(histPath):
    writeFile(histPath, "rodada\tstatus\tmodelo_ativo\thist_dps\thist_ehp\thold_dps\tmin_auc\tunseen_dps_med\tunseen_dps_p90\tfresco_aprov\tfresco_top\tfresco_dps_med\tmotivo\n")

  let vocab = parseFile(vocabPath)
  let estadoPath = baseDir / "estado.json"
  var activeTrn = initTrn
  var activeSummary = parseFile(initSummaryPath)
  if fileExists(estadoPath):
    let st = parseFile(estadoPath)
    if st.hasKey("activeTrn") and fileExists(st["activeTrn"].getStr):
      activeTrn = st["activeTrn"].getStr
      let stSum = activeTrn.parentDir / "summary.json"
      if fileExists(stSum): activeSummary = parseFile(stSum)

  var activeModel = loadTrn(activeTrn)
  var activeHistDps = activeSummary["histDps"].getFloat
  var activeSp = loadSkillSp(activeSummary)
  var activeUnseen = evalDirMetrics(activeModel, vocab, unseenDir)
  var activeUnseenDps = activeUnseen.global.dpsMed

  var baseExtras: seq[string]
  for raw in extraCsv.split(','):
    let s = raw.strip
    if s.len == 0: continue
    ensure(normDirKey(s) != unseenKey, "unseenDir proibido em extraCsv: " & s)
    if dirExists(s): baseExtras.add s

  echo "CICLO_INICIO active=", activeTrn, " histDPS=", formatFloat(activeHistDps, ffDecimal, 2),
    "% unseenDPS=", formatFloat(activeUnseenDps, ffDecimal, 2), "% unseenP90=", formatFloat(activeUnseen.global.dpsP90, ffDecimal, 2), "%"
  printEvalSummary(activeUnseen)

  for r in 1..rodadas:
    let rName = "r" & align($r, 2, '0')
    let rDir = baseDir / rName
    let gDir = rDir / "gpu"
    let mDir = rDir / "modelo"
    if dirExists(rDir):
      echo "Rodada ", rName, " ja existe; pulando."
      continue
    createDir(rDir)

    var pastGpuDirs: seq[string]
    for kind, path in walkDir(baseDir):
      if kind != pcDir: continue
      let dn = lastPathPart(path)
      if dn.len >= 2 and dn[0] == 'r' and dn[1..^1].allCharsInSet(Digits):
        let gp = path / "gpu"
        if fileExists(gp / "Arc" / "memoria.json") and fileExists(gp / "IceShot" / "memoria.json") and fileExists(gp / "Eviscerate" / "memoria.json"):
          ensure(normDirKey(gp) != unseenKey, "unseenDir vazou em pastGpuDirs")
          pastGpuDirs.add gp
    pastGpuDirs.sort()

    let knownDirs = baseExtras & pastGpuDirs & @[unseenDir]
    echo "=== RODADA ", rName, " | BUSCA (active=", activeTrn, ", extraKnown=", knownDirs.len, ") ==="
    cmdBuscar(activeTrn, vocabPath, splitPath, gDir, quantidade, seed = 9100 + r * 37, extraKnownDirs = knownDirs)

    echo "=== RODADA ", rName, " | VALIDACAO POB2 ==="
    for slug in ["Arc", "IceShot", "Eviscerate"]:
      let (output, exitCode) = execCmdEx(quoteShell(pobExe) & " " & quoteShell(gDir) & " " & quoteShell(slug))
      let memPath = gDir / slug / "memoria.json"
      if exitCode != 0 or not fileExists(memPath):
        echo output
        raise newException(IOError, "validar_gpu falhou para " & slug & " (exit=" & $exitCode & ")")
      let linesOut = output.strip.splitLines
      if linesOut.len > 0: echo "POB2 ", slug, ": ", linesOut[^1]

    echo "=== RODADA ", rName, " | AVALIACAO LOTE FRESCO (", gDir, ") ==="
    let freshEval = evalDirMetrics(activeModel, vocab, gDir)
    printEvalSummary(freshEval)

    var trainExtras = baseExtras & pastGpuDirs & @[gDir]
    for d in trainExtras:
      ensure(normDirKey(d) != unseenKey, "BLOQUEIO: unseenDir entrou no treino!")
    let curExtra = trainExtras.join(",")
    echo "=== RODADA ", rName, " | TREINO TERNARIO (epocas=", epocas, ", fontes=", trainExtras.len, ") ==="
    cmdTreinar(modelDir, mDir, epocas, 256, 128, curExtra, 0.7)

    let candTrn = mDir / "modelo.trn"
    let candSummary = parseFile(mDir / "summary.json")
    let candModel = loadTrn(candTrn)
    let candHistDps = candSummary["histDps"].getFloat
    let candHistEhp = candSummary["histEhp"].getFloat
    let candHoldDps = candSummary["holdDps"].getFloat
    let candMinAucNode = candSummary{"minAuc"}
    let candMinAuc = if candMinAucNode != nil and candMinAucNode.kind in {JFloat, JInt}: candMinAucNode.getFloat else: NaN
    let candSp = loadSkillSp(candSummary)

    echo "=== RODADA ", rName, " | AVALIACAO RESERVADA UNSEEN (", unseenDir, ") ==="
    let candUnseen = evalDirMetrics(candModel, vocab, unseenDir)
    printEvalSummary(candUnseen)
    let candUnseenDps = candUnseen.global.dpsMed

    var reasons: seq[string]
    if candHistDps > 15.0:
      reasons.add "histDps=" & formatFloat(candHistDps, ffDecimal, 2) & "%>15.0%"
    if candHistDps > activeHistDps + 0.5:
      reasons.add "histDps_piorou=" & formatFloat(candHistDps, ffDecimal, 2) & "%>" & formatFloat(activeHistDps + 0.5, ffDecimal, 2) & "%"
    if not candMinAuc.isNaN and candMinAuc < 0.70:
      reasons.add "minAuc=" & formatFloat(candMinAuc, ffDecimal, 4) & "<0.70"
    for sk in ["Arc", "IceShot", "Eviscerate"]:
      if candSp[sk] < activeSp[sk] - 0.02:
        reasons.add "sp_" & sk & "=" & formatFloat(candSp[sk], ffDecimal, 4) & "<" & formatFloat(activeSp[sk] - 0.02, ffDecimal, 4)
    if not (candHistDps < activeHistDps or candUnseenDps < activeUnseenDps):
      reasons.add "sem_ganho(hist=" & formatFloat(candHistDps, ffDecimal, 2) & "%vs" & formatFloat(activeHistDps, ffDecimal, 2) & "%,unseen=" & formatFloat(candUnseenDps, ffDecimal, 2) & "%vs" & formatFloat(activeUnseenDps, ffDecimal, 2) & "%)"

    var status = "REJEITADO"
    var motivo = ""
    if reasons.len == 0:
      status = "PROMOVIDO"
      motivo = "ok(hist=" & formatFloat(activeHistDps, ffDecimal, 2) & "->" & formatFloat(candHistDps, ffDecimal, 2) & "%,unseen=" & formatFloat(activeUnseenDps, ffDecimal, 2) & "->" & formatFloat(candUnseenDps, ffDecimal, 2) & "%)"
      activeTrn = candTrn
      activeModel = candModel
      activeSummary = candSummary
      activeHistDps = candHistDps
      activeSp = candSp
      activeUnseen = candUnseen
      activeUnseenDps = candUnseenDps
    else:
      motivo = reasons.join(";")

    let minAucStr = if candMinAuc.isNaN: "indisponivel" else: formatFloat(candMinAuc, ffDecimal, 4)
    let row = [
      rName, status, activeTrn.replace('\\', '/'),
      formatFloat(candHistDps, ffDecimal, 2),
      formatFloat(candHistEhp, ffDecimal, 2),
      formatFloat(candHoldDps, ffDecimal, 2),
      minAucStr,
      formatFloat(candUnseenDps, ffDecimal, 2),
      formatFloat(candUnseen.global.dpsP90, ffDecimal, 2),
      $freshEval.global.aprov & "/" & $freshEval.global.n,
      $freshEval.global.topAprov & "/" & $freshEval.global.topN,
      formatFloat(freshEval.global.dpsMed, ffDecimal, 2),
      motivo
    ].join("\t") & "\n"
    let f = open(histPath, fmAppend)
    f.write(row)
    f.close()

    var skillsState = newJObject()
    for sk in ["Arc", "IceShot", "Eviscerate"]:
      let fm = freshEval.bySkill[sk]
      let um = candUnseen.bySkill[sk]
      skillsState[sk] = %*{
        "activeHoldSpearman": activeSp[sk],
        "freshAprov": $fm.aprov & "/" & $fm.n,
        "freshTop": $fm.topAprov & "/" & $fm.topN,
        "freshDpsMed": fm.dpsMed,
        "freshBestDps": fm.bestDps,
        "freshBestEhp": fm.bestEhp,
        "candUnseenDpsMed": um.dpsMed,
        "candUnseenDpsP90": um.dpsP90,
        "candUnseenAucAll": (if um.aucAll.isNaN: newJNull() else: %um.aucAll),
        "candUnseenAucDps": (if um.aucDps.isNaN: newJNull() else: %um.aucDps)
      }
    writeFile(estadoPath, pretty(%*{
      "ultimaRodada": rName,
      "ultimoStatus": status,
      "ultimoMotivo": motivo,
      "activeTrn": activeTrn.replace('\\', '/'),
      "activeHistDps": activeHistDps,
      "activeUnseenDpsMed": activeUnseenDps,
      "activeUnseenDpsP90": activeUnseen.global.dpsP90,
      "unseenDir": unseenDir.replace('\\', '/'),
      "extraBase": baseExtras,
      "skills": skillsState
    }))
    echo "RODADA ", rName, " ", status, " | ", motivo

# -------------------- Subcommand 6: unicos --------------------
type UniqueEntry = object
  cat, name, baseType, rawBody: string

proc escapeXmlText(s: string): string =
  s.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;").replace("'", "&apos;")

proc loadUniquesCatalog(cats: seq[string], limitPerCat: int): seq[UniqueEntry] =
  let uDir = getEnv("APPDATA") / "Path of Building Community (PoE2)" / "Data" / "Uniques"
  for cat in cats:
    let fp = uDir / (cat & ".lua")
    if not fileExists(fp): continue
    let raw = readFile(fp)
    var pos = 0
    var added = 0
    while added < limitPerCat:
      let a = raw.find("[[", pos)
      if a < 0: break
      let b = raw.find("]]", a + 2)
      if b < 0: break
      let body = raw[a + 2 ..< b].strip
      pos = b + 2
      let lines = body.splitLines.mapIt(it.strip).filterIt(it.len > 0)
      if lines.len < 2: continue
      result.add UniqueEntry(cat: cat, name: lines[0], baseType: lines[1], rawBody: lines.join("\n"))
      inc added

proc parseSlotMap(xmlText: string): Table[string, string] =
  var pos = 0
  while true:
    let a = xmlText.find("<Slot name=\"", pos)
    if a < 0: break
    let nEnd = xmlText.find('"', a + 12)
    if nEnd < 0: break
    let name = xmlText[a + 12 ..< nEnd]
    let idKey = "itemId=\""
    let ia = xmlText.find(idKey, nEnd)
    let tagEnd = xmlText.find("/>", nEnd)
    if ia > 0 and (tagEnd < 0 or ia < tagEnd):
      let ib = xmlText.find('"', ia + idKey.len)
      if ib > 0:
        result[name] = xmlText[ia + idKey.len ..< ib]
    pos = if tagEnd > 0: tagEnd + 2 else: nEnd + 1

proc slotForCat(cat, slug: string): string =
  case cat
  of "amulet": "Amulet"
  of "belt": "Belt"
  of "ring": "Ring 1"
  of "helmet": "Helmet"
  of "body": "Body Armour"
  of "gloves": "Gloves"
  of "boots": "Boots"
  of "quiver": (if slug == "IceShot": "Weapon 2" else: "")
  of "staff": (if slug == "Arc": "Weapon 1" else: "")
  of "bow": (if slug == "IceShot": "Weapon 1" else: "")
  of "mace": (if slug == "Eviscerate": "Weapon 1" else: "")
  else: ""

proc cmdUnicos(baseDir, outDir: string, limitPerCat: int, catsCsv: string) =
  ensure(not dirExists(outDir), "Escolha pasta nova: " & outDir)
  ensure(limitPerCat > 0, "limitePorCat invalido")
  let valExe = if fileExists("trabalho/validar_sinergias.exe"): "trabalho/validar_sinergias.exe" else: absolutePath("trabalho/validar_sinergias.exe")
  ensure(fileExists(valExe), "validar_sinergias.exe ausente")
  let cats = catsCsv.split(',').mapIt(it.strip.toLowerAscii).filterIt(it.len > 0)
  let catalog = loadUniquesCatalog(cats, limitPerCat)
  ensure(catalog.len > 0, "Nenhum unico encontrado no catalogo local do PoB2")
  echo "UNICOS_CAT categorias=", cats.len, " limitePorCat=", limitPerCat, " carregados=", catalog.len
  createDir(outDir)
  var tsv = "categoria\tunico\tbase_type\tslot\tskill\tvalid\tdps_base\tdps_unico\tdelta_dps_pct\tehp_base\tehp_unico\tdelta_ehp_pct\thit_unico\terros\tveredito\n"
  for slug in ["Arc", "IceShot", "Eviscerate"]:
    let dest = outDir / slug
    createDir(dest)
    let baseXmlPath = baseDir / slug / "campea.xml"
    let baseMem = parseFile(baseDir / slug / "memoria.json")["campea"]
    let baseXml = readFile(baseXmlPath)
    let slotMap = parseSlotMap(baseXml)
    let itemBlocks = collectItemBlocks(baseXml)
    let baseUnique = if baseMem.hasKey("unique"): baseMem["unique"] else: newJObject()
    let baseAux = if baseMem.hasKey("aux"): baseMem["aux"] else: newJArray()
    let baseAlloc = if baseMem.hasKey("alloc"): baseMem["alloc"] else: newJArray()
    var manifest = newJArray()

    # Trial 0 = controle / substituto base
    let ctrlFile = slug & "-0.xml"
    writeFile(dest / ctrlFile, baseXml)
    manifest.add(%*{
      "file": ctrlFile, "stage": "controle", "cat": "base", "unico": "base",
      "baseType": "base", "slot": "base",
      "unique": baseUnique, "aux": baseAux, "alloc": baseAlloc,
      "hash": $secureHash(baseXml)
    })

    for u in catalog:
      let slotName = slotForCat(u.cat, slug)
      if slotName.len == 0 or slotName notin slotMap: continue
      let itemId = slotMap[slotName]
      if itemId notin itemBlocks: continue
      let oldBlock = itemBlocks[itemId]
      let newBlock = "<Item id=\"" & itemId & "\">\nRarity: UNIQUE\n" & escapeXmlText(u.rawBody) & "\n\t\t</Item>"
      let newXml = baseXml.replace(oldBlock, newBlock)
      if newXml == baseXml: continue
      var uMap = copy(baseUnique)
      uMap[slotName] = %(u.name & ", " & u.baseType)
      let fname = slug & "-" & $manifest.len & ".xml"
      writeFile(dest / fname, newXml)
      manifest.add(%*{
        "file": fname, "stage": "unico", "cat": u.cat, "unico": u.name,
        "baseType": u.baseType, "slot": slotName,
        "unique": uMap, "aux": baseAux, "alloc": baseAlloc,
        "hash": $secureHash(newXml)
      })

    writeFile(outDir / (slug & ".json"), pretty(%*{
      "baseXml": baseXmlPath.replace('\\', '/'), "trials": manifest
    }))
    echo "UNICOS ", slug, " gerados=", manifest.len - 1, " | validando no PoB2..."
    let (output, exitCode) = execCmdEx(quoteShell(valExe) & " " & quoteShell(outDir) & " " & quoteShell(slug))
    let memPath = dest / "memoria.json"
    if exitCode != 0 or not fileExists(memPath):
      echo output
      raise newException(IOError, "validar_sinergias falhou para " & slug & " (exit=" & $exitCode & ")")
    let mem = parseFile(memPath)
    let ctrlP = mem["trials"][0]["pob"]
    let dBase = ctrlP["combinedDps"].getFloat
    let eBase = ctrlP["totalEhp"].getFloat
    var gBoth, gDps, gEhp, nLoss, nErr = 0
    for t in mem["trials"]:
      if t["stage"].getStr == "controle": continue
      let p = t["pob"]
      let dU = p["combinedDps"].getFloat
      let eU = p["totalEhp"].getFloat
      let hU = p["maxHitPhys"].getFloat
      let dd = if dBase > 0: 100.0 * (dU / dBase - 1.0) else: 0.0
      let de = if eBase > 0: 100.0 * (eU / eBase - 1.0) else: 0.0
      let isValid = t["valid"].getBool
      let errs = p["errors"].getElems.mapIt(it.getStr).join(",")
      let veredito =
        if not isValid: (inc nErr; "ERRO_REQ")
        elif dU > dBase and eU >= eBase: (inc gBoth; "GANHO_DPS_EHP")
        elif dU > dBase: (inc gDps; "GANHO_DPS")
        elif eU > eBase: (inc gEhp; "GANHO_EHP")
        else: (inc nLoss; "PERDA")
      tsv.add [
        t["cat"].getStr, t["unico"].getStr, t["baseType"].getStr, t["slot"].getStr, slug,
        $isValid,
        formatFloat(dBase, ffDecimal, 1), formatFloat(dU, ffDecimal, 1), formatFloat(dd, ffDecimal, 2),
        formatFloat(eBase, ffDecimal, 1), formatFloat(eU, ffDecimal, 1), formatFloat(de, ffDecimal, 2),
        formatFloat(hU, ffDecimal, 1), errs, veredito
      ].join("\t") & "\n"
    echo "UNICOS ", slug, " RESULT | ganho_dps_ehp=", gBoth, " ganho_dps=", gDps, " ganho_ehp=", gEhp, " perda=", nLoss, " erro_req=", nErr
  writeFile(outDir / "cobertura_unicos.tsv", tsv)
  echo "UNICOS_DONE ", outDir / "cobertura_unicos.tsv"

when isMainModule:
  ensure(paramCount() >= 1, "Uso: julgadora_ternaria <treinar|bench|buscar|buscar-sinergias|sintetizar|avaliar|ciclo|unicos> ...")
  case paramStr(1)
  of "treinar":
    ensure(paramCount() in 6..8, "Uso: treinar modelDir outDir epochs h1 h2 [extraSourcesCsv] [thresh]")
    cmdTreinar(paramStr(2), paramStr(3), parseInt(paramStr(4)), parseInt(paramStr(5)), parseInt(paramStr(6)),
      if paramCount() >= 7: paramStr(7) else: "",
      if paramCount() == 8: parseFloat(paramStr(8)) else: 0.7)
  of "bench":
    ensure(paramCount() == 5, "Uso: bench trnPath vocabPath modelDir lote")
    cmdBench(paramStr(2), paramStr(3), paramStr(4), parseInt(paramStr(5)))
  of "buscar":
    ensure(paramCount() in 6..8, "Uso: buscar trnPath vocabPath splitPath outDir quantidade [seed] [extraKnownCsv]")
    var extraKnown: seq[string]
    if paramCount() == 8:
      for s in paramStr(8).split(','):
        let trimmed = s.strip
        if trimmed.len > 0: extraKnown.add trimmed
    cmdBuscar(paramStr(2), paramStr(3), paramStr(4), paramStr(5), parseInt(paramStr(6)),
      if paramCount() >= 7: parseInt(paramStr(7)) else: 8801,
      extraKnown)
  of "buscar-sinergias":
    ensure(paramCount() in 7..9, "Uso: buscar-sinergias trnPath vocabPath splitPath baseDir outDir quantidade [seed] [extraKnownCsv]")
    var extraKnown: seq[string]
    if paramCount() == 9:
      for s in paramStr(9).split(','):
        let trimmed = s.strip
        if trimmed.len > 0: extraKnown.add trimmed
    cmdBuscarImpl(paramStr(2), paramStr(3), paramStr(4), paramStr(6), parseInt(paramStr(7)),
      if paramCount() >= 8: parseInt(paramStr(8)) else: 9888,
      extraKnown, paramStr(5))
  of "sintetizar":
    ensure(paramCount() in 7..9, "Uso: sintetizar trnPath vocabPath splitPath baseDir outDir quantidade [seed] [extraKnownCsv]")
    var extraKnown: seq[string]
    if paramCount() == 9:
      for s in paramStr(9).split(','):
        let trimmed = s.strip
        if trimmed.len > 0: extraKnown.add trimmed
    cmdBuscarImpl(paramStr(2), paramStr(3), paramStr(4), paramStr(6), parseInt(paramStr(7)),
      if paramCount() >= 8: parseInt(paramStr(8)) else: 9922,
      extraKnown, paramStr(5), true)
  of "avaliar":
    ensure(paramCount() == 4, "Uso: avaliar trnPath vocabPath gpuDir")
    cmdAvaliar(paramStr(2), paramStr(3), paramStr(4))
  of "unicos":
    ensure(paramCount() in 4..5, "Uso: unicos baseDir outDir limitePorCat [categoriasCsv]")
    cmdUnicos(paramStr(2), paramStr(3), parseInt(paramStr(4)),
      if paramCount() == 5: paramStr(5) else: "amulet,belt,ring,helmet,body,gloves,boots,quiver,staff,bow,mace")
  of "ciclo":
    ensure(paramCount() == 9, "Uso: ciclo baseDir modelDir initTrn rodadas epocas quantidade extraCsv unseenDir")
    cmdCiclo(paramStr(2), paramStr(3), paramStr(4), parseInt(paramStr(5)), parseInt(paramStr(6)), parseInt(paramStr(7)), paramStr(8), paramStr(9))
  else:
    raise newException(ValueError, "Subcomando desconhecido: " & paramStr(1))
