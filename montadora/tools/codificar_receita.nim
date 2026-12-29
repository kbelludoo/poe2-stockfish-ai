## Codificador de receita crua de build PoE2 (montadora, etapa 1).
## Lê XML do PoB2 e produz vetor da build completa: classe/ascendência,
## nós passivos, gems/suportes, itens por slot (raridade/base/mods).
## Determinístico: vocabulários ordenados, salvos em JSON.
## Uso: codificar_receita <saida.bin> <vocab.json> <manifesto.txt> <dir1> [dir2...]
## Cada dir é varrido por *.xml; rótulo DPS/EHP vem da linha
## "CHAMPION <nome>: ... DPS=<v> ... EHP=<v>" do busca.log da mesma pasta.
## XML sem rótulo entra com máscara 0 (declarado no manifesto), nunca chutado.
import std/[os, strutils, tables, algorithm, json, math, sequtils]

type
  ItemReceita = object
    slot, raridade, nome, base: string
    mods: seq[string]
    modValores: seq[float]  # paralelo a mods (etapa 11)
  Receita = object
    fonte, classe, ascendencia: string
    nivel: int
    nos: seq[int]
    gems: seq[string]        # nameSpec de todas as gems habilitadas
    skillPrincipal: string   # primeira gem do primeiro grupo
    itens: seq[ItemReceita]
    dps, ehp: float          # 0 = sem rótulo
    origemRotulo: string

proc attr(s, nome: string): string =
  let chave = nome & "=\""
  let i = s.find(chave)
  if i < 0: return ""
  let j = s.find('"', i + chave.len)
  if j < 0: return ""
  s[i + chave.len ..< j]

proc normalizarMod(linha: string): string =
  ## Remove números/valores para o mod virar tipo, ex "+85 to maximum Life" -> "# to maximum Life"
  result = ""
  var i = 0
  while i < linha.len:
    if linha[i] in Digits or (linha[i] in "+-" and i + 1 < linha.len and linha[i+1] in Digits):
      result.add '#'
      if linha[i] in "+-": inc i
      while i < linha.len and (linha[i] in Digits or linha[i] in ".,%"): inc i
    else:
      result.add linha[i]; inc i
  result = result.strip()

proc valorMod(linha: string): float =
  ## Etapa 11: magnitude numérica do mod, para +10% e +100% não
  ## serem iguais. Média de ln(1+|v|) dos números da linha,
  ## normalizada por ln(101) (+100 -> 1,0; +10 -> 0,52; +85 -> 0,96),
  ## sinal do primeiro número, teto 2 por ocorrência, quantizada
  ## em passos de 1/32 (compressão do dataset e paridade com a
  ## evolução, que usa a mesma função). Sem número -> 0.
  var soma = 0.0; var cnt = 0; var sinal = 1.0
  var i = 0
  while i < linha.len:
    let ehNum = linha[i] in Digits or
      (linha[i] in "+-" and i + 1 < linha.len and linha[i+1] in Digits)
    if ehNum:
      var txt = ""
      if linha[i] in "+-": txt.add linha[i]; inc i
      while i < linha.len and (linha[i] in Digits or linha[i] in ".,"):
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

proc parseReceita(xml, fonte: string): Receita =
  result.fonte = fonte
  result.classe = attr(xml, "className")
  result.ascendencia = attr(xml, "ascendClassName")
  let bi = xml.find("<Build ")
  if bi >= 0:
    try: result.nivel = parseInt(attr(xml[bi ..< min(xml.len, bi + 300)], "level"))
    except ValueError: result.nivel = 0
  # nós passivos do Spec ativo
  let ni = xml.find("nodes=\"")
  if ni >= 0:
    let fim = xml.find('"', ni + 7)
    for tok in xml[ni + 7 ..< fim].split(','):
      let t = tok.strip()
      if t.len > 0:
        try: result.nos.add parseInt(t)
        except ValueError: discard
  # gems
  var pos = 0
  while true:
    let gi = xml.find("<Gem ", pos)
    if gi < 0: break
    let fim = xml.find("/>", gi)
    if fim < 0: break
    let tag = xml[gi ..< fim]
    if attr(tag, "enabled") != "false":
      let nome = attr(tag, "nameSpec")
      if nome.len > 0:
        if result.skillPrincipal.len == 0: result.skillPrincipal = nome
        result.gems.add nome
    pos = fim + 2
  # itens: <Item id="N"> texto </Item> + <Slot name=".." itemId="N"/>
  var itensPorId = initTable[string, ItemReceita]()
  pos = 0
  while true:
    let ii = xml.find("<Item id=\"", pos)
    if ii < 0: break
    let fimTag = xml.find('>', ii)
    let fim = xml.find("</Item>", ii)
    if fimTag < 0 or fim < 0: break
    let id = attr(xml[ii ..< fimTag], "id")
    var linhas: seq[string]
    for l in xml[fimTag + 1 ..< fim].splitLines():
      let t = l.strip()
      if t.len > 0: linhas.add t
    var item = ItemReceita()
    var idx = 0
    for l in linhas:
      if l.startsWith("Rarity:"):
        item.raridade = l[7 .. ^1].strip().toUpperAscii()
        idx = linhas.find(l) + 1
        break
    if idx < linhas.len: item.nome = linhas[idx]; inc idx
    if idx < linhas.len and linhas[idx] != "--": item.base = linhas[idx]; inc idx
    for l in linhas[idx .. ^1]:
      if l == "--" or l.startsWith("Sockets:") or l.startsWith("LevelReq:") or
         l.startsWith("Implicits:") or l.startsWith("Item Level:") or
         l.startsWith("Quality:") or l.startsWith("Corrupted") or
         l.startsWith("League:") or l.startsWith("Source:") or
         l.startsWith("Crafted:") or l.startsWith("Prefix:") or
         l.startsWith("Suffix:") or l.startsWith("Radius:") or
         l.startsWith("Limited to:") or l.startsWith("Requirements:") or
         l.startsWith("Level:") or l.startsWith("Str:") or l.startsWith("Dex:") or
         l.startsWith("Int:") or l.startsWith("Has Alt Variant") or
         l.startsWith("Selected Variant") or l.startsWith("Variant:") or
         l.startsWith("Armour:") or l.startsWith("Evasion:") or
         l.startsWith("Energy Shield:") or l.startsWith("Ward:") or
         l.startsWith("Block:") or l.startsWith("Physical Damage:") or
         l.startsWith("Elemental Damage:") or l.startsWith("Chaos Damage:") or
         l.startsWith("Critical Hit Chance:") or l.startsWith("Attacks per Second:") or
         l.startsWith("Weapon Range:") or l.startsWith("Charm Slots:") or
         l.startsWith("Flask") or l.startsWith("Lasts") or l.startsWith("Consumes") or
         l.startsWith("Currently has") or l.startsWith("Recovers") or
         l.startsWith("Grants") or l.startsWith("Requires") or
         l.startsWith("Note:") or l.startsWith("Unique ID:"):
        continue
      let m = normalizarMod(l)
      if m.len > 2:
        item.mods.add m
        item.modValores.add valorMod(l)
    itensPorId[id] = item
    pos = fim + 7
  pos = 0
  while true:
    let si = xml.find("<Slot ", pos)
    if si < 0: break
    let fim = xml.find("/>", si)
    if fim < 0: break
    let tag = xml[si ..< fim]
    let id = attr(tag, "itemId")
    if id in itensPorId:
      var item = itensPorId[id]
      item.slot = attr(tag, "name")
      result.itens.add item
    pos = fim + 2

proc rotulosDoLog(dir: string): Table[string, tuple[dps, ehp: float]] =
  result = initTable[string, tuple[dps, ehp: float]]()
  # rotulos-pob.txt (etapa 4): linhas VALIDACAO do validar_build_pob
  let rp = dir / "rotulos-pob.txt"
  if fileExists(rp):
    for linha in readFile(rp).splitLines():
      if not linha.startsWith("VALIDACAO arquivo="): continue
      if " ok=true" notin linha: continue
      let nome = linha.split("arquivo=")[1].split(' ')[0].changeFileExt("")
      var dps, ehp = 0.0
      for campo in ["dps=", "ehp="]:
        let i = linha.find(campo)
        if i >= 0:
          var j = i + campo.len; var num = ""
          while j < linha.len and (linha[j] in Digits or linha[j] == '.'):
            num.add linha[j]; inc j
          try:
            if campo == "dps=": dps = parseFloat(num) else: ehp = parseFloat(num)
          except ValueError: discard
      if dps > 0: result[nome] = (dps, ehp)
  let log = dir / "busca.log"
  if not fileExists(log): return
  for linha in readFile(log).splitLines():
    if not linha.startsWith("CHAMPION "): continue
    let resto = linha[9 .. ^1]
    let dois = resto.find(':')
    if dois < 0: continue
    let nome = resto[0 ..< dois].strip()
    var dps, ehp = 0.0
    for campo in ["DPS=", "EHP="]:
      let i = linha.find(campo)
      if i >= 0:
        var j = i + campo.len
        var num = ""
        while j < linha.len and (linha[j] in Digits or linha[j] == '.'):
          num.add linha[j]; inc j
        try:
          if campo == "DPS=": dps = parseFloat(num) else: ehp = parseFloat(num)
        except ValueError: discard
    if dps > 0: result[nome] = (dps, ehp)

when isMainModule:
  if paramCount() < 4:
    echo "uso: codificar_receita <saida.bin> <vocab.json> <manifesto.txt> <dir1> [dir2...]"
    quit(1)
  let saidaBin = paramStr(1); let saidaVocab = paramStr(2); let manifesto = paramStr(3)
  var receitas: seq[Receita]
  var semRotulo = 0
  for a in 4 .. paramCount():
    let dir = paramStr(a)
    let rotulos = rotulosDoLog(dir)
    var xmls: seq[string]
    for f in walkFiles(dir / "*.xml"): xmls.add f
    xmls.sort()
    for f in xmls:
      var r = parseReceita(readFile(f), f)
      let nome = f.extractFilename().changeFileExt("")
      if nome in rotulos:
        r.dps = rotulos[nome].dps; r.ehp = rotulos[nome].ehp
        r.origemRotulo = if fileExists(dir / "rotulos-pob.txt"):
          "PoB headless em " & (dir / "rotulos-pob.txt")
        else: "CHAMPION em " & (dir / "busca.log")
      else:
        inc semRotulo
        r.origemRotulo = "sem rotulo"
      receitas.add r
  # vocabulários determinísticos (ordenados)
  var classes, ascendencias, gems, bases, mods, slots: seq[string]
  var nosSet: seq[int]
  for r in receitas:
    if r.classe notin classes: classes.add r.classe
    if r.ascendencia notin ascendencias: ascendencias.add r.ascendencia
    for g in r.gems:
      if g notin gems: gems.add g
    for n in r.nos:
      if n notin nosSet: nosSet.add n
    for it in r.itens:
      if it.slot notin slots: slots.add it.slot
      if it.base.len > 0 and it.base notin bases: bases.add it.base
      for m in it.mods:
        if m notin mods: mods.add m
  classes.sort(); ascendencias.sort(); gems.sort(); bases.sort(); mods.sort(); slots.sort()
  nosSet.sort()
  let raridades = @["NORMAL", "MAGIC", "RARE", "UNIQUE", "RELIC"]
  # layout do vetor
  let offClasse = 0
  let offAsc = offClasse + classes.len
  let offNivel = offAsc + ascendencias.len
  let offNos = offNivel + 1
  let offGems = offNos + nosSet.len
  let offSkill = offGems + gems.len
  let offSlots = offSkill + gems.len          # slot x raridade
  let offBases = offSlots + slots.len * raridades.len
  let offMods = offBases + bases.len
  let offModsValor = offMods + mods.len  # etapa 11: magnitude por tipo
  let dim = offModsValor + mods.len
  echo "receitas=", receitas.len, " rotuladas=", receitas.len - semRotulo,
       " sem_rotulo=", semRotulo, " dim=", dim
  echo "classes=", classes.len, " ascendencias=", ascendencias.len,
       " nos=", nosSet.len, " gems=", gems.len, " slots=", slots.len,
       " bases=", bases.len, " mods=", mods.len
  # codifica
  var xs: seq[seq[float32]]
  for r in receitas:
    var x = newSeq[float32](dim)
    let ci = classes.find(r.classe); if ci >= 0: x[offClasse + ci] = 1
    let ai = ascendencias.find(r.ascendencia); if ai >= 0: x[offAsc + ai] = 1
    x[offNivel] = float32(r.nivel) / 100.0'f32
    for n in r.nos:
      let i = nosSet.binarySearch(n); if i >= 0: x[offNos + i] = 1
    for g in r.gems:
      let i = gems.binarySearch(g); if i >= 0: x[offGems + i] = 1
    let si = gems.binarySearch(r.skillPrincipal)
    if si >= 0: x[offSkill + si] = 1
    for it in r.itens:
      let sli = slots.find(it.slot)
      let ri = raridades.find(it.raridade)
      if sli >= 0 and ri >= 0: x[offSlots + sli * raridades.len + ri] = 1
      let bi = bases.binarySearch(it.base)
      if bi >= 0: x[offBases + bi] = 1
      for k, m in it.mods:
        let mi = mods.binarySearch(m)
        if mi >= 0:
          x[offMods + mi] = 1
          # soma das magnitudes de todas as ocorrências do tipo
          x[offModsValor + mi] += float32(it.modValores[k])
    xs.add x
  # holdout determinístico: embaralha índices com LCG seed fixa, 15%
  var ordem = toSeq(0 ..< receitas.len)
  var estado = 20261228'u64
  for i in countdown(ordem.len - 1, 1):
    estado = estado * 6364136223846793005'u64 + 1442695040888963407'u64
    let j = int((estado shr 33) mod uint64(i + 1))
    swap(ordem[i], ordem[j])
  var holdout = newSeq[uint8](receitas.len)
  let grupoHold = getEnv("HOLDOUT_GRUPO")
  var nHold = 0
  if grupoHold.len > 0:
    # holdout por grupo: toda receita cuja fonte contém o trecho
    for i, r in receitas:
      if grupoHold in r.fonte: holdout[i] = 1; inc nHold
    echo "holdout_grupo=", grupoHold, " n=", nHold
  else:
    nHold = max(1, receitas.len * 15 div 100)
    for k in 0 ..< nHold: holdout[ordem[k]] = 1
  # binário RECIPE1: magic, u32 versao, i32 n, i32 dim, i32 nHoldout,
  # x float32[n*dim], y float32[n*2] (log1p dps, log1p ehp), mask float32[n*2], holdout uint8[n]
  var buf = "RECIPE1"
  proc addI32(b: var string, v: int32) =
    var tmp: array[4, byte]; copyMem(addr tmp, unsafeAddr v, 4)
    for c in tmp: b.add char(c)
  proc addF32(b: var string, v: float32) =
    var tmp: array[4, byte]; copyMem(addr tmp, unsafeAddr v, 4)
    for c in tmp: b.add char(c)
  buf.addI32(1); buf.addI32(int32(receitas.len)); buf.addI32(int32(dim)); buf.addI32(int32(nHold))
  for x in xs:
    for v in x: buf.addF32(v)
  for r in receitas:
    buf.addF32(float32(ln(1.0 + r.dps))); buf.addF32(float32(ln(1.0 + r.ehp)))
  for r in receitas:
    buf.addF32(if r.dps > 0: 1.0'f32 else: 0.0'f32)
    buf.addF32(if r.ehp > 0: 1.0'f32 else: 0.0'f32)
  for h in holdout: buf.add char(h)
  writeFile(saidaBin, buf)
  let vocab = %*{
    "classes": classes, "ascendencias": ascendencias, "nos": nosSet,
    "gems": gems, "slots": slots, "raridades": raridades,
    "bases": bases, "mods": mods, "dim": dim, "n": receitas.len,
    "nHoldout": nHold, "rotuladas": receitas.len - semRotulo,
    "layout": {"classe": offClasse, "ascendencia": offAsc, "nivel": offNivel,
               "nos": offNos, "gems": offGems, "skillPrincipal": offSkill,
               "slotRaridade": offSlots, "bases": offBases, "mods": offMods,
               "modsValor": offModsValor},
    "modValor": "soma por tipo de sinal*min(2, media ln(1+|v|)/ln(101)), passo 1/32"}
  writeFile(saidaVocab, vocab.pretty())
  var man = ""
  for i, r in receitas:
    man.add r.fonte & "\t" & r.classe & "/" & r.ascendencia & "\t" &
            r.skillPrincipal & "\tnos=" & $r.nos.len & "\tgems=" & $r.gems.len &
            "\titens=" & $r.itens.len & "\tDPS=" & $r.dps & "\tEHP=" & $r.ehp &
            "\t" & r.origemRotulo & "\tholdout=" & $holdout[i] & "\n"
  writeFile(manifesto, man)
  echo "escrito: ", saidaBin, " (", buf.len, " bytes), ", saidaVocab, ", ", manifesto
