## Evolucao a partir das sementes novas Dark Consequences e
## Perfect Strike (rodada de distancia, codigo publico permitido),
## com Spirit >= 0 como trava dura de campea.
##
## Desenho declarado antes de evoluir:
## - Fenotipo = XML da semente. Mutacoes: (1) troca de nos
##   passivos folha->fronteira na arvore 1_0 (adjacencia do
##   tree.json, ascendencia intocada, contagem de nos nao sobe
##   acima da semente +2); (2) liga/desliga grupo de skill nao
##   principal (reserva de Spirit); (3) troca de gema de suporte
##   do grupo principal por suporte visto em build do pool;
##   (4) transplante de item de mesmo slot vindo do pool
##   (campeas nossas + a outra semente). Combinacoes de 1 a 3
##   mutacoes por filho.
## - Filtro: julgadora etapa 22 (pesos-tudo, vocab v24), mesma
##   codificacao de receita da maquina de evolucao
##   (montadora_etapa24: parseDoador/codificarPara adaptados
##   para o doador ser a propria build). Fitness = DPS previsto
##   pessimista, pred * exp(-0,5 * desvio do ensemble), k da
##   calibracao etapa22. Previsao e filtro, nunca resultado.
## - Juiz: PoB2 0.28.1 na regua honesta via medir_distancia,
##   em pedacos, linha a linha. Campea so com Spirit corrigido
##   >= 0 (correcao da campanha: +100 menos os nos de quest de
##   Spirit alocados, declarada no medir_distancia); selecao
##   dos pais da geracao seguinte entre os validados Spirit
##   corrigido >= 0 (topo DPS + diversidade de operador).
## - Resultado nasce da evolucao: cada campea declara semente,
##   geracao, operadores e quantidade de mudancas acumuladas
##   contra a semente (nos, grupos, suportes, itens).
##
## Rodada Spirit Walker jogavel (2026-12-31): opcoes novas
## --defesa-obrigatoria=1 (grupo com Ghost Dance, Convalescence
## ou Pain Offering nunca e desligado por mutacao; filho sem
## camada defensiva e descartado e contado; vies de nos para
## defesa) e --selecao=defesa (baldes por peso w do EHP previsto:
## score = ln(DPS previsto pessimista) + w*ln(EHP previsto),
## w em 0/0,5/1/1,5/2/3, teto por pai e por operador em cada
## balde). Previsao continua filtro; quem decide e o PoB2.
##
## Uso:
##   evoluir_sementes teste
##   evoluir_sementes gerar --semente-nome=<nome> \
##     --pais=<dir com xmls pais> --pool=<dir com xmls pool> \
##     --vocab=<receitas-v24.vocab.json> --pesos=<pesos-tudo.bin> \
##     --tree=<TreeData/1_0/tree.json> --out=<dir> \
##     --n=4000 --top=40 --seed=1 --geracao=1
##   evoluir_sementes analisar --candidatos=<candidatos.tsv> \
##     --medicoes=<dir com tsvs de medicao> --out=<campeas.tsv>
import std/[os, strutils, tables, algorithm, math, json, random,
            sets, sequtils]

# ---------- utilidades de XML (adaptadas da maquina etapa24) ----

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

proc carregarArvore(path: string): Arvore =
  let t = parseJson(readFile(path))
  for chave, no in t["nodes"]:
    let id = parseInt(chave)
    if no.hasKey("ascendancyName") or
       no.getOrDefault("isAscendancyStart").getBool(false):
      result.ascendencia.incl id
    if no.hasKey("classesStart"):
      result.inicioClasse.incl id
    var st = ""
    if no.hasKey("stats"):
      for s in no["stats"]: st.add s.getStr().toLowerAscii() & ";"
    result.stats[id] = st
    if no.hasKey("connections"):
      for c in no["connections"]:
        let outro = c["id"].getInt()
        result.adj.mgetOrPut(id, @[]).add outro
        result.adj.mgetOrPut(outro, @[]).add id

const pecasDefensivas = ["Ghost Dance", "Convalescence",
                         "Pain Offering"]
var defesaObrigatoria = false
var pesoNoCache = initTable[int, float]()

proc temCamadaDefensiva(xml: string): bool =
  for p in pecasDefensivas:
    if "nameSpec=\"" & p & "\"" in xml: return true

proc pesoNo(arv: Arvore, id: int): float =
  ## Vies declarado: no com stat de dano/defesa/sustentacao vale
  ## mais na escolha de fronteira; folha com peso baixo sai antes.
  ## Com --defesa-obrigatoria, defesa pesa mais que dano.
  ## Cache: o comparador de ordenacao chama pesoNo muitas vezes
  ## por mutacao; sem cache a geracao fica lenta sob disputa.
  if id in pesoNoCache: return pesoNoCache[id]
  let st = arv.stats.getOrDefault(id)
  let termos = if defesaObrigatoria:
      @[("damage", 1.0), ("critical", 0.5), ("spirit", 3.0),
       ("life", 4.0), ("energy shield", 4.0), ("mana", 1.0),
       ("attack speed", 0.5), ("cast speed", 0.5),
       ("resistance", 3.0), ("armour", 3.0), ("evasion", 3.0),
       ("block", 2.0), ("deflect", 2.0), ("attributes", 1.0),
       ("minion", 1.0)]
    else:
      @[("damage", 3.0), ("critical", 2.0), ("spirit", 3.0),
       ("life", 1.5), ("energy shield", 1.5), ("mana", 1.0),
       ("attack speed", 1.5), ("cast speed", 1.5),
       ("resistance", 1.0), ("armour", 0.5), ("evasion", 0.5),
       ("attributes", 0.5)]
  for (termo, peso) in termos:
    if termo in st: result += peso
  pesoNoCache[id] = result

proc nosDoXml(xml: string): seq[int] =
  let ni = xml.find("nodes=\"")
  if ni < 0: return
  let fim = xml.find('"', ni + 7)
  for tok in xml[ni + 7 ..< fim].split(','):
    let t = tok.strip()
    if t.len > 0:
      try: result.add parseInt(t)
      except ValueError: discard

proc trocarNos(xml: string, nos: seq[int]): string =
  let ni = xml.find("nodes=\"")
  if ni < 0: return xml
  let fim = xml.find('"', ni + 7)
  xml[0 ..< ni + 7] & nos.mapIt($it).join(",") & xml[fim .. ^1]

proc folhas(arv: Arvore, alocados: HashSet[int]): seq[int] =
  for id in alocados:
    if id in arv.ascendencia or id in arv.inicioClasse: continue
    var vizAlocados = 0
    for v in arv.adj.getOrDefault(id):
      if v in alocados: inc vizAlocados
    if vizAlocados <= 1: result.add id

proc fronteira(arv: Arvore, alocados: HashSet[int]): seq[int] =
  var vistos = initHashSet[int]()
  for id in alocados:
    for v in arv.adj.getOrDefault(id):
      if v notin alocados and v notin vistos and
         v notin arv.ascendencia and v notin arv.inicioClasse:
        vistos.incl v
        result.add v

# ---------- mutacoes no XML -------------------------------------

type Mutacao = object
  xml: string
  operadores: seq[string]
  mudancas: int

proc gruposSkill(xml: string): seq[tuple[ini, fim: int]] =
  var pos = 0
  while true:
    let s = xml.find("<Skill ", pos)
    if s < 0: break
    let e = xml.find("</Skill>", s)
    if e < 0: break
    result.add (s, e + 8)
    pos = e + 8

proc mutarNos(rng: var Rand, arv: Arvore, xml: string,
              tetoNos: int): Mutacao =
  result.xml = xml
  var alocados = nosDoXml(xml).toHashSet()
  if alocados.len == 0: return
  let sorteio = rng.rand(1.0)
  var trocas = 1 + rng.rand(3)          # 1..4
  if sorteio < 0.15: trocas = 5 + rng.rand(4)  # salto maior
  var feitas = 0
  for _ in 0 ..< trocas:
    let fl = folhas(arv, alocados)
    let fr = fronteira(arv, alocados)
    if fl.len == 0 or fr.len == 0: break
    # folha: vies para peso baixo; fronteira: vies para peso alto
    var ruido = initTable[int, float]()
    for id in fl: ruido[id] = rng.rand(2.0)
    for id in fr: ruido[id] = rng.rand(3.0)
    var flOrd = fl
    flOrd.sort(proc(a, b: int): int =
      cmp(arv.pesoNo(a) + ruido[a], arv.pesoNo(b) + ruido[b]))
    let sai = flOrd[rng.rand(min(4, flOrd.len - 1))]
    var frOrd = fr
    frOrd.sort(proc(a, b: int): int =
      cmp(arv.pesoNo(b) + ruido[b], arv.pesoNo(a) + ruido[a]))
    let entra = frOrd[rng.rand(min(9, frOrd.len - 1))]
    alocados.excl sai
    alocados.incl entra
    inc feitas
  if feitas > 0:
    var lista = toSeq(alocados)
    lista.sort()
    if lista.len <= tetoNos:
      result.xml = trocarNos(xml, lista)
      result.operadores.add "nos:" & $feitas
      result.mudancas = feitas * 2

proc mutarGrupo(rng: var Rand, xml: string): Mutacao =
  result.xml = xml
  let grupos = gruposSkill(xml)
  if grupos.len < 2: return
  var principal = 0
  try: principal = parseInt(attr(xml, "mainSocketGroup")) - 1
  except ValueError: principal = 0
  var candidatos: seq[int]
  for i in 0 ..< grupos.len:
    if i == principal: continue
    if defesaObrigatoria:
      # camada defensiva obrigatoria: grupo com peca defensiva
      # ligada nunca e desligado por mutacao
      let blocoI = xml[grupos[i].ini ..< grupos[i].fim]
      if temCamadaDefensiva(blocoI): continue
    candidatos.add i
  if candidatos.len == 0: return
  let gi = candidatos[rng.rand(candidatos.len - 1)]
  let (ini, fim) = grupos[gi]
  let bloco = xml[ini ..< fim]
  let tagFim = bloco.find('>')
  var tag = bloco[0 ..< tagFim]
  var novoBloco: string
  if "enabled=\"true\"" in tag:
    novoBloco = bloco.replace("enabled=\"true\"",
                              "enabled=\"false\"")
    result.operadores.add "grupo-off:" & $(gi + 1)
  elif "enabled=\"false\"" in tag:
    novoBloco = bloco.replace("enabled=\"false\"",
                              "enabled=\"true\"")
    result.operadores.add "grupo-on:" & $(gi + 1)
  else:
    return
  result.xml = xml[0 ..< ini] & novoBloco & xml[fim .. ^1]
  result.mudancas = 1

type SuportePool = object
  nome, tag: string

proc coletarSuportes(xmls: seq[string]): seq[SuportePool] =
  var vistos = initHashSet[string]()
  for xml in xmls:
    var pos = 0
    while true:
      let gi = xml.find("<Gem ", pos)
      if gi < 0: break
      let fim = xml.find("/>", gi)
      if fim < 0: break
      let tag = xml[gi ..< fim + 2]
      if attr(tag, "skillId").startsWith("Support"):
        let nome = attr(tag, "nameSpec")
        if nome.len > 0 and nome notin vistos:
          vistos.incl nome
          result.add SuportePool(nome: nome, tag: tag)
      pos = fim + 2

proc mutarSuporte(rng: var Rand, xml: string,
                  pool: seq[SuportePool]): Mutacao =
  result.xml = xml
  if pool.len == 0: return
  let grupos = gruposSkill(xml)
  var principal = 0
  try: principal = parseInt(attr(xml, "mainSocketGroup")) - 1
  except ValueError: principal = 0
  if principal < 0 or principal >= grupos.len: return
  let (ini, fim) = grupos[principal]
  let bloco = xml[ini ..< fim]
  var suportes: seq[tuple[ini, fim: int, nome: string]]
  var pos = 0
  while true:
    let gi = bloco.find("<Gem ", pos)
    if gi < 0: break
    let gf = bloco.find("/>", gi)
    if gf < 0: break
    let tag = bloco[gi ..< gf + 2]
    if attr(tag, "skillId").startsWith("Support") and
       attr(tag, "enabled") != "false":
      suportes.add (gi, gf + 2, attr(tag, "nameSpec"))
    pos = gf + 2
  if suportes.len == 0: return
  let alvo = suportes[rng.rand(suportes.len - 1)]
  var novo = pool[rng.rand(pool.len - 1)]
  var tentativas = 0
  while novo.nome == alvo.nome and tentativas < 10:
    novo = pool[rng.rand(pool.len - 1)]
    inc tentativas
  if novo.nome == alvo.nome: return
  let novoBloco = bloco[0 ..< alvo.ini] & novo.tag &
                  bloco[alvo.fim .. ^1]
  result.xml = xml[0 ..< ini] & novoBloco & xml[fim .. ^1]
  result.operadores.add "suporte:" & alvo.nome & "->" & novo.nome
  result.mudancas = 1

type ItemPool = object
  slot, raw, origem: string

proc coletarItens(xmls: seq[tuple[nome, xml: string]]): seq[ItemPool] =
  for (nome, xml) in xmls:
    let d = parseDoador(xml, nome)
    for it in d.itens:
      if it.slot.len > 0 and not it.slot.startsWith("Jewel"):
        result.add ItemPool(slot: it.slot, raw: it.raw,
                            origem: nome)

proc mutarItem(rng: var Rand, xml: string,
               pool: seq[ItemPool]): Mutacao =
  result.xml = xml
  # slots equipados do pai
  var slots: seq[tuple[nome, id: string]]
  var pos = 0
  while true:
    let si = xml.find("<Slot ", pos)
    if si < 0: break
    let fim = xml.find("/>", si)
    if fim < 0: break
    let tag = xml[si ..< fim]
    let id = attr(tag, "itemId")
    if id.len > 0 and id != "0":
      slots.add (attr(tag, "name"), id)
    pos = fim + 2
  if slots.len == 0 or pool.len == 0: return
  for _ in 0 ..< 12:
    let (slotNome, itemId) = slots[rng.rand(slots.len - 1)]
    var cands: seq[ItemPool]
    for it in pool:
      if it.slot == slotNome: cands.add it
    if cands.len == 0: continue
    let novo = cands[rng.rand(cands.len - 1)]
    # bloco <Item id="itemId">...</Item> do pai
    let marcador = "<Item id=\"" & itemId & "\""
    let ii = xml.find(marcador)
    if ii < 0: continue
    let fim = xml.find("</Item>", ii)
    if fim < 0: continue
    let blocoAntigo = xml[ii ..< fim + 7]
    if blocoAntigo == novo.raw: continue
    # raw do doador com o id do slot do pai
    var rawNovo = novo.raw
    let idIni = rawNovo.find("id=\"")
    if idIni >= 0:
      let idFim = rawNovo.find('"', idIni + 4)
      rawNovo = rawNovo[0 ..< idIni + 4] & itemId &
                rawNovo[idFim .. ^1]
    result.xml = xml[0 ..< ii] & rawNovo & xml[fim + 7 .. ^1]
    result.operadores.add "item:" & slotNome & "<-" & novo.origem
    result.mudancas = 1
    return

proc mutar(rng: var Rand, arv: Arvore, xml: string, tetoNos: int,
           suportes: seq[SuportePool], itens: seq[ItemPool],
           opsMax = 3): Mutacao =
  result.xml = xml
  var qtd = if rng.rand(1.0) < 0.55: 1
            elif rng.rand(1.0) < 0.75: 2 else: 3
  qtd = min(qtd, max(1, opsMax))
  for _ in 0 ..< qtd:
    let sorteio = rng.rand(1.0)
    var m: Mutacao
    if sorteio < 0.45:
      m = mutarNos(rng, arv, result.xml, tetoNos)
    elif sorteio < 0.65:
      m = mutarGrupo(rng, result.xml)
    elif sorteio < 0.85:
      m = mutarSuporte(rng, result.xml, suportes)
    else:
      m = mutarItem(rng, result.xml, itens)
    if m.mudancas > 0:
      result.xml = m.xml
      result.operadores.add m.operadores
      result.mudancas += m.mudancas
  if result.mudancas == 0:
    let m = mutarNos(rng, arv, result.xml, tetoNos)
    result = m

# ---------- gerar candidatos ------------------------------------

proc lerDirXmls(dir: string): seq[tuple[nome, xml: string]] =
  var arquivos: seq[string]
  for kind, path in walkDir(dir):
    if kind == pcFile and path.endsWith(".xml"):
      arquivos.add path
  arquivos.sort()
  for path in arquivos:
    result.add (path.extractFilename(), readFile(path))

proc gerar(args: Table[string, string]) =
  defesaObrigatoria =
    args.getOrDefault("defesa-obrigatoria", "0") == "1"
  let sementeNome = args["semente-nome"]
  let pais = lerDirXmls(args["pais"])
  doAssert pais.len > 0, "sem pais em " & args["pais"]
  let pool = lerDirXmls(args["pool"])
  let vocab = carregarVocab(args["vocab"])
  let redes = carregarPesos(args["pesos"])
  let dimPesos = redes[0].w1.len div 256
  doAssert dimPesos == vocab.dim,
    "pesos dim=" & $dimPesos & " != vocab dim=" & $vocab.dim
  let arv = carregarArvore(args["tree"])
  let outDir = args["out"]
  createDir(outDir)
  let n = parseInt(args.getOrDefault("n", "4000"))
  let top = parseInt(args.getOrDefault("top", "40"))
  let geracao = args.getOrDefault("geracao", "1")
  var rng = initRand(parseInt(args.getOrDefault("seed", "1")))
  let suportes = coletarSuportes(pool.mapIt(it.xml) &
                                 pais.mapIt(it.xml))
  let itens = coletarItens(pool & pais)
  echo "pais=", pais.len, " pool=", pool.len,
       " suportes=", suportes.len, " itens=", itens.len,
       " julgadora=", redes.len, " redes dim=", vocab.dim,
       " defesaObrigatoria=", defesaObrigatoria
  type Cand = object
    pai, operadores: string
    mudancas: int
    xml: string
    predDps, predEhp, desvio, fitness: float
  var cands: seq[Cand]
  var descartadasSemCamada = 0
  let porPai = max(1, n div pais.len)
  for (paiNome, paiXml) in pais:
    let tetoNos = nosDoXml(paiXml).len + 2
    # pai tambem julgado, para referencia no log
    let dPai = parseDoador(paiXml, paiNome)
    let (pd, pe, dv) = julgar(redes, codificar(vocab, dPai))
    echo "pai ", paiNome, " predDps=", int(pd),
         " predEhp=", int(pe), " desvio=", dv.formatFloat(ffDecimal, 3)
    let opsMax = parseInt(args.getOrDefault("ops-max", "3"))
    for _ in 0 ..< porPai:
      let m = mutar(rng, arv, paiXml, tetoNos, suportes, itens,
                    opsMax)
      if m.mudancas == 0: continue
      if defesaObrigatoria and not temCamadaDefensiva(m.xml):
        inc descartadasSemCamada
        continue
      let d = parseDoador(m.xml, paiNome)
      let (predD, predE, desvio) = julgar(redes, codificar(vocab, d))
      let fitness = predD * exp(-0.5 * desvio)
      cands.add Cand(pai: paiNome,
                     operadores: m.operadores.join("+"),
                     mudancas: m.mudancas, xml: m.xml,
                     predDps: predD, predEhp: predE,
                     desvio: desvio, fitness: fitness)
  echo "julgadas=", cands.len,
       " descartadasSemCamada=", descartadasSemCamada
  cands.sort(proc(a, b: Cand): int = cmp(b.fitness, a.fitness))
  var selecionados: seq[Cand]
  if args.getOrDefault("selecao", "fitness") == "defesa":
    # Baldes por peso do EHP previsto (fronteira dano x defesa):
    # score = ln(DPS previsto pessimista) + w*ln(EHP previsto).
    # Teto por pai e por operador principal dentro de cada balde
    # para nao validar 48 copias do mesmo transplante.
    let pesos = [0.0, 0.5, 1.0, 1.5, 2.0, 3.0]
    var escolhidos = initHashSet[int]()
    proc score(c: Cand, w: float): float =
      ln(max(1.0, c.fitness)) + w * ln(max(1.0, c.predEhp))
    for bi, w in pesos:
      var quota = top div pesos.len
      if bi == 3: quota += top mod pesos.len
      var ordem = toSeq(0 ..< cands.len)
      ordem.sort(proc(a, b: int): int =
        cmp(score(cands[b], w), score(cands[a], w)))
      var porPaiB = initTable[string, int]()
      var porOpB = initTable[string, int]()
      let tetoPai = max(2, quota div 2)
      var noBalde = 0
      for idx in ordem:
        if noBalde >= quota: break
        if idx in escolhidos: continue
        let c = cands[idx]
        let op = c.operadores.split('+')[0].split(':')[0]
        if porPaiB.getOrDefault(c.pai) >= tetoPai: continue
        if porOpB.getOrDefault(op) >= tetoPai: continue
        porPaiB[c.pai] = porPaiB.getOrDefault(c.pai) + 1
        porOpB[op] = porOpB.getOrDefault(op) + 1
        escolhidos.incl idx
        selecionados.add c
        inc noBalde
      echo "balde w=", w, " selecionadas=", noBalde
    if selecionados.len < top:
      var ordem = toSeq(0 ..< cands.len)
      ordem.sort(proc(a, b: int): int =
        cmp(score(cands[b], 1.5), score(cands[a], 1.5)))
      for idx in ordem:
        if selecionados.len >= top: break
        if idx notin escolhidos:
          escolhidos.incl idx
          selecionados.add cands[idx]
  elif args.getOrDefault("selecao", "fitness") == "diversa":
    # Julgadora cega no bairro das sementes (predicao ~1% do
    # DPS real medido): fitness so nao escolhe. Selecao diversa:
    # 1/4 topo fitness + resto estratificado por operador,
    # sorteado dentro do balde. Declarado no relatorio.
    for c in cands[0 ..< min(top div 4, cands.len)]:
      selecionados.add c
    var baldes = initTable[string, seq[Cand]]()
    for c in cands:
      if c in selecionados: continue
      let op = c.operadores.split('+')[0].split(':')[0]
      baldes.mgetOrPut(op, @[]).add c
    var ops = toSeq(baldes.keys)
    ops.sort()
    for op in ops: rng.shuffle(baldes[op])
    var rodada = 0
    while selecionados.len < top:
      var entrou = false
      for op in ops:
        if selecionados.len >= top: break
        if rodada < baldes[op].len:
          selecionados.add baldes[op][rodada]
          entrou = true
      if not entrou: break
      inc rodada
  else:
    # selecao: top por fitness com teto por operador principal
    var porOperador = initTable[string, int]()
    let tetoOperador = max(4, top div 3)
    for c in cands:
      if selecionados.len >= top: break
      let op = c.operadores.split('+')[0].split(':')[0]
      if porOperador.getOrDefault(op) >= tetoOperador: continue
      porOperador[op] = porOperador.getOrDefault(op) + 1
      selecionados.add c
    if selecionados.len < top:
      for c in cands:
        if selecionados.len >= top: break
        if c notin selecionados: selecionados.add c
  var tsv = "id\tsemente\tgeracao\tpai\toperadores\tmudancas\t" &
            "pred_dps\tpred_ehp\tdesvio\tfitness\tarquivo\n"
  var lista = "grupo\torigem\tid\tcaminho\n"
  for i, c in selecionados:
    let id = sementeNome & "-g" & geracao & "-" &
             align($(i + 1), 3, '0')
    let arquivo = id & ".xml"
    writeFile(outDir / arquivo, c.xml)
    tsv.add [id, sementeNome, geracao, c.pai, c.operadores,
             $c.mudancas, $int(c.predDps), $int(c.predEhp),
             c.desvio.formatFloat(ffDecimal, 4),
             $int(c.fitness), arquivo].join("\t") & "\n"
    lista.add ["candidata", sementeNome, id,
               absolutePath(outDir / arquivo)].join("\t") & "\n"
  writeFile(outDir / "candidatos.tsv", tsv)
  writeFile(outDir / "lista-medicao.tsv", lista)
  echo "selecionadas=", selecionados.len, " out=", outDir,
       " fitnessTopo=", int(selecionados[0].fitness),
       " fitnessUltima=", int(selecionados[^1].fitness)

# ---------- analisar medicoes -----------------------------------

proc mediana(valores: seq[float]): float =
  if valores.len == 0: return 0
  var v = valores
  v.sort()
  if v.len mod 2 == 1: v[v.len div 2]
  else: (v[v.len div 2 - 1] + v[v.len div 2]) / 2

proc analisar(args: Table[string, string]) =
  # candidatos.tsv (varios, separados por virgula) + medicoes
  # (dir com tsvs do medir_distancia, ou arquivos separados)
  var cand = initTable[string, seq[string]]()
  for path in args["candidatos"].split(','):
    let linhas = readFile(path).splitLines()
    for linha in linhas[1 .. ^1]:
      if linha.strip().len == 0: continue
      let c = linha.split('\t')
      cand[c[0]] = c
  var med = initTable[string, seq[string]]()
  var arquivosMed: seq[string]
  if dirExists(args["medicoes"]):
    for kind, path in walkDir(args["medicoes"]):
      if kind == pcFile and path.endsWith(".tsv"):
        arquivosMed.add path
  else:
    arquivosMed = args["medicoes"].split(',')
  arquivosMed.sort()
  for path in arquivosMed:
    let linhas = readFile(path).splitLines()
    for linha in linhas[1 .. ^1]:
      if linha.strip().len == 0: continue
      let c = linha.split('\t')
      if c.len >= 12: med[c[2]] = c
  var saida = "id\tsemente\tgeracao\tpai\toperadores\tmudancas\t" &
    "classe\tascendencia\tskill\tdps_pad\tehp_pad\tspirit_corrigido\t" &
    "spirit_medido\tcorrecao_spirit\tpred_dps\terro_pred_pct\tarquivo\n"
  var erros: seq[float]
  var validadas, viaveis = 0
  type Linha = object
    dps: int
    texto: string
  var linhas: seq[Linha]
  for id, c in cand:
    if id notin med: continue
    let m = med[id]
    if m[8] != "true": continue
    inc validadas
    let dps = parseInt(m[9]); let ehp = parseInt(m[10])
    let spiritMedido = parseInt(m[11])
    # medicao nova traz spirit_corrigido/correcao nas colunas
    # 13/14; medicao antiga, sem correcao, vale o medido
    let spirit = if m.len > 13 and m[13].len > 0: parseInt(m[13])
                 else: spiritMedido
    let correcao = if m.len > 14 and m[14].len > 0: parseInt(m[14])
                   else: 0
    let pred = parseFloat(c[6])
    let erro = if dps > 0: abs(pred - dps.float) / dps.float * 100
               else: 0.0
    if dps > 0: erros.add erro
    if spirit >= 0: inc viaveis
    linhas.add Linha(dps: dps, texto: [id, c[1], c[2], c[3], c[4],
      c[5], m[4], m[5], m[7], $dps, $ehp, $spirit, $spiritMedido,
      $correcao, c[6],
      erro.formatFloat(ffDecimal, 1), c[10]].join("\t"))
  linhas.sort(proc(a, b: Linha): int = cmp(b.dps, a.dps))
  for l in linhas: saida.add l.texto & "\n"
  writeFile(args["out"], saida)
  echo "candidatas=", cand.len, " validadas=", validadas,
       " spirit>=0=", viaveis,
       " erroMedianoPredPct=", mediana(erros).formatFloat(ffDecimal, 1),
       " out=", args["out"]

# ---------- teste ------------------------------------------------

proc teste() =
  var n = 0
  template ok(cond: bool, nome: string) =
    inc n
    if not cond: echo "FALHOU ", nome; quit(1)
  ok(normalizarMod("+25% increased Fire Damage") ==
     "# increased Fire Damage", "normalizarMod")
  ok(valorMod("25% increased Fire Damage") > 0, "valorMod positivo")
  ok(valorMod("sem numero") == 0, "valorMod zero")
  let xml = "<PathOfBuilding2><Build className=\"Witch\" " &
    "ascendClassName=\"Blood Mage\" level=\"92\" " &
    "mainSocketGroup=\"1\"/><Tree><Spec nodes=\"1,2,3\"/></Tree>" &
    "<Skills><Skill enabled=\"true\">" &
    "<Gem nameSpec=\"Perfect Strike\" skillId=\"PerfectStrike\" " &
    "enabled=\"true\"/>" &
    "<Gem nameSpec=\"Rage III\" skillId=\"SupportRage\" " &
    "enabled=\"true\"/></Skill>" &
    "<Skill enabled=\"true\">" &
    "<Gem nameSpec=\"Herald of Blood\" skillId=\"Herald\" " &
    "enabled=\"true\"/></Skill></Skills>" &
    "<Items><Item id=\"1\">Rarity: UNIQUE\nFoo\nBar\n" &
    "+10 to maximum Life</Item>" &
    "<Slot name=\"Helmet\" itemId=\"1\"/></Items>" &
    "</PathOfBuilding2>"
  let d = parseDoador(xml, "teste")
  ok(d.classe == "Witch" and d.nivel == 92, "parse classe/nivel")
  ok(d.nos == @[1, 2, 3], "parse nos")
  ok(d.gems.len == 3, "parse gems")
  ok(d.itens.len == 1 and d.itens[0].slot == "Helmet",
     "parse item slot")
  ok(nosDoXml(xml) == @[1, 2, 3], "nosDoXml")
  ok(nosDoXml(trocarNos(xml, @[4, 5])) == @[4, 5], "trocarNos")
  var rng = initRand(7)
  let m = mutarGrupo(rng, xml)
  ok(m.mudancas == 1 and "grupo-off:2" in m.operadores,
     "mutarGrupo desliga nao principal")
  ok(mediana(@[1.0, 3.0, 2.0]) == 2.0, "mediana impar")
  ok(mediana(@[1.0, 2.0, 3.0, 4.0]) == 2.5, "mediana par")
  var arv: Arvore
  arv.adj[1] = @[2]; arv.adj[2] = @[1, 3]; arv.adj[3] = @[2, 4]
  arv.adj[4] = @[3]
  arv.stats[4] = "10% increased fire damage;"
  let fl = folhas(arv, @[1, 2, 3].toHashSet())
  ok(fl.len == 2 and 1 in fl and 3 in fl, "folhas")
  ok(fronteira(arv, @[1, 2, 3].toHashSet()) == @[4], "fronteira")
  ok(arv.pesoNo(4) > 0, "pesoNo dano")
  # camada defensiva obrigatoria
  ok(temCamadaDefensiva(
    "<Gem nameSpec=\"Ghost Dance\" enabled=\"true\"/>"),
    "temCamadaDefensiva Ghost Dance")
  ok(not temCamadaDefensiva(xml), "sem camada no xml de teste")
  let xmlDef = xml.replace(
    "<Gem nameSpec=\"Herald of Blood\" skillId=\"Herald\" " &
    "enabled=\"true\"/>",
    "<Gem nameSpec=\"Ghost Dance\" skillId=\"GhostDancePlayer\" " &
    "enabled=\"true\"/>")
  defesaObrigatoria = true
  var rngDef = initRand(11)
  var desligouDefesa = false
  for _ in 0 ..< 50:
    let md = mutarGrupo(rngDef, xmlDef)
    if md.mudancas > 0: desligouDefesa = true
  ok(not desligouDefesa,
     "mutarGrupo nunca desliga grupo defensivo obrigatorio")
  arv.stats[5] = "10% increased maximum life;"
  ok(arv.pesoNo(5) > arv.pesoNo(4),
     "pesoNo defesa maior que dano com defesa obrigatoria")
  defesaObrigatoria = false
  echo "teste evoluir_sementes: ", n, "/", n, " ok"

when isMainModule:
  if paramCount() >= 1 and paramStr(1) == "teste":
    teste(); quit(0)
  if paramCount() < 1:
    echo "uso: evoluir_sementes teste|gerar|analisar --chave=valor"
    quit(1)
  var args = initTable[string, string]()
  for i in 2 .. paramCount():
    let p = paramStr(i)
    if p.startsWith("--") and '=' in p:
      let kv = p[2 .. ^1].split('=', 1)
      args[kv[0]] = kv[1]
  case paramStr(1)
  of "gerar": gerar(args)
  of "analisar": analisar(args)
  else:
    echo "modo desconhecido: ", paramStr(1); quit(1)
