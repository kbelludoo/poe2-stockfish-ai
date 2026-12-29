## Etapa 16: message passing leve na fatia de nos da receita.
## x' = x + 0,5 * A_norm x + 0,25 * A_norm^2 x, onde A_norm e a
## adjacencia da arvore 1_0 restrita aos nos do vocabulario,
## normalizada por linha (media dos vizinhos). Mesma dim/formato
## RECIPE1: a julgadora e a mesma MLP, so a entrada de nos muda.
## Uso: difundir_grafo <in.bin> <vocab.json> <adjacencia.txt> <out.bin>
## adjacencia.txt: pares "i j" de indices no vocabulario de nos.
import std/[os, json, strutils]

let binIn = paramStr(1); let vocabPath = paramStr(2)
let adjPath = paramStr(3); let binOut = paramStr(4)

let vocab = parseJson(readFile(vocabPath))
let offNos = vocab["layout"]["nos"].getInt()
let nNos = vocab["nos"].len

var viz = newSeq[seq[int]](nNos)
for ln in readFile(adjPath).splitLines():
  if ln.len == 0: continue
  let f = ln.split(' ')
  let i = parseInt(f[0]); let j = parseInt(f[1])
  if j notin viz[i]: viz[i].add j
  if i notin viz[j]: viz[j].add i
var arestas = 0
for v in viz: arestas += v.len
echo "grafo: nos=", nNos, " arestas_dir=", arestas,
     " grau_medio=", arestas.float / nNos.float

var data = readFile(binIn)
doAssert data[0 ..< 7] == "RECIPE1"
proc getI32(off: int): int =
  var v: int32; copyMem(addr v, unsafeAddr data[off], 4); int(v)
let n = getI32(11); let dim = getI32(15)
doAssert dim == vocab["dim"].getInt(), "dim diverge do vocab"

var x = newSeq[float32](nNos)
var h1 = newSeq[float32](nNos)
var h2 = newSeq[float32](nNos)
for r in 0 ..< n:
  let base = 23 + (r * dim + offNos) * 4
  copyMem(addr x[0], addr data[base], nNos * 4)
  for i in 0 ..< nNos:
    if viz[i].len == 0: h1[i] = 0
    else:
      var s = 0.0'f32
      for j in viz[i]: s += x[j]
      h1[i] = s / viz[i].len.float32
  for i in 0 ..< nNos:
    if viz[i].len == 0: h2[i] = 0
    else:
      var s = 0.0'f32
      for j in viz[i]: s += h1[j]
      h2[i] = s / viz[i].len.float32
  for i in 0 ..< nNos:
    x[i] = x[i] + 0.5'f32 * h1[i] + 0.25'f32 * h2[i]
  copyMem(addr data[base], addr x[0], nNos * 4)
writeFile(binOut, data)
echo "difundido: n=", n, " dim=", dim, " -> ", binOut
