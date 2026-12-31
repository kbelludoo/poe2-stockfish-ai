## Retreino da julgadora com linhas rotuladas novas (rodadas de
## distancia, evolucao das sementes, re-evolucao e mapa por
## ascendencia) e comparacao de erro antigo x novo.
##
## Desenho declarado antes de treinar:
## - Mesma codificacao de receita da evolucao (vocab v24, dim
##   8994) e mesma arquitetura float dim->256->128->2 do
##   treinador existente (examples/receita_eval_cpu_esparso).
##   A julgadora nao e ternaria; a regra "ternario nasce
##   ternario" nao se aplica a ela.
## - Linhas novas deduplicadas por hash SHA-1 do XML; teste
##   separado ANTES do treino, estratificado por origem
##   (ordem por hash, posicoes 4,9,14,... = 20%), nunca
##   treinado nesta rodada.
## - Dataset novo = dataset etapa22 (tudo-treino, o mesmo que
##   treinou os pesos-tudo antigos) + linhas novas de treino;
##   linhas de teste entram com holdout=1 so para o treinador
##   reportar, sem treinar nelas.
## - Criterio de promocao declarado antes: a julgadora nova so
##   substitui a antiga na busca se o erro mediano de DPS dela
##   no teste for menor que o da antiga no mesmo teste.
##
## Uso:
##   retreinar_julgadora teste
##   retreinar_julgadora montar --linhas=<linhas-com-xml.tsv> \
##     --vocab=<receitas-v24.vocab.json> \
##     --dataset-antigo=<receitas-pad-direto-tudo.bin> \
##     --out-bin=<dataset-novo.bin> --out-linhas=<linhas.tsv>
##   retreinar_julgadora avaliar --linhas=<linhas-com-xml.tsv> \
##     --vocab=<receitas-v24.vocab.json> \
##     --pesos-antigo=<pesos-tudo.bin> \
##     [--pesos-novo=<pesos-novos.bin>] --out-erro=<erro.tsv>
import std/[os, strutils, tables, algorithm, math, json, sets,
            sequtils, sha1]

proc attr(s, nome: string): string =
  let chave = nome & "=\""
  let i = s.find(chave)
  if i < 0: return ""
  let j = s.find('"', i + chave.len)
  if j < 0: return ""
  s[i + chave.len ..< j]

proc normalizarMod(linha: string): string =
  result = ""
  var i = 0
  while i < linha.len:
    if linha[i] in Digits or
       (linha[i] in "+-" and i + 1 < linha.len and
        linha[i + 1] in Digits):
      result.add '#'
      if linha[i] in "+-": inc i
      while i < linha.len and (linha[i] in Digits or
                               linha[i] in ".,%"): inc i
    else:
      result.add linha[i]; inc i
  result = result.strip()

proc valorMod(linha: string): float =
  var soma = 0.0; var cnt = 0; var sinal = 1.0
  var i = 0
  while i < linha.len:
    let ehNum = linha[i] in Digits or
      (linha[i] in "+-" and i + 1 < linha.len and
       linha[i + 1] in Digits)
    if ehNum:
      var txt = ""
      if linha[i] in "+-": txt.add linha[i]; inc i
      while i < linha.len and (linha[i] in Digits or
                               linha[i] in ".,"):
        txt.add linha[i]; inc i
      if i < linha.len and linha[i] == '%': inc i
      txt = txt.replace(",", "")
      try:
        let v = parseFloat(txt)
        if cnt == 0 and v < 0: sinal = -1.0
        soma += ln(1.0 + abs(v)); inc cnt
      except ValueError: discard
    else:
      inc i
  if cnt == 0: return 0.0
  result = sinal * min(2.0, (soma / cnt.float) / ln(101.0))
  result = round(result * 32.0) / 32.0

type
  ItemR = object
    slot, raridade, base, nome: string
    mods: seq[string]
    modValores: seq[float]
    raw: string
  Doador = object
    fonte, classe, ascendencia, skill: string
    nivel: int
    nos: seq[int]
    gems: seq[string]
    itens: seq[ItemR]

proc parseDoador(xml, fonte: string): Doador =
  result.fonte = fonte
  result.classe = attr(xml, "className")
  result.ascendencia = attr(xml, "ascendClassName")
  let bi = xml.find("<Build ")
  if bi >= 0:
    try: result.nivel = parseInt(
      attr(xml[bi ..< min(xml.len, bi + 300)], "level"))
    except ValueError: result.nivel = 100
  let ni = xml.find("nodes=\"")
  if ni >= 0:
    let fim = xml.find('"', ni + 7)
    for tok in xml[ni + 7 ..< fim].split(','):
      let t = tok.strip()
      if t.len > 0:
        try: result.nos.add parseInt(t)
        except ValueError: discard
  var pos = 0
  while true:
    let gi = xml.find("<Gem ", pos)
    if gi < 0: break
    let fim = xml.find("/>", gi)
    if fim < 0: break
    let tag = xml[gi ..< fim + 2]
    if attr(tag, "enabled") != "false":
      let nome = attr(tag, "nameSpec")
      if nome.len > 0:
        if result.skill.len == 0: result.skill = nome
        result.gems.add nome
    pos = fim + 2
  var porId = initTable[string, ItemR]()
  pos = 0
  while true:
    let ii = xml.find("<Item id=\"", pos)
    if ii < 0: break
    let fimTag = xml.find('>', ii)
    let fim = xml.find("</Item>", ii)
    if fimTag < 0 or fim < 0: break
    let id = attr(xml[ii ..< fimTag], "id")
    var item = ItemR(raw: xml[ii ..< fim + 7])
    var linhas: seq[string]
    for l in xml[fimTag + 1 ..< fim].splitLines():
      let t = l.strip()
      if t.len > 0: linhas.add t
    var idx = 0
    for l in linhas:
      if l.startsWith("Rarity:"):
        item.raridade = l[7 .. ^1].strip().toUpperAscii()
        idx = linhas.find(l) + 1
        break
    if idx < linhas.len: item.nome = linhas[idx]; inc idx
    if idx < linhas.len and linhas[idx] != "--":
      item.base = linhas[idx]; inc idx
    for l in linhas[idx .. ^1]:
      if l == "--" or l.startsWith("Sockets:") or
         l.startsWith("LevelReq:") or l.startsWith("Implicits:") or
         l.startsWith("Item Level:") or l.startsWith("Quality:") or
         l.startsWith("Corrupted") or l.startsWith("League:") or
         l.startsWith("Source:") or l.startsWith("Crafted:") or
         l.startsWith("Prefix:") or l.startsWith("Suffix:") or
         l.startsWith("Radius:") or l.startsWith("Limited to:") or
         l.startsWith("Requirements:") or l.startsWith("Level:") or
         l.startsWith("Str:") or l.startsWith("Dex:") or
         l.startsWith("Int:") or l.startsWith("Has Alt Variant") or
         l.startsWith("Selected Variant") or
         l.startsWith("Variant:") or l.startsWith("Armour:") or
         l.startsWith("Evasion:") or
         l.startsWith("Energy Shield:") or l.startsWith("Ward:") or
         l.startsWith("Block:") or
         l.startsWith("Physical Damage:") or
         l.startsWith("Elemental Damage:") or
         l.startsWith("Chaos Damage:") or
         l.startsWith("Critical Hit Chance:") or
         l.startsWith("Attacks per Second:") or
         l.startsWith("Weapon Range:") or
         l.startsWith("Charm Slots:") or l.startsWith("Flask") or
         l.startsWith("Lasts") or l.startsWith("Consumes") or
         l.startsWith("Currently has") or
         l.startsWith("Recovers") or l.startsWith("Grants") or
         l.startsWith("Requires") or l.startsWith("Note:") or
         l.startsWith("Unique ID:"):
        continue
      let m = normalizarMod(l)
      if m.len > 2:
        item.mods.add m
        item.modValores.add valorMod(l)
    porId[id] = item
    pos = fim + 7
  pos = 0
  while true:
    let si = xml.find("<Slot ", pos)
    if si < 0: break
    let fim = xml.find("/>", si)
    if fim < 0: break
    let tag = xml[si ..< fim]
    let id = attr(tag, "itemId")
    if id in porId:
      var item = porId[id]
      item.slot = attr(tag, "name")
      result.itens.add item
    pos = fim + 2
  pos = 0
  while true:
    let si = xml.find("<Socket ", pos)
    if si < 0: break
    let fim = xml.find("/>", si)
    if fim < 0: break
    let tag = xml[si ..< fim]
    let id = attr(tag, "itemId")
    if id in porId and id.len > 0 and id != "0":
      var item = porId[id]
      item.slot = "Jewel " & attr(tag, "nodeId")
      var jaTem = false
      for j in result.itens:
        if j.raw == item.raw: jaTem = true
      if not jaTem: result.itens.add item
    pos = fim + 2

# ---------- vocab / julgadora -----------------------------------

type Vocab = object
  dim: int
  classes, ascendencias, gems, slots, raridades, bases,
    mods: seq[string]
  nos: seq[int]
  offClasse, offAsc, offNivel, offNos, offGems, offSkill,
    offSlots, offBases, offMods, offModsValor: int

proc carregarVocab(path: string): Vocab =
  let v = parseJson(readFile(path))
  result.dim = v["dim"].getInt()
  proc ss(j: JsonNode): seq[string] = j.getElems().mapIt(it.getStr())
  result.classes = ss(v["classes"])
  result.ascendencias = ss(v["ascendencias"])
  result.gems = ss(v["gems"])
  result.slots = ss(v["slots"])
  result.raridades = ss(v["raridades"])
  result.bases = ss(v["bases"])
  result.mods = ss(v["mods"])
  result.nos = v["nos"].getElems().mapIt(it.getInt())
  let l = v["layout"]
  result.offClasse = l["classe"].getInt()
  result.offAsc = l["ascendencia"].getInt()
  result.offNivel = l["nivel"].getInt()
  result.offNos = l["nos"].getInt()
  result.offGems = l["gems"].getInt()
  result.offSkill = l["skillPrincipal"].getInt()
  result.offSlots = l["slotRaridade"].getInt()
  result.offBases = l["bases"].getInt()
  result.offMods = l["mods"].getInt()
  result.offModsValor = l["modsValor"].getInt()

proc codificar(v: Vocab, d: Doador): seq[(int, float32)] =
  var vistos = initHashSet[int]()
  template addAtivo(i: int, val: float32) =
    if i >= 0 and i notin vistos:
      vistos.incl i
      result.add (i, val)
  let ci = v.classes.find(d.classe)
  if ci >= 0: addAtivo(v.offClasse + ci, 1.0f32)
  let ai = v.ascendencias.find(d.ascendencia)
  if ai >= 0: addAtivo(v.offAsc + ai, 1.0f32)
  result.add (v.offNivel, float32(d.nivel) / 100.0'f32)
  for n in d.nos:
    let i = v.nos.binarySearch(n)
    if i >= 0: addAtivo(v.offNos + i, 1.0f32)
  for g in d.gems:
    let i = v.gems.binarySearch(g)
    if i >= 0: addAtivo(v.offGems + i, 1.0f32)
  let si = v.gems.binarySearch(d.skill)
  if si >= 0: addAtivo(v.offSkill + si, 1.0f32)
  for it in d.itens:
    let sli = v.slots.find(it.slot)
    let ri = v.raridades.find(it.raridade)
    if sli >= 0 and ri >= 0:
      addAtivo(v.offSlots + sli * v.raridades.len + ri, 1.0f32)
    let bi = v.bases.binarySearch(it.base)
    if bi >= 0: addAtivo(v.offBases + bi, 1.0f32)
    for k, m in it.mods:
      let mi = v.mods.binarySearch(m)
      if mi >= 0:
        addAtivo(v.offMods + mi, 1.0f32)
        let vi = v.offModsValor + mi
        var achou = false
        for e in result.mitems:
          if e[0] == vi:
            e[1] += float32(it.modValores[k]); achou = true; break
        if not achou and it.modValores[k] != 0:
          vistos.incl vi
          result.add (vi, float32(it.modValores[k]))

type Rede = object
  w1, b1, w2, b2, w3, b3: seq[float32]

proc carregarPesos(path: string): seq[Rede] =
  let buf = readFile(path)
  doAssert buf[0 ..< 5] == "TNIM1", path
  var pos = 5
  proc u32(): int =
    var x: int32; copyMem(addr x, unsafeAddr buf[pos], 4)
    pos += 4; int(x)
  let count = u32()
  var tab = initTable[string, seq[float32]]()
  for _ in 0 ..< count:
    let nomeLen = u32()
    let nome = buf[pos ..< pos + nomeLen]; pos += nomeLen
    inc pos
    let ndim = u32()
    var total = 1
    for _ in 0 ..< ndim: total *= u32()
    var dados = newSeq[float32](total)
    copyMem(addr dados[0], unsafeAddr buf[pos], total * 4)
    pos += total * 4
    tab[nome] = dados
  for i in 0 ..< 5:
    result.add Rede(w1: tab["net" & $i & ".l1.weight"],
      b1: tab["net" & $i & ".l1.bias"],
      w2: tab["net" & $i & ".l2.weight"],
      b2: tab["net" & $i & ".l2.bias"],
      w3: tab["net" & $i & ".l3.weight"],
      b3: tab["net" & $i & ".l3.bias"])

proc gelu(x: float32): float32 =
  0.5'f32 * x * (1 + tanh(0.79788456'f32 * (x + 0.044715'f32 * x * x * x)))

proc julgar(redes: seq[Rede],
            ativos: seq[(int, float32)]): (float, float, float) =
  ## (dpsPrevisto, ehpPrevisto, desvio log DPS entre redes)
  var somaD, somaE = 0.0
  var predsD: seq[float]
  for rede in redes:
    var h1 = rede.b1
    for (i, val) in ativos:
      let base = i * 256
      for j in 0 ..< 256: h1[j] += val * rede.w1[base + j]
    for j in 0 ..< 256: h1[j] = gelu(h1[j])
    var h2 = rede.b2
    for i in 0 ..< 256:
      let val = h1[i]; let base = i * 128
      for j in 0 ..< 128: h2[j] += val * rede.w2[base + j]
    for j in 0 ..< 128: h2[j] = gelu(h2[j])
    var o0 = rede.b3[0]; var o1 = rede.b3[1]
    for i in 0 ..< 128:
      o0 += h2[i] * rede.w3[i * 2]
      o1 += h2[i] * rede.w3[i * 2 + 1]
    somaD += o0.float; somaE += o1.float; predsD.add o0.float
  let mediaD = somaD / redes.len.float
  var varD = 0.0
  for p in predsD: varD += (p - mediaD) ^ 2
  (exp(mediaD) - 1, exp(somaE / redes.len.float) - 1,
   sqrt(varD / redes.len.float))

# ---------- arvore de passivas ----------------------------------

type Arvore = object
  adj: Table[int, seq[int]]
  stats: Table[int, string]   # stats concatenados, minusculo
  ascendencia: HashSet[int]   # nos de ascendencia (intocados)
  inicioClasse: HashSet[int]


# ---------- linhas rotuladas novas --------------------------------

type Linha = object
  origem, id, ascendencia, arquivo, xmlPath, hash: string
  dps, ehp: float
  teste: bool

const BairroFraco = ["Spirit Walker", "Shaman", "Chronomancer",
                     "Acolyte of Chayula"]

proc carregarLinhas(path: string):
    tuple[linhas: seq[Linha], semXml, duplicadas: int,
          dupPorOrigem: Table[string, int]] =
  var vistos = initHashSet[string]()
  var porOrigem = initTable[string, seq[int]]()
  for linha in readFile(path).splitLines():
    if linha.len == 0 or linha.startsWith("origem\t"): continue
    let c = linha.split('\t')
    if c.len < 7 or c[6].len == 0:
      inc result.semXml; continue
    let xml = readFile(c[6])
    let h = $secureHash(xml)
    if h in vistos:
      inc result.duplicadas
      result.dupPorOrigem[c[0]] =
        result.dupPorOrigem.getOrDefault(c[0]) + 1
      continue
    vistos.incl h
    porOrigem.mgetOrPut(c[0], @[]).add result.linhas.len
    result.linhas.add Linha(origem: c[0], id: c[1],
      ascendencia: c[2], dps: parseFloat(c[3]),
      ehp: parseFloat(c[4]), arquivo: c[5], xmlPath: c[6],
      hash: h)
  # teste estratificado por origem: ordem por hash do XML,
  # posicoes 4,9,14,... (20%), separado antes do treino
  for origem, idxs in porOrigem:
    var ordem = idxs
    let hashes = result.linhas.mapIt(it.hash)
    ordem.sort(proc(a, b: int): int = cmp(hashes[a], hashes[b]))
    for pos, i in ordem:
      if pos mod 5 == 4: result.linhas[i].teste = true

proc mediana(v: seq[float]): float =
  if v.len == 0: return -1
  let s = v.sorted
  if s.len mod 2 == 1: s[s.len div 2]
  else: (s[s.len div 2 - 1] + s[s.len div 2]) / 2

proc montar(args: Table[string, string]) =
  let vocab = carregarVocab(args["vocab"])
  let (linhas, semXml, duplicadas, dupPorOrigem) =
    carregarLinhas(args["linhas"])
  var porOrigem = initTable[string, tuple[total, teste: int]]()
  for l in linhas:
    var t = porOrigem.getOrDefault(l.origem)
    inc t.total
    if l.teste: inc t.teste
    porOrigem[l.origem] = t
  echo "sem_xml=", semXml, " duplicadas=", duplicadas
  for origem in porOrigem.keys.toSeq.sorted:
    let t = porOrigem[origem]
    echo "origem=", origem, " unicas=", t.total,
         " treino=", t.total - t.teste, " teste=", t.teste,
         " duplicadas_removidas=",
         dupPorOrigem.getOrDefault(origem)
  let nTeste = linhas.countIt(it.teste)
  echo "total_unicas=", linhas.len, " treino=",
       linhas.len - nTeste, " teste=", nTeste
  # dataset antigo (etapa22 tudo-treino)
  let antigo = readFile(args["dataset-antigo"])
  doAssert antigo[0 ..< 7] == "RECIPE1"
  proc i32(s: string, off: int): int =
    var v: int32; copyMem(addr v, unsafeAddr s[off], 4); int(v)
  let nAntigo = i32(antigo, 11); let dim = i32(antigo, 15)
  doAssert dim == vocab.dim,
    "dim antigo=" & $dim & " vocab=" & $vocab.dim
  let xOff = 23
  let yOff = xOff + nAntigo * dim * 4
  let mOff = yOff + nAntigo * 2 * 4
  let hOff = mOff + nAntigo * 2 * 4
  let nNovo = nAntigo + linhas.len
  var saida = open(args["out-bin"], fmWrite)
  var cab = "RECIPE1"
  proc addI32(buf: var string, v: int) =
    for shift in [0, 8, 16, 24]:
      buf.add char((v shr shift) and 0xff)
  cab.addI32(1); cab.addI32(nNovo); cab.addI32(dim)
  cab.addI32(nTeste)
  saida.write cab
  saida.write antigo[xOff ..< yOff]
  var densa = newSeq[float32](dim)
  for l in linhas:
    for j in 0 ..< dim: densa[j] = 0
    let d = parseDoador(readFile(l.xmlPath), l.id)
    for (i, v) in codificar(vocab, d): densa[i] = v
    discard saida.writeBuffer(addr densa[0], dim * 4)
  saida.write antigo[yOff ..< mOff]
  for l in linhas:
    var y = [float32(ln(1 + max(l.dps, 0.0))),
             float32(ln(1 + max(l.ehp, 0.0)))]
    discard saida.writeBuffer(addr y[0], 8)
  saida.write antigo[mOff ..< hOff]
  for l in linhas:
    var m = [float32(if l.dps > 0: 1 else: 0),
             float32(if l.ehp > 0: 1 else: 0)]
    discard saida.writeBuffer(addr m[0], 8)
  for i in 0 ..< nAntigo: saida.write '\0'
  for l in linhas:
    saida.write(if l.teste: '\1' else: '\0')
  saida.close()
  echo "dataset_novo n=", nNovo, " dim=", dim,
       " holdout=", nTeste, " (antigo=", nAntigo, ")"
  var ev = "origem\tid\tascendencia\tdps\tehp\tconjunto\t" &
           "arquivo\thash_xml\n"
  for l in linhas:
    ev.add [l.origem, l.id, l.ascendencia, $int(l.dps),
            $int(l.ehp), if l.teste: "teste" else: "treino",
            l.arquivo, l.hash].join("\t") & "\n"
  writeFile(args["out-linhas"], ev)

proc avaliar(args: Table[string, string]) =
  let vocab = carregarVocab(args["vocab"])
  let (linhas, _, _, _) = carregarLinhas(args["linhas"])
  let antiga = carregarPesos(args["pesos-antigo"])
  let temNova = args.hasKey("pesos-novo")
  let nova = if temNova: carregarPesos(args["pesos-novo"])
             else: antiga
  var ev = "origem\tid\tascendencia\tdps_real\tpred_antigo\t" &
           "erro_antigo_pct\tpred_novo\terro_novo_pct\t" &
           "bairro_fraco\n"
  var errA, errN, errAF, errNF: seq[float]
  var porOrigem = initTable[string, tuple[a, n: seq[float]]]()
  for l in linhas:
    if not l.teste or l.dps <= 0: continue
    let d = parseDoador(readFile(l.xmlPath), l.id)
    let ativos = codificar(vocab, d)
    let (pa, _, _) = julgar(antiga, ativos)
    let (pn, _, _) = julgar(nova, ativos)
    let ea = abs(pa - l.dps) / l.dps * 100
    let en = abs(pn - l.dps) / l.dps * 100
    let fraco = l.ascendencia in BairroFraco
    errA.add ea; errN.add en
    if fraco: errAF.add ea; errNF.add en
    var t = porOrigem.getOrDefault(l.origem)
    t.a.add ea; t.n.add en; porOrigem[l.origem] = t
    ev.add [l.origem, l.id, l.ascendencia, $int(l.dps),
            $int(pa), formatFloat(ea, ffDecimal, 1),
            $int(pn), formatFloat(en, ffDecimal, 1),
            if fraco: "sim" else: "nao"].join("\t") & "\n"
  writeFile(args["out-erro"], ev)
  echo "teste_n=", errA.len
  echo "erro_mediano_antigo_pct=",
       formatFloat(mediana(errA), ffDecimal, 1)
  if temNova:
    echo "erro_mediano_novo_pct=",
         formatFloat(mediana(errN), ffDecimal, 1)
  echo "bairro_fraco_n=", errAF.len,
       " erro_antigo_pct=",
       formatFloat(mediana(errAF), ffDecimal, 1),
       if temNova: " erro_novo_pct=" &
         formatFloat(mediana(errNF), ffDecimal, 1) else: ""
  for origem in porOrigem.keys.toSeq.sorted:
    let t = porOrigem[origem]
    echo "origem=", origem, " n=", t.a.len,
         " erro_antigo_pct=",
         formatFloat(mediana(t.a), ffDecimal, 1),
         if temNova: " erro_novo_pct=" &
           formatFloat(mediana(t.n), ffDecimal, 1) else: ""

proc teste() =
  var ok = 0; var total = 0
  template check(cond: bool, nome: string) =
    inc total
    if cond: inc ok else: echo "FALHOU: ", nome
  check(mediana(@[1.0, 3.0, 2.0]) == 2.0, "mediana impar")
  check(mediana(@[1.0, 2.0, 3.0, 4.0]) == 2.5, "mediana par")
  check(mediana(@[]) == -1, "mediana vazia")
  check("Spirit Walker" in BairroFraco, "bairro fraco")
  check(normalizarMod("+43 to Spirit") == "# to Spirit",
        "normalizar mod")
  echo "teste retreinar_julgadora: ", ok, "/", total, " ok"
  if ok != total: quit(1)

when isMainModule:
  var args = initTable[string, string]()
  var cmd = ""
  for a in commandLineParams():
    if a.startsWith("--"):
      let p = a[2 .. ^1].split('=', 1)
      args[p[0]] = if p.len > 1: p[1] else: "sim"
    elif cmd.len == 0: cmd = a
  case cmd
  of "teste": teste()
  of "montar": montar(args)
  of "avaliar": avaliar(args)
  else:
    echo "uso: retreinar_julgadora teste|montar|avaliar ..."
    quit(1)
