## Exporta dataset REAL de preço de únicos (poe.ninja snapshot) no
## mesmo binário P2NN1 do dataset sintético, para treino misto.
##
## Cruzamento: precos-reais.csv (nome curto) x uniques do
## poe2_full_game_db.json (nome "Curto, Base"). Variantes de preço do
## mesmo único (linhas repetidas) viram MEDIANA. Jewel/Flask/Charm
## fora: feat32 só tem 9 slots de equipamento.
##
## feat32 — semântica idêntica a build_study.parseAndPriceItem /
## train_poe2_nnue.generateItemDataset:
##   0 ilvl/100 (=0,82 fixo, como build_study)  1 life/150
##   2 es/400  3 armour/1000  4 evasion/1000  5..7 res ele/50
##   8 chaosRes/40  9 allRes/25  10 totEle/150  11 spirit/100
##   12 moveSpeed/35  13 minionLvl/5  14 spellLvl/5  15 dps/500
##   16 minionDmg/100  17 charms/3  18 attrs/100  19 sockets/3
##   20 raridade (1=único)  21..29 slot one-hot
##   [boots,gloves,helmet,body,belt,ring,amulet,weapon,offhand]
##   30 isMinion  31 charLvl/100 (=0,82)
## LIMITAÇÃO DECLARADA: o catálogo local NÃO tem explicits dos
## únicos (só nome/base/slot/reqLevel; raw vem do PoB em runtime).
## Features vêm da BASE (armour/evasion/es/spirit/physDps) + slot;
## life/res/ms/níveis ficam 0, exceto nos únicos com mods reais no
## corpus (build_study.json parsedItems), parseados como build_study.
## Ou seja: a rede aprende preço por base/slot/reqLevel, não pelo
## mod único — teto de qualidade declarado.
##
## Rótulo igual ao treinador: yLogEx = ln(1+preçoEx)/6 (sem clamp;
## preço real passa de 400 ex, y pode passar de 1,0), tier pelos
## limiares do priceItemOracle: <1, <5, <25, <100, resto.
## Split holdout real 85/15, perm com seed fixa nos dois campos.
##
## Uso:
##   nim c -d:release --mm:orc -o:/tmp/export_preco_real \
##     colab/export_preco_real.nim
##   /tmp/export_preco_real [--precos CSV] [--db JSON]
##     [--study JSON] [--out BIN] [--seed 20261227]
import std/[algorithm, json, math, os, parseopt, random, streams,
            strformat, strutils, tables]

var precosPath = "colab/dados-poe2/2026-12-27/precos-reais.csv"
var dbPath = "../poe2-stockfish-ai/data/poe2_full_game_db.json"
var studyPath = "../poe2-stockfish-ai/data/build_study.json"
var outPath = "colab/dados-poe2/2026-12-27/preco-real.bin"
var seed = 20261227'i64
var pending = ""
var p = initOptParser(commandLineParams())
while true:
  p.next()
  case p.kind
  of cmdEnd: break
  of cmdLongOption, cmdShortOption:
    if p.val.len > 0:
      case p.key
      of "precos": precosPath = p.val
      of "db": dbPath = p.val
      of "study": studyPath = p.val
      of "out": outPath = p.val
      of "seed": seed = parseBiggestInt(p.val)
      else: discard
    else: pending = p.key
  of cmdArgument:
    case pending
    of "precos": precosPath = p.key
    of "db": dbPath = p.key
    of "study": studyPath = p.key
    of "out": outPath = p.key
    of "seed": seed = parseBiggestInt(p.key)
    else: discard
    pending = ""

proc shortName(name: string): string =
  name.split(',')[0].strip().toLowerAscii()

proc median(v: seq[float]): float =
  var s = v
  s.sort()
  if s.len mod 2 == 1: s[s.len div 2]
  else: (s[s.len div 2 - 1] + s[s.len div 2]) * 0.5

proc firstNum(s: string): float =
  ## Igual build_study.firstNum, mas média de faixa "a to b" /
  ## "(a-b)" quando presente (mods do corpus vêm rolados, sem faixa).
  var nums: seq[float]
  var i = 0
  while i < s.len:
    if s[i] in {'0'..'9'}:
      let st = i
      while i < s.len and s[i] in {'0'..'9', '.'}: inc i
      try: nums.add(parseFloat(s[st ..< i]))
      except ValueError: discard
    else: inc i
  if nums.len == 0: 0.0
  elif (" to " in s or "-" in s) and nums.len >= 2:
    (nums[0] + nums[1]) * 0.5
  else: nums[0]

# --- catálogo ---
let db = parseJson(readFile(dbPath))
var bases = initTable[string, JsonNode]()
for b in db["bases"]:
  bases[b["name"].getStr()] = b
type Unique = object
  name, base, slot: string
  reqLevel: int
var uniques = initTable[string, Unique]()
for u in db["uniques"]:
  let un = Unique(name: u["name"].getStr(), base: u["base"].getStr(),
                  slot: u["slot"].getStr(),
                  reqLevel: u["reqLevel"].getInt())
  uniques[shortName(un.name)] = un

# mods reais do corpus (poucos únicos)
var corpusMods = initTable[string, seq[string]]()
if fileExists(studyPath):
  let study = parseJson(readFile(studyPath))
  for bd in study["studiedBuilds"]:
    for it in bd["parsedItems"]:
      if it["isUnique"].getBool():
        var mods: seq[string]
        for m in it["mods"]: mods.add(m.getStr())
        corpusMods[shortName(it["name"].getStr())] = mods

# --- preços: mediana por único ---
var precos = initTable[string, seq[float]]()
var linhasPreco = 0
for line in lines(precosPath):
  if line.startsWith("nome,") or line.strip().len == 0: continue
  # CSV simples: nome pode vir entre aspas com vírgula dentro
  var nome, resto: string
  if line[0] == '"':
    let fim = line.find('"', 1)
    nome = line[1 ..< fim]
    resto = line[fim + 2 .. ^1]
  else:
    let fim = line.find(',')
    nome = line[0 ..< fim]
    resto = line[fim + 1 .. ^1]
  let campos = resto.split(',')
  if campos.len < 3: continue
  if not campos[0].startsWith("Unique"): continue
  inc linhasPreco
  precos.mgetOrPut(nome.toLowerAscii(), @[]).add(parseFloat(campos[2]))

const SlotIdx = {"Boots": 0, "Gloves": 1, "Helmet": 2,
                 "Body Armour": 3, "Belt": 4, "Ring 1": 5,
                 "Ring 2": 5, "Amulet": 6, "Weapon 1": 7,
                 "Weapon 2": 8}.toTable

type Amostra = object
  nome: string
  precoEx: float
  x: array[32, float32]
var amostras: seq[Amostra]
var semMatch, foraSlot, semBase, comMods = 0
for nome, vals in precos:
  if nome notin uniques:
    inc semMatch
    continue
  let un = uniques[nome]
  if un.slot notin SlotIdx:
    inc foraSlot
    continue
  var a = Amostra(nome: un.name, precoEx: median(vals))
  var life, es, armour, evasion, spirit, dps = 0.0
  var fireR, coldR, lightR, chaosR, allR = 0.0
  var ms, minionLvl, spellLvl, attrs = 0.0
  if un.base in bases:
    let b = bases[un.base]
    armour = b["armour"].getFloat()
    evasion = b["evasion"].getFloat()
    es = b["es"].getFloat()
    spirit = b["spirit"].getFloat()
    dps = b["physDps"].getFloat()
  else:
    inc semBase
  if nome in corpusMods:
    inc comMods
    for raw in corpusMods[nome]:
      let s = raw.toLowerAscii()
      let v = firstNum(s)
      if "to maximum life" in s: life += v
      elif "to maximum energy shield" in s: es += v
      elif "increased armour" in s: armour += v * 6.0
      elif "to armour" in s: armour += v
      elif "increased evasion" in s: evasion += v * 6.0
      elif "to evasion" in s: evasion += v
      elif "to all elemental resistances" in s:
        allR += v; fireR += v; coldR += v; lightR += v
      elif "to fire resistance" in s: fireR += v
      elif "to cold resistance" in s: coldR += v
      elif "to lightning resistance" in s: lightR += v
      elif "to chaos resistance" in s: chaosR += v
      elif "to spirit" in s: spirit += v
      elif "movement speed" in s: ms += v
      elif "level of all minion skills" in s: minionLvl += v
      elif "level of all spell skills" in s: spellLvl += v
      elif "to all attributes" in s: attrs += v * 3.0
      elif "to strength" in s or "to dexterity" in s or
           "to intelligence" in s: attrs += v
  let totEle = fireR + coldR + lightR
  proc cl(v, d: float): float32 = float32(clamp(v / d, 0.0, 1.0))
  a.x[0] = 0.82'f32
  a.x[1] = cl(life, 150); a.x[2] = cl(es, 400)
  a.x[3] = cl(armour, 1000); a.x[4] = cl(evasion, 1000)
  a.x[5] = cl(fireR, 50); a.x[6] = cl(coldR, 50)
  a.x[7] = cl(lightR, 50); a.x[8] = cl(chaosR, 40)
  a.x[9] = cl(allR, 25); a.x[10] = cl(totEle, 150)
  a.x[11] = cl(spirit, 100); a.x[12] = cl(ms, 35)
  a.x[13] = cl(minionLvl, 5); a.x[14] = cl(spellLvl, 5)
  a.x[15] = cl(dps, 500); a.x[18] = cl(attrs, 100)
  a.x[20] = 1.0'f32
  a.x[21 + SlotIdx[un.slot]] = 1.0'f32
  a.x[30] = if minionLvl > 0: 1.0'f32 else: 0.0'f32
  a.x[31] = 0.82'f32
  amostras.add(a)

amostras.sort(proc(a, b: Amostra): int = cmp(a.nome, b.nome))
let n = amostras.len
let split = int(float(n) * 0.85)
var rng = initRand(seed)
var perm = newSeq[int](n)
for i in 0 ..< n: perm[i] = i
for i in countdown(n - 1, 1):
  swap(perm[i], perm[rng.rand(i)])

proc tierOf(ex: float): int32 =
  if ex < 1: 0 elif ex < 5: 1 elif ex < 25: 2 elif ex < 100: 3 else: 4

createDir(outPath.parentDir)
var s = openFileStream(outPath, fmWrite)
doAssert s != nil, "não foi possível criar " & outPath
s.write("P2NN1")
s.write(1'u32)
s.write(int32(n)); s.write(32'i32); s.write(seed); s.write(int32(split))
for a in amostras:
  for v in a.x: s.write(v)
for a in amostras: s.write(0.0'f32)              # yScore (sem uso)
for a in amostras: s.write(0'i32)                # yCls (sem uso)
for a in amostras:
  s.write(float32(ln(1.0 + a.precoEx) / 6.0))    # yLogEx /6
for a in amostras: s.write(tierOf(a.precoEx))    # yTier
for i in perm: s.write(int32(i))                  # permItem
for i in perm: s.write(int32(i))                  # permPrice
s.close()

var tiers: array[5, int]
var precosOrd: seq[float]
for a in amostras:
  inc tiers[tierOf(a.precoEx)]
  precosOrd.add(a.precoEx)
echo &"preços únicos (linhas): {linhasPreco}  sem match catálogo: " &
     &"{semMatch}  fora de slot feat32: {foraSlot}  sem base: {semBase}"
echo &"amostras reais: {n} (treino {split}, holdout {n - split}) " &
     &"com mods do corpus: {comMods}"
echo &"preço ex: min {precosOrd.min:.2f} mediana {median(precosOrd):.2f} " &
     &"max {precosOrd.max:.1f}  tiers {tiers}"
for i in [0, n div 2, n - 1]:
  let a = amostras[i]
  echo &"  amostra: {a.nome} precoEx={a.precoEx:.2f} " &
       &"yLogEx={ln(1.0 + a.precoEx) / 6.0:.3f} tier={tierOf(a.precoEx)}"
echo &"escrito: {outPath} ({getFileSize(outPath)} bytes)"
