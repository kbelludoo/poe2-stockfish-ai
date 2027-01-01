## Montadora etapa 13: copia da etapa 12 (MAP-Elites
## itens-primeiro + mutacao de nos/gems, modsValor, dim 2405)
## com UM ajuste mirado no tank, declarado:
##   piso de DPS do perfil tank: 30.000 -> 20.000
##   (flag --piso-dps-tank, default 20000; --piso-dps-tank=30000
##   reproduz a etapa 12).
## Diagnostico (arquivo.tsv + rotulos-pob.txt etapas 11/12):
## o recorde tank caiu 40.369 -> 35.902 (ctrl) / 33.541 (rank),
## mas a mediana EHP real da faixa 3 SUBIU (15.882 -> 18.476) e
## o erro de EHP da faixa 3 melhorou (abs. mediano 12,9% ->
## 7,0% ctrl): nao e degradacao sistematica nem erro de
## previsao, e cauda (2o lugar etapa 11: 26.647, recorde 51%
## acima) + piso amarrando: campeas tank faixa 3 tem DPS
## previsto minimo colado no piso (30.047 etapa 11; 29.731
## etapa 12 ctrl) e 0/94 (etapa 11) / 2/91 (etapa 12 ctrl)
## campeas tank abaixo de 30k previsto -- candidato de EHP
## extremo com DPS previsto 20-30k pagava 2*ln(30k/DPS) de
## penalidade (~0,36 em logE a 25k, ~30% de EHP equivalente) e
## nao competia. O proprio recorde tinha DPS real 24.688.
## Baixar o piso so no tank deixa a cauda de EHP competir;
## formulas dps/facil intactas (teto de DPS nao muda de
## mecanismo; efeito indireto possivel via pais/cota, vigiar
## rejeicoesCota e celulasAncora no resumo).
##
## Individuo = conjunto de itens + ancora (como antes) + genes de
## edicao: nosAdd/nosRemove (ids absolutos da arvore 1_0) e
## gemTrocas (posicao do suporte no grupo principal -> suporte
## novo). O fenotipo em cada esqueleto aplica as edicoes em ordem
## com legalidade local: adicao so entra se adjacente ao conjunto
## atual (fronteira), remocao so sai se folha (grau <=1 no
## conjunto, nao desconecta ninguem), troca 1-por-1 mantem o
## orcamento de pontos do esqueleto, no de ascendencia alheia e
## ignorado. Adicoes restritas a nos do vocabulario (a julgadora
## precisa enxergar o no para precificar; fronteira fora do vocab
## e invisivel a ela). Suporte novo so entra se ja foi visto com
## a mesma skill principal em algum doador (compatibilidade
## provada no dataset) e esta no vocabulario.
## Ressalva medida: esqueletos do dataset ja vem com componentes
## desconexos da arvore (transplantes da geracao diversa); a
## mutacao nao piora a conexidade, mas nao conserta a herdada -
## o relatorio conta os componentes de cada campea.
##
## Base: etapa 8, itens 2+3 do estudo: MAP-Elites + pessimismo
## calibrado, sobre a evolucao itens-primeiro da etapa 6.
##
## Julgadora: a da etapa 6 (pesos v4, dim 1644, ensemble de 5
## redes). Nao ha relatorio/pesos de etapa 7 neste workspace; o
## dataset v5 existe mas sem pesos treinados nele, entao a
## julgadora continua cega as ascendencias semeadas (sem feature
## no vocab v4) - declarado, nao escondido.
##
## Desenho (diferenca para a etapa 6):
## - Em vez de 30 populacoes isoladas (10 ancoras x 3 perfis) com
##   fitness = media geometrica entre 9 esqueletos, ha UM arquivo
##   MAP-Elites (Mouret & Clune 2015) de celulas
##     grupo classe/ascendencia (21) x perfil (tank/dps/facil)
##     x faixa de EHP previsto (4: <7k, 7-10k, 10-14k, >=14k;
##     faixas fixadas dos quantis do EHP previsto nas 630
##     validacoes da etapa 6: p25=8881 p50=9959 p75=14935)
##   = 252 celulas. Cada celula guarda UMA campea: o conjunto de
##   itens (itens-primeiro, ancora forcada no slot dela) com a
##   maior qualidade NAQUELE esqueleto/perfil/faixa.
## - O individuo continua sendo so o conjunto de itens nos 12
##   slots canonicos + ancora (a ancora vira gene: 10 ancoras da
##   etapa 5/6, herdada do pai A no cruzamento). Sem classe,
##   passivas ou gems no individuo.
## - Cada conjunto candidato e julgado nos 21 esqueletos de grupo
##   (melhor doador de cada grupo, mesmo criterio do transplante
##   da etapa 6; semeada = clone sem nos de ascendencia) e tenta
##   entrar nas 63 celulas (21 grupos x 3 perfis) da faixa de EHP
##   prevista dele em cada esqueleto. A classe nao e propriedade
##   do conjunto, e contexto de avaliacao: o mesmo conjunto pode
##   ser campeao de varias celulas, e a qualidade que decide a
##   substituicao e sempre dentro da celula.
## - Pais sorteados uniformemente do arquivo inteiro (celulas
##   preenchidas), nao por fitness: diversidade vira estrutura e
##   o bairro cego de um grupo so ocupa as celulas dele, sem
##   sequestrar a populacao (era o optimizer's curse global).
##   5% de imigrantes aleatorios (doador + ancora + mutacao
##   forte) para nao fechar o arquivo cedo demais.
## - Qualidade por perfil = a da etapa 6, mas por esqueleto (nao
##   media geometrica) e com pessimismo calibrado:
##     logD' = mediaLogD - kDps * desvioD
##     logE' = mediaLogE - kEhp * desvioE
##   k vem de --calibracao (calibrar_pessimismo.nim sobre as 630
##   validacoes da etapa 6): kDps=0,0 e kEhp=1,5. O desvio de DPS
##   sinaliza bairro cego ENTRE grupos (faixa Q4 de desvio: erro
##   mediano +2741%), mas DENTRO do grupo penalizar desvio piora
##   o ranking (Spearman 0,224 em k=0 -> 0,075 em k=1,5, robusto
##   em subgrupos e split-half); quem isola o bairro cego aqui e
##   o arquivo, nao o k. Para EHP o pessimismo ajuda dentro do
##   grupo (0,369 -> 0,405 em k=1,5).
##     dps:   logD' - 2*max(0, ln(8001)-logE') + 0,02*sinergia
##     tank:  logE' - 2*max(0, ln(1+pisoDpsTank)-logD')
##            + 0,01*sinergia   (etapa13: pisoDpsTank=20000)
##     facil: 0,5*(logD'+logE') - pisos DPS 20k/EHP 6k
##            - 0,08*mods condicionais + 0,01*sinergia
##   (sinergia/condicionais como na etapa 6, teto 20 na sinergia)
## - Restricao dura de compatibilidade (evidencia etapa 6, nao
##   chute da julgadora): ancora Weapon 1 nao entra em celula de
##   grupo cuja skill principal e de ataque e exige outro tipo
##   de arma (Oil Barrage/Maul=talisma, Lightning Arrow=arco,
##   Ice Strike=quarterstaff, Sunder=maca, Explosive
##   Grenade=besta). Sem isso a Ancestral Arbalest (besta) ocupa
##   celulas Warrior com DPS previsto ~392 mil e real 0, como nos
##   9 transplantes zerados da etapa 6. Skill de magia com besta
##   nao zerou no PoB (etapa 6) e continua permitida; Bloodbarrier
##   (Weapon 2) validou em todos os grupos e continua permitida.
##
## Saida: plano.txt, arquivo.tsv (1 linha por celula preenchida),
## xmls/celula-*.xml (campea transplantada no esqueleto do grupo,
## pronta para validar no PoB), evolucao.log, resumo.tsv.
##
## Uso: montadora_map_elites --manifesto= --vocab= --pesos=
##      --ancoras=ancoras.json --tree=tree.json --out=dir
##      --calibracao=calibracao-pessimismo.json
##      [--total=40000] [--inicial=1000] [--lote=100] [--seed=1]
## total = conjuntos julgados (cada um = 21 julgamentos de
## esqueleto). Lote pequeno: maquina fraca, memoria curta.
import std/[os, strutils, tables, algorithm, json, math, random, times, sequtils, sets]
import torchnim
import ../../src/mini_ia_loop  # mini IA: observações técnicas por lote

var manifesto, vocabPath, pesosPath, outDir = ""
var seed = 1; var ehpMin = 8000.0
var totalConjuntos = 40000; var inicial = 1000; var lote = 100
var calibracaoPath = ""
var cotaAncora = 0  # etapa 9: max. celulas por ancora (0 = sem cota)
var kDps = 0.0; var kEhp = 1.5  # sobrescritos por --calibracao/--k-*
var ancoraNome, ancoraSlot, ancoraArquivo, ancorasJson, treePath = ""
var suportesPath = ""
var penEdicao = 0.0  # etapa10 rodada2: pessimismo por gene de edicao
var maxEdicoes = 32
var pisoDpsTank = 20000.0  # etapa13: era 30000 fixo (ver cabecalho)
var grafo = false  # etapa16: difusao 2 saltos na fatia de nos
for a in commandLineParams():
  let kv = a.split('=', 1)
  if kv.len == 2:
    case kv[0]
    of "--manifesto": manifesto = kv[1]
    of "--vocab": vocabPath = kv[1]
    of "--pesos": pesosPath = kv[1]
    of "--out": outDir = kv[1]
    of "--total": totalConjuntos = parseInt(kv[1])
    of "--inicial": inicial = parseInt(kv[1])
    of "--lote": lote = parseInt(kv[1])
    of "--seed": seed = parseInt(kv[1])
    of "--ehp-min": ehpMin = parseFloat(kv[1])
    of "--calibracao": calibracaoPath = kv[1]
    of "--cota-ancora": cotaAncora = parseInt(kv[1])
    of "--k-dps": kDps = parseFloat(kv[1])
    of "--k-ehp": kEhp = parseFloat(kv[1])
    of "--ancora-nome": ancoraNome = kv[1]
    of "--ancora-slot": ancoraSlot = kv[1]
    of "--ancora-arquivo": ancoraArquivo = kv[1]
    of "--ancoras": ancorasJson = kv[1]
    of "--tree": treePath = kv[1]
    of "--suportes": suportesPath = kv[1]
    of "--pen-edicao": penEdicao = parseFloat(kv[1])
    of "--max-edicoes": maxEdicoes = parseInt(kv[1])
    of "--piso-dps-tank": pisoDpsTank = parseFloat(kv[1])
    of "--grafo": grafo = kv[1] == "1"
    else: discard
if manifesto.len == 0 or vocabPath.len == 0 or pesosPath.len == 0 or outDir.len == 0 or
   (ancorasJson.len == 0 and ancoraArquivo.len == 0):
  echo "uso: montadora_map_elites --manifesto= --vocab= --pesos= --out= ",
       "--ancoras=ancoras.json --tree=tree.json ",
       "--calibracao=calibracao-pessimismo.json [--total] [--inicial] [--lote]"
  quit(1)
if calibracaoPath.len > 0:
  let cal = parseJson(readFile(calibracaoPath))
  kDps = cal["dps"]["k"].getFloat()
  kEhp = cal["ehp"]["k"].getFloat()
  echo "calibracao lida de ", calibracaoPath, ": kDps=", kDps, " kEhp=", kEhp
else:
  echo "AVISO sem --calibracao: kDps=", kDps, " kEhp=", kEhp,
       " (padrao da calibracao etapa8, declarado)"
createDir(outDir)
var rng = initRand(seed)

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
    if linha[i] in Digits or (linha[i] in "+-" and i + 1 < linha.len and linha[i+1] in Digits):
      result.add '#'
      if linha[i] in "+-": inc i
      while i < linha.len and (linha[i] in Digits or linha[i] in ".,%"): inc i
    else:
      result.add linha[i]; inc i
  result = result.strip()

proc valorMod(linha: string): float =
  ## Etapa 11: mesma funcao do codificador de receita.
  ## Media de ln(1+|v|) dos numeros, /ln(101), sinal do primeiro,
  ## teto 2, passo 1/32. Sem numero -> 0.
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

type
  ItemR = object
    slot, raridade, base: string
    mods: seq[string]
    modValores: seq[float]  # etapa11: paralelo a mods
    raw: string        # bloco <Item ...>...</Item> do doador
  Doador = object
    fonte, classe, ascendencia, skill: string
    nivel: int
    nos: seq[int]
    gems: seq[string]
    gemTags: seq[string]
    suporteFlatIdx: seq[int]  # indices em gems dos suportes do grupo principal
    itens: seq[ItemR]
    dps, ehp: float
    xml: string
  Individuo = object
    base: int          # doador de origem do conjunto
    ancoraPos: int     # indice em ancoras (gene; forcada no slot)
    itemIdx: seq[int]  # 12 slots canonicos: indice em itemPool
    nosAdd: seq[int]       # etapa10: nos a adicionar (fronteira)
    nosRemove: seq[int]    # etapa10: nos a remover (folhas)
    gemTrocas: seq[tuple[pos: int, nome: string]]  # etapa10: suportes

proc parseDoador(xml, fonte: string): Doador =
  result.fonte = fonte; result.xml = xml
  result.classe = attr(xml, "className")
  result.ascendencia = attr(xml, "ascendClassName")
  let bi = xml.find("<Build ")
  if bi >= 0:
    try: result.nivel = parseInt(attr(xml[bi ..< min(xml.len, bi + 300)], "level"))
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
        result.gemTags.add tag
    pos = fim + 2
  block:
    # suportes do grupo principal = gems apos a primeira do
    # primeiro <Skill>; indice plano em result.gems
    let si0 = xml.find("<Skill ")
    if si0 >= 0:
      let fimSkill = xml.find("</Skill>", si0)
      var p2 = si0
      var primeira = true
      while true:
        let gi = xml.find("<Gem ", p2)
        if gi < 0 or (fimSkill >= 0 and gi > fimSkill): break
        let fim = xml.find("/>", gi)
        if fim < 0: break
        let tag = xml[gi ..< fim + 2]
        if attr(tag, "enabled") != "false":
          let nome = attr(tag, "nameSpec")
          if nome.len > 0:
            if primeira:
              primeira = false
            elif attr(tag, "skillId").startsWith("Support"):
              let idxFlat = result.gems.find(nome)
              if idxFlat >= 0 and idxFlat notin result.suporteFlatIdx:
                result.suporteFlatIdx.add idxFlat
        p2 = fim + 2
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
    if idx < linhas.len: inc idx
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

# --- doadores do manifesto ---
# Caminhos relativos do manifesto v4 (ex. montadora-etapa5/ancora0/...)
# resolvem em relação à pasta do manifesto e à pasta-mãe dela
# (kaggle-input/ -> colab/), nunca dependem do cwd de quem chama.
proc resolverFonte(fonte: string): string =
  if fileExists(fonte): return fonte
  let dirManifesto = manifesto.parentDir()
  for cand in [dirManifesto / fonte, dirManifesto / ".." / fonte]:
    if fileExists(cand): return cand
  ""

var doadores: seq[Doador]
var fontesPuladas = 0
for linha in readFile(manifesto).splitLines():
  if linha.len == 0: continue
  let campos = linha.split('\t')
  let fonte = resolverFonte(campos[0])
  if fonte.len == 0:
    inc fontesPuladas
    continue
  var d = parseDoador(readFile(fonte), fonte)
  for c in campos:
    if c.startsWith("DPS="):
      try: d.dps = parseFloat(c[4 .. ^1]) except ValueError: discard
    if c.startsWith("EHP="):
      try: d.ehp = parseFloat(c[4 .. ^1]) except ValueError: discard
  if d.nos.len > 0 and d.gems.len > 0: doadores.add d
echo "doadores=", doadores.len, " fontesPuladas=", fontesPuladas
doAssert doadores.len > 0
# classes presentes nos doadores (a cota é por classe/ascendência)
var classesPresentes: seq[string]
var doadoresPorClasse = initTable[string, seq[int]]()
for di, d in doadores:
  if d.classe notin doadoresPorClasse:
    classesPresentes.add d.classe
  doadoresPorClasse.mgetOrPut(d.classe, @[]).add di
classesPresentes.sort()
for classe in classesPresentes:
  echo "classe ", classe, " doadores=", doadoresPorClasse[classe].len

# --- catálogo classe/ascendência da árvore + semeadura ---
# Grupo de cota = (classe, ascendência). Presente: tem receita no
# dataset. Semeada: sem receita, mas a classe tem esqueleto ->
# clona os melhores doadores da classe trocando a ascendência.
# Fora: classe sem nenhum esqueleto -> sem de onde semear.
type Grupo = object
  classe, ascendencia: string
  semeada: bool
  origem: string        # declaração: receita ou semeadura de quem
  doadores: seq[int]    # índices em doadores (inclui clones)
var grupos: seq[Grupo]
var cobertura: seq[string]  # linhas cobertas/semeadas/fora p/ resumo
var noAscendencia = initTable[int, string]()  # nó -> ascendência dona
var adjacencia = initTable[int, seq[int]]()   # etapa10: arvore 1_0
var inicioClasse = initTable[string, int]()
var inicioAsc = initTable[string, int]()
if treePath.len > 0:
  let arvore = parseJson(readFile(treePath))
  for idStr, no in arvore["nodes"]:
    let id = parseInt(idStr)
    if no.hasKey("ascendancyName"):
      noAscendencia[id] = no["ascendancyName"].getStr()
    if no.hasKey("isAscendancyStart"):
      inicioAsc[no["ascendancyName"].getStr()] = id
    if no.hasKey("classesStart"):
      for c in no["classesStart"]:
        inicioClasse[c.getStr()] = id
    for conn in no["connections"]:
      let outro = conn["id"].getInt()
      if outro notin adjacencia.getOrDefault(id):
        adjacencia.mgetOrPut(id, @[]).add outro
      if id notin adjacencia.getOrDefault(outro):
        adjacencia.mgetOrPut(outro, @[]).add id
  var presentes = initHashSet[string]()
  for d in doadores: presentes.incl d.classe & "/" & d.ascendencia
  for classeJson in arvore["classes"]:
    let classe = classeJson["name"].getStr()
    var ascIdx = 0
    for ascJson in classeJson["ascendancies"]:
      inc ascIdx
      let asc = ascJson["name"].getStr()
      let chave = classe & "/" & asc
      if chave in presentes:
        var g = Grupo(classe: classe, ascendencia: asc,
                      origem: "receita no dataset")
        for di, d in doadores:
          if d.classe == classe and d.ascendencia == asc:
            g.doadores.add di
        grupos.add g
        cobertura.add "COBERTA\t" & chave & "\tdoadores=" & $g.doadores.len
      elif classe in doadoresPorClasse:
        # esqueleto mais próximo = melhores DPS rotulados da classe
        var cands = doadoresPorClasse[classe]
        cands.sort(proc(a, b: int): int = cmp(doadores[b].dps, doadores[a].dps))
        var g = Grupo(classe: classe, ascendencia: asc, semeada: true)
        var fontes: seq[string]
        var removidosTotal = 0
        for di in cands[0 ..< min(5, cands.len)]:
          var clone = doadores[di]
          var nosNovos: seq[int]
          var removidos = 0
          for n in clone.nos:
            if noAscendencia.getOrDefault(n).len > 0 and
               noAscendencia[n] != asc:
              inc removidos
            else:
              nosNovos.add n
          removidosTotal += removidos
          clone.nos = nosNovos
          clone.ascendencia = asc
          clone.dps = 0; clone.ehp = 0  # rótulo não herda: PoB rotula
          clone.fonte = doadores[di].fonte & "#semeada:" & asc
          clone.xml = clone.xml.replace(
            "ascendClassName=\"" & doadores[di].ascendencia & "\"",
            "ascendClassName=\"" & asc & "\"")
          # ascendClassId = posição 1-based na lista da árvore 1_0
          let si = clone.xml.find("ascendClassId=\"")
          if si >= 0:
            let fim = clone.xml.find('"', si + 15)
            clone.xml = clone.xml[0 ..< si + 15] & $ascIdx &
                        clone.xml[fim .. ^1]
          # nós no XML acompanham os nós sem a ascendência antiga
          let ni = clone.xml.find("nodes=\"")
          if ni >= 0:
            let fim = clone.xml.find('"', ni + 7)
            clone.xml = clone.xml[0 ..< ni + 7] &
                        nosNovos.mapIt($it).join(",") & clone.xml[fim .. ^1]
          fontes.add doadores[di].fonte.extractFilename() &
                     "(" & doadores[di].ascendencia & ")"
          g.doadores.add doadores.len
          doadores.add clone
        g.origem = "SEMEADA de " & fontes.join(",") &
                   " nosAscAntigaRemovidos=" & $removidosTotal
        grupos.add g
        cobertura.add "SEMEADA\t" & chave & "\t" & g.origem
      else:
        cobertura.add "FORA\t" & chave &
          "\tclasse sem esqueleto/receita no dataset: sem de onde semear"
else:
  echo "AVISO: sem --tree, só ascendências presentes no dataset; ",
       "nenhuma semeadura"
  var vistos = initHashSet[string]()
  for di, d in doadores:
    let chave = d.classe & "/" & d.ascendencia
    if chave notin vistos:
      vistos.incl chave
      grupos.add Grupo(classe: d.classe, ascendencia: d.ascendencia,
                       origem: "receita no dataset")
      cobertura.add "COBERTA\t" & chave
  for g in grupos.mitems:
    for di, d in doadores:
      if d.classe == g.classe and d.ascendencia == g.ascendencia:
        g.doadores.add di
for linha in cobertura: echo linha
echo "grupos=", grupos.len, " doadoresComClones=", doadores.len
# itens-primeiro: slots canonicos do conjunto e esqueletos
# representativos (melhor doador de cada ascendencia coberta)
let slotsCanon = @["Helmet", "Body Armour", "Gloves", "Boots",
  "Amulet", "Ring 1", "Ring 2", "Belt", "Flask 1", "Flask 2",
  "Charm 1", "Charm 2"]
var esqueletosRep: seq[int]
for g in grupos:
  if not g.semeada and g.doadores.len > 0:
    var melhor = g.doadores[0]
    for di in g.doadores:
      if doadores[di].dps > doadores[melhor].dps: melhor = di
    esqueletosRep.add melhor
    echo "esqueletoRep ", g.classe, "/", g.ascendencia, " ",
         doadores[melhor].skill, " dpsRotulo=", int(doadores[melhor].dps)
var perfilAtual = "dps"

# pools de genes
type GemGene = object
  nome, tag: string
var gemPool: seq[GemGene]
var gemPoolIdx = initTable[string, int]()
var itemPool: seq[ItemR]
var itensPorSlot = initTable[string, seq[int]]()
var nosPorClasse = initTable[string, seq[int]]()
for d in doadores:
  for i, g in d.gems:
    if g notin gemPoolIdx:
      gemPoolIdx[g] = gemPool.len
      gemPool.add GemGene(nome: g, tag: d.gemTags[i])
  for it in d.itens:
    itensPorSlot.mgetOrPut(it.slot, @[]).add itemPool.len
    itemPool.add it
  let chave = d.classe & "/" & d.ascendencia
  for n in d.nos:
    if n notin nosPorClasse.getOrDefault(chave):
      nosPorClasse.mgetOrPut(chave, @[]).add n
echo "gemPool=", gemPool.len, " itemPool=", itemPool.len
# --- âncoras: item único forçado no slot, sinergia fecha em volta ---
type Ancora = object
  nome, slot, base: string
  itemIdx: int
  chaves: seq[string]
var ancoras: seq[Ancora]
# globais da âncora do combo em evolução (mutar/cruzar/avaliar usam)
var ancoraIdx = -1
var ancoraSlotAtual = ""
var ancoraChaves: seq[string]

proc carregarAncora(nome, slot, arquivo: string): Ancora =
  let texto = readFile(arquivo)
  var item = ItemR(slot: slot, raridade: "UNIQUE")
  var linhas: seq[string]
  for l in texto.splitLines():
    let t = l.strip()
    if t.len > 0: linhas.add t
  if linhas.len > 1: item.base = linhas[1]
  for l in linhas[2 .. ^1]:
    if l.startsWith("Source:") or l.startsWith("League:") or
       l.startsWith("Variant") or l.startsWith("Has Alt") or
       l.startsWith("Selected") or l.startsWith("Sockets:") or
       l.startsWith("Implicits:"): continue
    var limpa = l
    while limpa.startsWith("{"):
      let f = limpa.find('}')
      if f < 0: break
      limpa = limpa[f + 1 .. ^1]
    let m = normalizarMod(limpa)
    if m.len > 2:
      item.mods.add m
      item.modValores.add valorMod(limpa)
    for chave in ["when", "trigger", "gain", "chance", "block", "hit",
                  "kill", "crit", "damage taken", "life", "spirit",
                  "charge", "explode", "freeze", "ignite", "shock"]:
      if chave in limpa.toLowerAscii() and chave notin result.chaves:
        result.chaves.add chave
  item.raw = "<Item id=\"999\" rarity=\"UNIQUE\">\nRarity: UNIQUE\n" &
             nome & "\n" & item.base & "\n--------\n" &
             linhas[2 .. ^1].join("\n") & "\n</Item>"
  result.nome = nome; result.slot = slot; result.base = item.base
  result.itemIdx = itemPool.len
  itemPool.add item

if ancorasJson.len > 0:
  let lista = parseJson(readFile(ancorasJson))
  let dir = ancorasJson.parentDir()
  for i, entrada in lista.getElems():
    ancoras.add carregarAncora(entrada["nome"].getStr(),
                               entrada["slot"].getStr(),
                               dir / ("ancora" & $i & ".txt"))
elif ancoraArquivo.len > 0:
  ancoras.add carregarAncora(ancoraNome, ancoraSlot, ancoraArquivo)
for a in ancoras:
  echo "ancora=", a.nome, " slot=", a.slot, " base=", a.base,
       " chaves=", a.chaves.join(",")

# --- compatibilidade arma <-> skill (regra explícita) ---
proc tipoArma(base: string): string =
  ## Tipo pela base; "" = indeterminado (âncora de arma excluída).
  let b = base.toLowerAscii()
  if "crossbow" in b: "besta"
  elif "quarterstaff" in b: "quarterstaff"
  elif "bow" in b: "arco"
  elif "talisman" in b: "talisma"
  elif "greathammer" in b or "hammer" in b or "mace" in b: "maca"
  elif "wand" in b: "varinha"
  elif "sceptre" in b: "cetro"
  elif "staff" in b: "cajado"
  elif "buckler" in b or "shield" in b: "escudo"
  elif "quiver" in b: "aljava"
  elif "focus" in b: "foco"
  elif "dagger" in b: "adaga"
  elif "sword" in b: "espada"
  elif "axe" in b: "machado"
  elif "spear" in b: "lanca"
  elif "flail" in b: "mangual"
  elif "claw" in b: "garra"
  else: ""

proc skillExigeArma(skill: string): string =
  ## Arma exigida pela skill principal, conferida nos esqueletos
  ## do dataset v4 (arma equipada em Weapon 1 por skill):
  ## Oil Barrage/Maul = talismã (301/301 e 3/3; besta zerou o DPS
  ## na etapa 5), Explosive Grenade = besta, Lightning Arrow =
  ## arco, Ice Strike = quarterstaff, Sunder = maça, Spark/
  ## Essence Drain/Unearth/Abyssal Pact = varinha, Skeletal
  ## Arsonist/Sniper = cetro. Skill fora da tabela => "" e a
  ## âncora de arma é excluída daquele esqueleto (declarado).
  case skill
  of "Oil Barrage", "Maul": "talisma"
  of "Explosive Grenade": "besta"
  of "Lightning Arrow": "arco"
  of "Ice Strike": "quarterstaff"
  of "Sunder": "maca"
  of "Spark", "Essence Drain", "Unearth", "Abyssal Pact": "varinha"
  of "Skeletal Arsonist", "Skeletal Sniper": "cetro"
  else: ""

proc compativel(a: Ancora, d: Doador): (bool, string) =
  ## (pode entrar, motivo se não pode). Nunca exclusão silenciosa.
  var slotDoDoador: ItemR
  var temSlot = false
  for it in d.itens:
    if it.slot == a.slot:
      slotDoDoador = it; temSlot = true
  if not temSlot:
    return (false, "esqueleto sem slot " & a.slot)
  if not a.slot.startsWith("Weapon"):
    return (true, "")
  let tipoAncora = tipoArma(a.base)
  if tipoAncora.len == 0:
    return (false, "tipo de arma indeterminado da base " & a.base)
  if a.slot.startsWith("Weapon 2"):
    # offhand: só entra se o esqueleto já usa offhand do mesmo tipo
    let tipoAtual = tipoArma(slotDoDoador.base)
    if tipoAtual != tipoAncora:
      return (false, "offhand " & tipoAncora & " != equipado " &
              (if tipoAtual.len > 0: tipoAtual else: slotDoDoador.base))
    return (true, "")
  let exige = skillExigeArma(d.skill)
  if exige.len == 0:
    return (false, "skill " & d.skill & " sem regra de arma conhecida")
  if tipoAncora != exige:
    return (false, "arma " & tipoAncora & " incompativel com skill " &
            d.skill & " (exige " & exige & ")")
  (true, "")

# --- vocabulário / layout ---
let vocab = parseJson(readFile(vocabPath))
let dim = vocab["dim"].getInt()
let layout = vocab["layout"]
proc seqStr(j: JsonNode): seq[string] = j.getElems().mapIt(it.getStr())
let classes = seqStr(vocab["classes"])
let ascendencias = seqStr(vocab["ascendencias"])
let gemsVocab = seqStr(vocab["gems"])
let slotsVocab = seqStr(vocab["slots"])
let raridades = seqStr(vocab["raridades"])
let basesVocab = seqStr(vocab["bases"])
let modsVocab = seqStr(vocab["mods"])
let nosVocab = vocab["nos"].getElems().mapIt(it.getInt())
let offClasse = layout["classe"].getInt(); let offAsc = layout["ascendencia"].getInt()
let offNivel = layout["nivel"].getInt(); let offNos = layout["nos"].getInt()
let offGems = layout["gems"].getInt(); let offSkill = layout["skillPrincipal"].getInt()
let offSlots = layout["slotRaridade"].getInt(); let offBases = layout["bases"].getInt()
let offMods = layout["mods"].getInt()
let offModsValor = layout["modsValor"].getInt()  # etapa11
# etapa16: vizinhanca no subgrafo do vocabulario (indices)
var vizVocab = newSeq[seq[int]](nosVocab.len)
if grafo:
  for i, id in nosVocab:
    for outro in adjacencia.getOrDefault(id):
      let j = nosVocab.binarySearch(outro)
      if j >= 0 and j notin vizVocab[i]: vizVocab[i].add j
  var ar = 0
  for v in vizVocab: ar += v.len
  echo "grafo ligado: arestas_dir=", ar

proc codificarPara(di: int, ind: Individuo): seq[(int, float32)] =
  ## Esqueleto di (classe/nos/gems/arma dele) + conjunto de itens
  ## do individuo nos slots canonicos + ancora forcada.
  let d = doadores[di]
  var vistos = initHashSet[int]()
  template addAtivo(i: int, v: float32) =
    if i >= 0 and i notin vistos:
      vistos.incl i
      result.add (i, v)
  let ci = classes.find(d.classe)
  if ci >= 0: addAtivo(offClasse + ci, 1.0f32)
  let ai = ascendencias.find(d.ascendencia)
  if ai >= 0: addAtivo(offAsc + ai, 1.0f32)
  result.add (offNivel, float32(d.nivel) / 100.0'f32)
  for n in d.nos:
    let i = nosVocab.binarySearch(n)
    if i >= 0: addAtivo(offNos + i, 1.0f32)
  for g in d.gems:
    let i = gemsVocab.binarySearch(g)
    if i >= 0: addAtivo(offGems + i, 1.0f32)
  let si = gemsVocab.binarySearch(d.skill)
  if si >= 0: addAtivo(offSkill + si, 1.0f32)
  template addItem(it: ItemR, slotNome: string) =
    let sli = slotsVocab.find(slotNome)
    let ri = raridades.find(it.raridade)
    if sli >= 0 and ri >= 0:
      addAtivo(offSlots + sli * raridades.len + ri, 1.0f32)
    let bi = basesVocab.binarySearch(it.base)
    if bi >= 0: addAtivo(offBases + bi, 1.0f32)
    for k, m in it.mods:
      let mi = modsVocab.binarySearch(m)
      if mi >= 0:
        addAtivo(offMods + mi, 1.0f32)
        let vi = offModsValor + mi
        var achou = false
        for e in result.mitems:
          if e[0] == vi:
            e[1] += float32(it.modValores[k]); achou = true; break
        if not achou and it.modValores[k] != 0:
          vistos.incl vi
          result.add (vi, float32(it.modValores[k]))
  var slotsVistos: seq[string]
  for it in d.itens:
    slotsVistos.add it.slot
    let posCanon = slotsCanon.find(it.slot)
    if posCanon >= 0:
      addItem(itemPool[ind.itemIdx[posCanon]], it.slot)
    elif ancoraIdx >= 0 and it.slot == ancoraSlotAtual:
      addItem(itemPool[ancoraIdx], it.slot)
    else:
      addItem(it, it.slot)
  for posCanon, slot in slotsCanon:
    if slot notin slotsVistos:
      addItem(itemPool[ind.itemIdx[posCanon]], slot)
  if ancoraIdx >= 0 and ancoraSlotAtual notin slotsVistos:
    addItem(itemPool[ancoraIdx], ancoraSlotAtual)

# --- julgadora (ensemble etapa 2) ---
type Rede = object
  w1, b1, w2, b2, w3, b3: seq[float32]
var redes: seq[Rede]
block:
  var tab = initTable[string, seq[float32]]()
  for (nome, t) in loadStateDictFile[float32](pesosPath):
    tab[nome] = t.data
  for i in 0 ..< 5:
    redes.add Rede(w1: tab["net" & $i & ".l1.weight"], b1: tab["net" & $i & ".l1.bias"],
                   w2: tab["net" & $i & ".l2.weight"], b2: tab["net" & $i & ".l2.bias"],
                   w3: tab["net" & $i & ".l3.weight"], b3: tab["net" & $i & ".l3.bias"])
# trava de dim: peso de outra versão do vocabulário não julga nada
let dimPesos = if redes.len > 0: redes[0].w1.len div 256 else: 0
if dimPesos != dim:
  echo "ERRO: pesos dim=", dimPesos, " != vocab dim=", dim,
       " (", pesosPath, " nao serve para ", vocabPath,
       "; aguardando pesos treinados neste vocab)"
  quit(2)
echo "julgadora: ", redes.len, " redes dim=", dim, " gpu=", cudaAvailable()

proc gelu(x: float32): float32 =
  0.5'f32 * x * (1 + tanh(0.79788456'f32 * (x + 0.044715'f32 * x * x * x)))

proc julgarUm(ativos: seq[(int, float32)]): (float, float, float) =
  var somaD, somaE = 0.0
  var predsD: seq[float]
  for rede in redes:
    var h1 = rede.b1
    for (i, v) in ativos:
      let base = i * 256
      for j in 0 ..< 256: h1[j] += v * rede.w1[base + j]
    for j in 0 ..< 256: h1[j] = gelu(h1[j])
    var h2 = rede.b2
    for i in 0 ..< 256:
      let v = h1[i]; let base = i * 128
      for j in 0 ..< 128: h2[j] += v * rede.w2[base + j]
    for j in 0 ..< 128: h2[j] = gelu(h2[j])
    var o0 = rede.b3[0]; var o1 = rede.b3[1]
    for i in 0 ..< 128:
      o0 += h2[i] * rede.w3[i * 2]
      o1 += h2[i] * rede.w3[i * 2 + 1]
    somaD += o0.float; somaE += o1.float; predsD.add o0.float
  let mediaD = somaD / redes.len.float
  var varD = 0.0
  for v in predsD: varD += (v - mediaD) ^ 2
  (exp(mediaD) - 1, exp(somaE / redes.len.float) - 1,
   sqrt(varD / redes.len.float))

proc individuoDoDoador(di: int): Individuo =
  ## Conjunto de itens do doador nos slots canonicos (sem classe).
  result.base = di
  let d = doadores[di]
  for slot in slotsCanon:
    var achou = -1
    for it in d.itens:
      if it.slot == slot:
        for pi in itensPorSlot.getOrDefault(slot):
          if itemPool[pi].raw == it.raw: achou = pi; break
    if achou < 0:
      let cands = itensPorSlot.getOrDefault(slot)
      achou = if cands.len > 0: cands[0] else: 0
    result.itemIdx.add achou
  if ancoraIdx >= 0:
    let pos = slotsCanon.find(ancoraSlotAtual)
    if pos >= 0: result.itemIdx[pos] = ancoraIdx

proc mutar(ind: var Individuo, taxa: float) =
  ## So itens: troca item do slot por outro do mesmo slot.
  for i, slot in slotsCanon:
    if slot == ancoraSlotAtual: continue
    if rng.rand(1.0) < taxa * 0.3:
      let cands = itensPorSlot.getOrDefault(slot)
      if cands.len > 0: ind.itemIdx[i] = cands[rng.rand(cands.len - 1)]

proc cruzar(a, b: Individuo): Individuo =
  result.base = a.base
  result.itemIdx = a.itemIdx
  for i in 0 ..< min(a.itemIdx.len, b.itemIdx.len):
    if rng.rand(1.0) < 0.5: result.itemIdx[i] = b.itemIdx[i]
  # etapa10: edicoes de nos/gems herdadas dos dois pais
  for n in a.nosAdd & b.nosAdd:
    if n notin result.nosAdd and rng.rand(1.0) < 0.7:
      result.nosAdd.add n
  for n in a.nosRemove & b.nosRemove:
    if n notin result.nosRemove and n notin result.nosAdd and
       rng.rand(1.0) < 0.7:
      result.nosRemove.add n
  for t in a.gemTrocas & b.gemTrocas:
    var existe = false
    for u in result.gemTrocas:
      if u.pos == t.pos: existe = true
    if not existe and rng.rand(1.0) < 0.7:
      result.gemTrocas.add t
  if ancoraIdx >= 0:
    let pos = slotsCanon.find(ancoraSlotAtual)
    if pos >= 0: result.itemIdx[pos] = ancoraIdx

proc decodificar(ind: Individuo, di: int): string =
  ## Transplanta o conjunto campeao no esqueleto di: substitui os
  ## blocos de item dos slots canonicos e da ancora; se o esqueleto
  ## nao tem o slot da ancora (ex. Weapon 2), insere item + Slot.
  result = doadores[di].xml
  let d = doadores[di]
  var slotsVistos: seq[string]
  for itBase in d.itens:
    slotsVistos.add itBase.slot
    let posCanon = slotsCanon.find(itBase.slot)
    var itNovo: ItemR
    var trocar = false
    if posCanon >= 0:
      itNovo = itemPool[ind.itemIdx[posCanon]]; trocar = true
    elif ancoraIdx >= 0 and itBase.slot == ancoraSlotAtual:
      itNovo = itemPool[ancoraIdx]; trocar = true
    if not trocar or itNovo.raw == itBase.raw: continue
    let ii = result.find(itBase.raw)
    if ii >= 0:
      let idBase = attr(itBase.raw, "id")
      var rawNovo = itNovo.raw
      let idNovo = attr(rawNovo, "id")
      rawNovo = rawNovo.replace("<Item id=\"" & idNovo & "\"",
                                "<Item id=\"" & idBase & "\"")
      result = result[0 ..< ii] & rawNovo & result[ii + itBase.raw.len .. ^1]
  if ancoraIdx >= 0 and ancoraSlotAtual notin slotsVistos:
    let itNovo = itemPool[ancoraIdx]
    let posSet = result.find("<ItemSet")
    if posSet >= 0:
      result = result[0 ..< posSet] & itNovo.raw & "\n" & result[posSet .. ^1]
      let fimTag = result.find('>', result.find("<ItemSet"))
      result = result[0 ..< fimTag + 1] &
        "\n\t\t\t<Slot name=\"" & ancoraSlotAtual &
        "\" itemId=\"999\"/>" & result[fimTag + 1 .. ^1]

# --- MAP-Elites: arquivo grupo x perfil x faixa de EHP ---
proc slug(s: string): string =
  for c in s.toLowerAscii():
    result.add(if c in {'a'..'z', '0'..'9'}: c else: '-')

proc ativarAncora(pos: int) =
  ancoraIdx = ancoras[pos].itemIdx
  ancoraSlotAtual = ancoras[pos].slot
  ancoraChaves = ancoras[pos].chaves

# esqueleto de cada grupo: melhor doador rotulado (mesmo criterio
# do transplante da etapa 6; clone semeado tem dps=0, fica o 1o)
var esqueletoGrupo: seq[int]
for g in grupos:
  var di = g.doadores[0]
  for cand in g.doadores:
    if doadores[cand].dps > doadores[di].dps: di = cand
  esqueletoGrupo.add di
  echo "esqueletoGrupo ", g.classe, "/", g.ascendencia,
       if g.semeada: " (semeada)" else: "",
       " skill=", doadores[di].skill,
       " dpsRotulo=", int(doadores[di].dps)

# --- etapa10: fenotipo (nos/gems editados) por grupo ---
var grupoPorChave = initTable[string, int]()
for gi, g in grupos:
  grupoPorChave[g.classe & "/" & g.ascendencia] = gi
var skelAscCount, skelNonAscCount: seq[int]
for gi, di in esqueletoGrupo:
  var a, na = 0
  for n in doadores[di].nos:
    if noAscendencia.getOrDefault(n).len > 0: inc a else: inc na
  skelAscCount.add a; skelNonAscCount.add na
# suportes compativeis por skill: regra do PoB2
# (require/excludeSkillTypes RPN, gerar_suportes_compativeis.nim);
# sem --suportes, cai para vistos com a skill em algum doador
var suportesPorSkill = initTable[string, seq[string]]()
if suportesPath.len > 0:
  let mapa = parseJson(readFile(suportesPath))
  for skill, lista in mapa:
    for nome in lista:
      if gemsVocab.binarySearch(nome.getStr()) >= 0:
        suportesPorSkill.mgetOrPut(skill, @[]).add nome.getStr()
  echo "suportes compativeis lidos de ", suportesPath
else:
  echo "AVISO sem --suportes: pool = vistos com a skill em doador"
  for d in doadores:
    for idx in d.suporteFlatIdx:
      let nome = d.gems[idx]
      if gemsVocab.binarySearch(nome) >= 0 and
         nome notin suportesPorSkill.getOrDefault(d.skill):
        suportesPorSkill.mgetOrPut(d.skill, @[]).add nome
for skill, pool in suportesPorSkill:
  echo "suportesProvados ", skill, "=", pool.len

type Fenotipo = object
  nos: seq[int]
  gems: seq[string]
  addsAplicados, remsAplicados, trocasAplicadas: int

proc fenotipo(gi: int, ind: Individuo): Fenotipo =
  ## Aplica edicoes com legalidade local no esqueleto do grupo:
  ## adicao adjacente, remocao folha, orcamento por categoria
  ## (ascendencia e resto separados), ascendencia alheia fora.
  let d = doadores[esqueletoGrupo[gi]]
  var conjunto = initHashSet[int]()
  for n in d.nos: conjunto.incl n
  var ordem = d.nos
  var addsOk: seq[int]
  for n in ind.nosAdd:
    if n in conjunto: continue
    let asc = noAscendencia.getOrDefault(n)
    if asc.len > 0 and asc != d.ascendencia: continue
    var adjacente = false
    for viz in adjacencia.getOrDefault(n):
      if viz in conjunto: adjacente = true; break
    if adjacente:
      conjunto.incl n; ordem.add n; addsOk.add n
  for n in ind.nosRemove:
    if n notin conjunto: continue
    if n == inicioAsc.getOrDefault(d.ascendencia): continue
    var grau = 0
    for viz in adjacencia.getOrDefault(n):
      if viz in conjunto: inc grau
    if grau <= 1:
      conjunto.excl n; inc result.remsAplicados
  # orcamento: retira adicoes do fim ate caber em cada categoria
  proc contaAsc(c: HashSet[int]): (int, int) =
    var a, na = 0
    for n in c:
      if noAscendencia.getOrDefault(n).len > 0: inc a else: inc na
    (a, na)
  var (ascN, nonAscN) = contaAsc(conjunto)
  var i = addsOk.len - 1
  while (ascN > skelAscCount[gi] or nonAscN > skelNonAscCount[gi]) and i >= 0:
    let n = addsOk[i]; dec i
    if n notin conjunto: continue
    let ehAsc = noAscendencia.getOrDefault(n).len > 0
    if ehAsc and ascN <= skelAscCount[gi]: continue
    if not ehAsc and nonAscN <= skelNonAscCount[gi]: continue
    conjunto.excl n
    if ehAsc: dec ascN else: dec nonAscN
  result.addsAplicados = 0
  for n in addsOk:
    if n in conjunto: inc result.addsAplicados
  result.nos = ordem.filterIt(it in conjunto)
  result.gems = d.gems
  for t in ind.gemTrocas:
    if t.pos < d.suporteFlatIdx.len and t.nome notin result.gems:
      result.gems[d.suporteFlatIdx[t.pos]] = t.nome
      inc result.trocasAplicadas

proc componentes(nos: seq[int]): int =
  ## Componentes conexos do conjunto (herdados do esqueleto
  ## contam; mutacao nao cria componente novo por construcao).
  let conjunto = nos.toHashSet()
  var vistos = initHashSet[int]()
  for n in nos:
    if n in vistos: continue
    inc result
    var pilha = @[n]
    while pilha.len > 0:
      let x = pilha.pop()
      if x in vistos: continue
      vistos.incl x
      for viz in adjacencia.getOrDefault(x):
        if viz in conjunto and viz notin vistos:
          pilha.add viz

proc mutarGenes(ind: var Individuo, gi: int, trocasNos: int,
                probGem: float) =
  ## Troca 1-por-1: entra no da fronteira (vocab, ascendencia
  ## compativel), sai folha. Suporte: troca por provado na skill.
  let d = doadores[esqueletoGrupo[gi]]
  for _ in 0 ..< trocasNos:
    let fen = fenotipo(gi, ind)
    let conjunto = fen.nos.toHashSet()
    var fronteira, folhas: seq[int]
    for n in fen.nos:
      var grau = 0
      for viz in adjacencia.getOrDefault(n):
        if viz in conjunto:
          inc grau
        elif viz notin fronteira and
             nosVocab.binarySearch(viz) >= 0:
          let asc = noAscendencia.getOrDefault(viz)
          if asc.len == 0 or asc == d.ascendencia:
            fronteira.add viz
      if grau <= 1 and n != inicioAsc.getOrDefault(d.ascendencia):
        folhas.add n
    if fronteira.len == 0 or folhas.len == 0: break
    let add = fronteira[rng.rand(fronteira.len - 1)]
    let rem = folhas[rng.rand(folhas.len - 1)]
    if add in ind.nosRemove:
      ind.nosRemove.delete(ind.nosRemove.find(add))
    elif add notin ind.nosAdd:
      ind.nosAdd.add add
    if rem in ind.nosAdd:
      ind.nosAdd.delete(ind.nosAdd.find(rem))
    elif rem notin ind.nosRemove:
      ind.nosRemove.add rem
  if ind.nosAdd.len > maxEdicoes:
    ind.nosAdd = ind.nosAdd[^maxEdicoes .. ^1]
  if ind.nosRemove.len > maxEdicoes:
    ind.nosRemove = ind.nosRemove[^maxEdicoes .. ^1]
  if rng.rand(1.0) < probGem:
    let pool = suportesPorSkill.getOrDefault(d.skill)
    let fen = fenotipo(gi, ind)
    var cands: seq[string]
    for nome in pool:
      if nome notin fen.gems: cands.add nome
    if cands.len > 0 and d.suporteFlatIdx.len > 0:
      let pos = rng.rand(d.suporteFlatIdx.len - 1)
      let nome = cands[rng.rand(cands.len - 1)]
      var trocou = false
      for t in ind.gemTrocas.mitems:
        if t.pos == pos:
          t.nome = nome; trocou = true
      if not trocou:
        ind.gemTrocas.add (pos: pos, nome: nome)

# codificacao rapida: base do esqueleto + itens do conjunto.
# Equivalente a codificarPara (conferido no inicio contra ela):
# os 12 slots canonicos vem sempre do conjunto, a ancora de arma
# entra no slot dela (substituindo ou inserindo), o resto
# (classe/nos/gems/skill/armas nao-ancora/joias) e do esqueleto.
proc ativosItem(it: ItemR, slotNome: string): seq[(int, float32)] =
  var vistos: seq[int]
  template addI(i: int, v: float32) =
    if i >= 0:
      if i notin vistos:
        vistos.add i; result.add (i, v)
      elif i >= offModsValor:
        for e in result.mitems:
          if e[0] == i: e[1] += v; break
  let sli = slotsVocab.find(slotNome)
  let ri = raridades.find(it.raridade)
  if sli >= 0 and ri >= 0: addI(offSlots + sli * raridades.len + ri, 1.0f32)
  let bi = basesVocab.binarySearch(it.base)
  if bi >= 0: addI(offBases + bi, 1.0f32)
  for k, m in it.mods:
    let mi = modsVocab.binarySearch(m)
    if mi >= 0:
      addI(offMods + mi, 1.0f32)
      if it.modValores[k] != 0:
        addI(offModsValor + mi, float32(it.modValores[k]))

var baseGrupo: seq[seq[(int, float32)]]   # sem canon, sem Weapon 1/2
var armaGrupo: seq[array[2, seq[(int, float32)]]]    # Weapon 1 / Weapon 2 do esqueleto
var temArmaGrupo: seq[array[2, bool]]
for gi, di in esqueletoGrupo:
  let d = doadores[di]
  var base: seq[(int, float32)]
  var vistos: seq[int]
  template addBase(i: int, v: float32) =
    if i >= 0:
      if i notin vistos:
        vistos.add i; base.add (i, v)
      elif i >= offModsValor:
        for e in base.mitems:
          if e[0] == i: e[1] += v; break
  let ci = classes.find(d.classe)
  if ci >= 0: addBase(offClasse + ci, 1.0f32)
  let ai = ascendencias.find(d.ascendencia)
  if ai >= 0: addBase(offAsc + ai, 1.0f32)
  base.add (offNivel, float32(d.nivel) / 100.0'f32)
  # etapa10: nos/gems fora da base; entram pelo fenotipo editado
  let si = gemsVocab.binarySearch(d.skill)
  if si >= 0: addBase(offSkill + si, 1.0f32)
  var armas: array[2, seq[(int, float32)]]
  var temArma: array[2, bool]
  for it in d.itens:
    if it.slot in slotsCanon: continue
    if it.slot == "Weapon 1" or it.slot == "Weapon 2":
      let w = if it.slot == "Weapon 1": 0 else: 1
      armas[w] = ativosItem(it, it.slot); temArma[w] = true
    else:
      for (i, v) in ativosItem(it, it.slot): addBase(i, v)
  baseGrupo.add base; armaGrupo.add armas; temArmaGrupo.add temArma

var cacheItemSlot = initTable[(int, int), seq[(int, float32)]]()
proc ativosConjuntoItem(itemIdx, posCanon: int): seq[(int, float32)] =
  let chave = (itemIdx, posCanon)
  if chave notin cacheItemSlot:
    cacheItemSlot[chave] = ativosItem(itemPool[itemIdx],
                                      slotsCanon[posCanon])
  cacheItemSlot[chave]
var ativosAncora: seq[seq[(int, float32)]]
for a in ancoras:
  ativosAncora.add ativosItem(itemPool[a.itemIdx], a.slot)

var marca = newSeq[int](dim)
var marcaPos = newSeq[int](dim)  # etapa11: posicao em ativosBuf p/ somar valor
var marcaGeracao = 0
var ativosBuf: seq[(int, float32)]
proc codificarRapido(gi: int, ind: Individuo): seq[(int, float32)] =
  inc marcaGeracao
  ativosBuf.setLen(0)
  template addA(i: int, v: float32) =
    if marca[i] != marcaGeracao:
      marca[i] = marcaGeracao
      marcaPos[i] = ativosBuf.len
      ativosBuf.add (i, v)
    elif i >= offModsValor or (grafo and i >= offNos and
                               i < offNos + nosVocab.len):
      ativosBuf[marcaPos[i]][1] += v
  for (i, v) in baseGrupo[gi]: addA(i, v)
  let fen = fenotipo(gi, ind)
  if grafo:
    # x' = x + 0,5 A_norm x + 0,25 A_norm^2 x (igual ao treino)
    var aloc: seq[int]
    for n in fen.nos:
      let i = nosVocab.binarySearch(n)
      if i >= 0: aloc.add i; addA(offNos + i, 1.0f32)
    var h1 = initTable[int, float32]()
    for j in aloc:
      for i in vizVocab[j]:
        if vizVocab[i].len > 0:
          h1[i] = h1.getOrDefault(i) + 1.0f32 / vizVocab[i].len.float32
    for i, v in h1: addA(offNos + i, 0.5'f32 * v)
    var h2 = initTable[int, float32]()
    for k, v in h1:
      for i in vizVocab[k]:
        if vizVocab[i].len > 0:
          h2[i] = h2.getOrDefault(i) + v / vizVocab[i].len.float32
    for i, v in h2: addA(offNos + i, 0.25'f32 * v)
  else:
    for n in fen.nos:
      let i = nosVocab.binarySearch(n)
      if i >= 0: addA(offNos + i, 1.0f32)
  for g in fen.gems:
    let i = gemsVocab.binarySearch(g)
    if i >= 0: addA(offGems + i, 1.0f32)
  for pos in 0 ..< slotsCanon.len:
    for (i, v) in ativosConjuntoItem(ind.itemIdx[pos], pos): addA(i, v)
  let ancora = ancoras[ind.ancoraPos]
  if ancora.slot == "Weapon 1" or ancora.slot == "Weapon 2":
    let w = if ancora.slot == "Weapon 1": 0 else: 1
    for (i, v) in ativosAncora[ind.ancoraPos]: addA(i, v)
    let outro = 1 - w
    if temArmaGrupo[gi][outro]:
      for (i, v) in armaGrupo[gi][outro]: addA(i, v)
  else:
    for w in 0 .. 1:
      if temArmaGrupo[gi][w]:
        for (i, v) in armaGrupo[gi][w]: addA(i, v)
  ativosBuf

{.push checks: off.}
proc julgarCompleto(ativos: seq[(int, float32)]):
    tuple[mediaLogD, desvioD, mediaLogE, desvioE: float] =
  var somaD, somaE = 0.0
  var predsD, predsE: array[5, float]
  for ri, rede in redes:
    var h1 = rede.b1
    for (i, v) in ativos:
      let base = i * 256
      for j in 0 ..< 256: h1[j] += v * rede.w1[base + j]
    for j in 0 ..< 256: h1[j] = gelu(h1[j])
    var h2 = rede.b2
    for i in 0 ..< 256:
      let v = h1[i]; let base = i * 128
      for j in 0 ..< 128: h2[j] += v * rede.w2[base + j]
    for j in 0 ..< 128: h2[j] = gelu(h2[j])
    var o0 = rede.b3[0]; var o1 = rede.b3[1]
    for i in 0 ..< 128:
      o0 += h2[i] * rede.w3[i * 2]
      o1 += h2[i] * rede.w3[i * 2 + 1]
    predsD[ri] = o0.float; predsE[ri] = o1.float
    somaD += o0.float; somaE += o1.float
  let n = redes.len.float
  result.mediaLogD = somaD / n; result.mediaLogE = somaE / n
  var varD, varE = 0.0
  for v in predsD: varD += (v - result.mediaLogD) ^ 2
  for v in predsE: varE += (v - result.mediaLogE) ^ 2
  result.desvioD = sqrt(varD / n); result.desvioE = sqrt(varE / n)
{.pop.}

# conferencia etapa10: sem edicao, fenotipo == esqueleto em todo
# grupo; com mutacao, orcamento e componentes nao pioram
block:
  var indLimpo = individuoDoDoador(esqueletoGrupo[0])
  for gi in 0 ..< grupos.len:
    let fen = fenotipo(gi, indLimpo)
    doAssert fen.nos.toHashSet() ==
             doadores[esqueletoGrupo[gi]].nos.toHashSet()
    doAssert fen.gems == doadores[esqueletoGrupo[gi]].gems
  var rngTeste = initRand(7)
  for gi in 0 ..< grupos.len:
    var ind = indLimpo
    mutarGenes(ind, gi, 6, 1.0)
    let fen = fenotipo(gi, ind)
    doAssert fen.nos.len <= doadores[esqueletoGrupo[gi]].nos.len
    doAssert componentes(fen.nos) <=
             componentes(doadores[esqueletoGrupo[gi]].nos) + 1
  echo "fenotipo etapa10 conferido: sem edicao == esqueleto (",
       grupos.len, " grupos), mutacao dentro do orcamento"

let perfis = ["dps", "tank", "facil"]
let faixasEhp = [(0.0, 7000.0), (7000.0, 10000.0),
                 (10000.0, 14000.0), (14000.0, Inf)]
proc faixaDe(ehpPred: float): int =
  for i, (lo, hi) in faixasEhp:
    if ehpPred >= lo and ehpPred < hi: return i
  faixasEhp.len - 1

type Celula = object
  preenchida: bool
  qualidade: float
  ind: Individuo
  dpsPred, desvioD, ehpPred, desvioE: float
  inseridoEm: int  # conjunto julgado numero que ocupou a celula
var arquivo = newSeq[Celula](grupos.len * perfis.len * faixasEhp.len)
proc idxCelula(gi, pi, fi: int): int =
  (gi * perfis.len + pi) * faixasEhp.len + fi
var celulasPreenchidas = 0
var substituicoes = 0
var celulasPorAncora = newSeq[int](ancoras.len)
var rejeicoesCota = 0

proc conjuntoId(ind: Individuo): string =
  var h = 1469598103934665603'u64
  for v in @[ind.ancoraPos] & ind.itemIdx & ind.nosAdd & ind.nosRemove:
    h = (h xor uint64(v + 1000)) * 1099511628211'u64
  toHex(h, 12).toLowerAscii()

proc ancoraPermitidaCelula(ancoraPos, gi: int): bool =
  ## Ancora Weapon 1 fora de celula cuja skill de ataque exige
  ## outro tipo de arma (DPS real 0 na etapa 6; ver cabecalho).
  let ancora = ancoras[ancoraPos]
  if ancora.slot != "Weapon 1": return true
  let skill = doadores[esqueletoGrupo[gi]].skill
  let exige = case skill
    of "Oil Barrage", "Maul": "talisma"
    of "Lightning Arrow": "arco"
    of "Ice Strike": "quarterstaff"
    of "Sunder": "maca"
    of "Explosive Grenade": "besta"
    else: ""
  exige.len == 0 or tipoArma(ancora.base) == exige

var julgados = 0
var julgamentosEsqueleto = 0
proc avaliarEInserir(ind: Individuo) =
  ## Julga o conjunto nos 21 esqueletos e tenta entrar nas
  ## celulas (grupo x perfil x faixa do EHP previsto).
  inc julgados
  ativarAncora(ind.ancoraPos)
  var sinergia, condicionais = 0
  for i, slot in slotsCanon:
    if slot == ancoraSlotAtual: continue
    for m in itemPool[ind.itemIdx[i]].mods:
      let ml = m.toLowerAscii()
      for chave in ancoraChaves:
        if chave in ml: inc sinergia
      for cond in ["when", "trigger", "chance", "on kill",
                   "while", "if ", "recently"]:
        if cond in ml: inc condicionais; break
  let bonusSin = min(sinergia, 20).float
  for gi in 0 ..< grupos.len:
    if not ancoraPermitidaCelula(ind.ancoraPos, gi): continue
    inc julgamentosEsqueleto
    let pred = julgarCompleto(codificarRapido(gi, ind))
    let logD = pred.mediaLogD - kDps * pred.desvioD
    let logE = pred.mediaLogE - kEhp * pred.desvioE
    let dpsPred = exp(pred.mediaLogD) - 1
    let ehpPred = exp(pred.mediaLogE) - 1
    let fi = faixaDe(ehpPred)
    let penalidade = penEdicao * (ind.nosAdd.len + ind.nosRemove.len +
                                  ind.gemTrocas.len).float
    for pi, perfil in perfis:
      var qualidade: float
      case perfil
      of "tank":
        qualidade = logE - 2.0 * max(0.0, ln(1 + pisoDpsTank) - logD) +
                    0.01 * bonusSin
      of "facil":
        qualidade = 0.5 * (logD + logE) -
                    2.0 * max(0.0, ln(20001.0) - logD) -
                    2.0 * max(0.0, ln(6001.0) - logE) -
                    0.08 * condicionais.float + 0.01 * bonusSin
      else:
        qualidade = logD - 2.0 * max(0.0, ln(1 + ehpMin) - logE) +
                    0.02 * bonusSin
      qualidade -= penalidade
      let idx = idxCelula(gi, pi, fi)
      if not arquivo[idx].preenchida or
         qualidade > arquivo[idx].qualidade + 1e-12:
        # cota por ancora (etapa 9): ancora no teto nao ocupa
        # celula nova nem rouba de outra ancora; so defende as suas
        if cotaAncora > 0 and
           celulasPorAncora[ind.ancoraPos] >= cotaAncora and
           not (arquivo[idx].preenchida and
                arquivo[idx].ind.ancoraPos == ind.ancoraPos):
          inc rejeicoesCota
          continue
        if not arquivo[idx].preenchida:
          inc celulasPreenchidas
          inc celulasPorAncora[ind.ancoraPos]
        else:
          inc substituicoes
          if arquivo[idx].ind.ancoraPos != ind.ancoraPos:
            dec celulasPorAncora[arquivo[idx].ind.ancoraPos]
            inc celulasPorAncora[ind.ancoraPos]
        arquivo[idx] = Celula(preenchida: true, qualidade: qualidade,
          ind: ind, dpsPred: dpsPred, desvioD: pred.desvioD,
          ehpPred: ehpPred, desvioE: pred.desvioE,
          inseridoEm: julgados)

proc individuoAleatorio(ancoraPos: int, mutacaoForte: bool): Individuo =
  ativarAncora(ancoraPos)
  result = individuoDoDoador(rng.rand(doadores.len - 1))
  result.ancoraPos = ancoraPos
  if mutacaoForte:
    mutar(result, 0.8)
    # etapa10: imigrante ja nasce com nos/gems mutados no grupo dele
    let d = doadores[result.base]
    let gi = grupoPorChave.getOrDefault(
      d.classe & "/" & d.ascendencia, 0)
    mutarGenes(result, gi, 4, 0.8)

proc paiDoArquivo(): tuple[ind: Individuo, gi: int] =
  ## Pai sorteado uniformemente das celulas preenchidas, com o
  ## grupo da celula (contexto da mutacao de nos/gems).
  var preenchidas: seq[int]
  for i, c in arquivo:
    if c.preenchida: preenchidas.add i
  let idx = preenchidas[rng.rand(preenchidas.len - 1)]
  (arquivo[idx].ind, idx div (perfis.len * faixasEhp.len))

var plano = "MAP-ELITES etapa13 itens+nos+gems+modsValor pisoDpsTank=" &
  $pisoDpsTank & " (etapa12: 30000)\n" &
  "julgadora ensemble5 dim=" & $dim &
  " pesos=" & pesosPath & " vocab=" & vocabPath & "\n" &
  "kDps=" & $kDps & " kEhp=" & $kEhp &
  " calibracao=" & calibracaoPath & "\n" &
  "celulas=" & $arquivo.len & " grupos=" & $grupos.len &
  " perfis=3 faixasEhp=4 (<7000,7000-10000,10000-14000,>=14000)\n" &
  "penEdicao=" & $penEdicao & " maxEdicoes=" & $maxEdicoes & "\n" &
  "ancoras=" & $ancoras.len & " totalConjuntos=" & $totalConjuntos &
  " inicial=" & $inicial & " lote=" & $lote & " seed=" & $seed &
  " cotaAncora=" & $cotaAncora & "\n"
for linha in cobertura: plano.add linha & "\n"
echo plano
writeFile(outDir / "plano.txt", plano)
writeFile(outDir / "cobertura-ascendencias.tsv",
          cobertura.join("\n") & "\n")

let t0 = cpuTime()
var log = ""
# populacao inicial: ancoras em rodizio, doador + mutacao
for n in 0 ..< inicial:
  let posAncora = n mod ancoras.len
  avaliarEInserir(individuoAleatorio(posAncora, n >= ancoras.len * 2))
log.add "inicial julgados=" & $julgados &
        " celulas=" & $celulasPreenchidas & "/" & $arquivo.len & "\n"
echo log
# Mini IA no loop: observa a rodada real, sem alterar orçamento nem pesos.
var miniIaEstado = novoEstadoLoopBusca(celulasPreenchidas, substituicoes,
  outDir / LogObservacoesBusca)
# lotes de filhos: pais do arquivo inteiro
while julgados < totalConjuntos:
  let nesteLote = min(lote, totalConjuntos - julgados)
  var recordeDpsPred = 0.0
  for c in arquivo:
    if c.preenchida: recordeDpsPred = max(recordeDpsPred, c.dpsPred)
  let julgadosAntes = julgados
  let esqueletosAntes = julgamentosEsqueleto
  discard miniIaEstado.iniciarRodada(recordeDpsPred,
    miniIaEstado.segundosUltimaRodada, celulasPreenchidas)
  for _ in 0 ..< nesteLote:
    var filho: Individuo
    if rng.rand(1.0) < 0.05:
      filho = individuoAleatorio(rng.rand(ancoras.len - 1), true)
    else:
      let (paiA, giPaiA) = paiDoArquivo()
      ativarAncora(paiA.ancoraPos)
      if rng.rand(1.0) < 0.5:
        let (paiB, _) = paiDoArquivo()
        filho = cruzar(paiA, paiB)
      else:
        filho = paiA
      filho.ancoraPos = paiA.ancoraPos
      # etapa 9: 10% dos filhos trocam para a ancora com menos
      # celulas, para a cota virar exploracao e nao so teto
      if cotaAncora > 0 and rng.rand(1.0) < 0.10:
        var menor = celulasPorAncora[0]
        for c in celulasPorAncora: menor = min(menor, c)
        var cands: seq[int]
        for i, c in celulasPorAncora:
          if c == menor: cands.add i
        filho.ancoraPos = cands[rng.rand(cands.len - 1)]
      ativarAncora(filho.ancoraPos)
      # ancora forcada no slot dela tambem no itemIdx (troca de
      # ancora sem isto deixava o item da ancora antiga no slot)
      let posAnc = slotsCanon.find(ancoraSlotAtual)
      if posAnc >= 0: filho.itemIdx[posAnc] = ancoraIdx
      mutar(filho, 0.5)
      # etapa10: mutacao de nos/gems no contexto do grupo do pai
      if rng.rand(1.0) < 0.7:
        mutarGenes(filho, giPaiA, 1 + rng.rand(2), 0.4)
    avaliarEInserir(filho)
  discard miniIaEstado.concluirRodada(celulasPreenchidas, substituicoes,
    julgados - julgadosAntes, julgamentosEsqueleto - esqueletosAntes)
  if julgados mod 5000 < lote or julgados >= totalConjuntos:
    let linha = "julgados=" & $julgados &
      " celulas=" & $celulasPreenchidas & "/" & $arquivo.len &
      " substituicoes=" & $substituicoes &
      " tempo_s=" & (cpuTime() - t0).formatFloat(ffDecimal, 1)
    echo linha
    log.add linha & "\n"
writeFile(outDir / "evolucao.log", log)

# --- saida: arquivo.tsv + XML da campea de cada celula ---
createDir(outDir / "xmls")
proc aplicarFenotipo(xml: string, gi: int, ind: Individuo): string =
  ## Grava nos e suportes do fenotipo no XML da campea.
  let fen = fenotipo(gi, ind)
  result = xml
  let ni = result.find("nodes=\"")
  if ni >= 0:
    let fim = result.find('"', ni + 7)
    result = result[0 ..< ni + 7] & fen.nos.mapIt($it).join(",") &
             result[fim .. ^1]
  if ind.gemTrocas.len > 0:
    let d = doadores[esqueletoGrupo[gi]]
    let si0 = result.find("<Skill ")
    if si0 >= 0:
      let fimSkill = result.find("</Skill>", si0)
      var bloco = result[si0 ..< fimSkill]
      # tags de gem do grupo principal, em ordem
      var tags: seq[tuple[inicio, fim: int, nome: string]]
      var p2 = 0
      while true:
        let gi2 = bloco.find("<Gem ", p2)
        if gi2 < 0: break
        let fim = bloco.find("/>", gi2)
        if fim < 0: break
        let tag = bloco[gi2 ..< fim + 2]
        if attr(tag, "enabled") != "false":
          tags.add (gi2, fim + 2, attr(tag, "nameSpec"))
        p2 = fim + 2
      # substitui de tras para frente para nao deslocar indices;
      # tags[0] e a skill, suportes sao tags[1..] na ordem de
      # suporteFlatIdx
      for t in ind.gemTrocas:
        if t.pos + 1 < tags.len and t.nome in gemPoolIdx:
          let alvo = tags[t.pos + 1]
          let novaTag = gemPool[gemPoolIdx[t.nome]].tag
          bloco = bloco[0 ..< alvo.inicio] & novaTag &
                  bloco[alvo.fim .. ^1]
          # indices apos a troca mudam; recalcula na proxima volta
          tags.setLen(0)
          var p3 = 0
          while true:
            let gi2 = bloco.find("<Gem ", p3)
            if gi2 < 0: break
            let fim = bloco.find("/>", gi2)
            if fim < 0: break
            let tag = bloco[gi2 ..< fim + 2]
            if attr(tag, "enabled") != "false":
              tags.add (gi2, fim + 2, attr(tag, "nameSpec"))
            p3 = fim + 2
      result = result[0 ..< si0] & bloco & result[fimSkill .. ^1]

var tsv = "grupo\tclasse\tascendencia\tsemeada\tperfil\tfaixaEhp\t" &
  "ancora\tqualidade\tdpsPred\tdesvioD\tehpPred\tdesvioE\t" &
  "conjuntoId\tinseridoEm\txml\titens\tnosAdd\tnosRemove\t" &
  "gemTrocas\tnosFenotipo\tcomponentes\n"
var campeasComNos, campeasComGem, somaEdicoes = 0
var porPerfil = initTable[string, int]()
var porAncora = initTable[string, int]()
var conjuntosUnicos: seq[string]
for gi, g in grupos:
  for pi, perfil in perfis:
    for fi in 0 ..< faixasEhp.len:
      let c = arquivo[idxCelula(gi, pi, fi)]
      if not c.preenchida: continue
      ativarAncora(c.ind.ancoraPos)
      let xmlNome = "celula-" & slug(g.classe) & "-" &
        slug(g.ascendencia) & "-" & perfil & "-faixa" & $fi & ".xml"
      let xml = aplicarFenotipo(decodificar(c.ind, esqueletoGrupo[gi]),
                                gi, c.ind)
      doAssert ancoras[c.ind.ancoraPos].nome in xml,
        "ancora ausente na campea " & xmlNome
      writeFile(outDir / "xmls" / xmlNome, xml)
      let cid = conjuntoId(c.ind)
      if cid notin conjuntosUnicos: conjuntosUnicos.add cid
      porPerfil.mgetOrPut(perfil, 0) += 1
      porAncora.mgetOrPut(ancoras[c.ind.ancoraPos].nome, 0) += 1
      var itens: seq[string]
      for i, slot in slotsCanon:
        itens.add slot & "=" & itemPool[c.ind.itemIdx[i]].base
      let fen = fenotipo(gi, c.ind)
      if fen.addsAplicados + fen.remsAplicados > 0:
        inc campeasComNos
      if fen.trocasAplicadas > 0: inc campeasComGem
      somaEdicoes += fen.addsAplicados + fen.remsAplicados
      tsv.add [g.classe & "/" & g.ascendencia, g.classe, g.ascendencia,
        $g.semeada, perfil, $fi, ancoras[c.ind.ancoraPos].nome,
        c.qualidade.formatFloat(ffDecimal, 5),
        c.dpsPred.formatFloat(ffDecimal, 1),
        c.desvioD.formatFloat(ffDecimal, 5),
        c.ehpPred.formatFloat(ffDecimal, 1),
        c.desvioE.formatFloat(ffDecimal, 5),
        cid, $c.inseridoEm, xmlNome, itens.join("; "),
        c.ind.nosAdd.mapIt($it).join(","),
        c.ind.nosRemove.mapIt($it).join(","),
        c.ind.gemTrocas.mapIt($it.pos & ":" & it.nome).join(","),
        $fen.nos.len, $componentes(fen.nos)].join("\t") & "\n"
writeFile(outDir / "arquivo.tsv", tsv)
var resumo = "metrica\tvalor\n" &
  "conjuntosJulgados\t" & $julgados & "\n" &
  "julgamentosEsqueleto\t" & $julgamentosEsqueleto & "\n" &
  "celulasPreenchidas\t" & $celulasPreenchidas & "\n" &
  "celulasTotal\t" & $arquivo.len & "\n" &
  "substituicoes\t" & $substituicoes & "\n" &
  "cotaAncora\t" & $cotaAncora & "\n" &
  "rejeicoesCota\t" & $rejeicoesCota & "\n" &
  "conjuntosCampeoesUnicos\t" & $conjuntosUnicos.len & "\n" &
  "kDps\t" & $kDps & "\nkEhp\t" & $kEhp & "\n" &
  "pisoDpsTank\t" & $pisoDpsTank & "\n" &
  "campeasComEdicaoNos\t" & $campeasComNos & "\n" &
  "campeasComTrocaGem\t" & $campeasComGem & "\n" &
  "edicoesNosAplicadasSoma\t" & $somaEdicoes & "\n" &
  "tempo_s\t" & (cpuTime() - t0).formatFloat(ffDecimal, 1) & "\n"
for perfil in perfis:
  resumo.add "celulasPerfil_" & perfil & "\t" &
             $porPerfil.getOrDefault(perfil) & "\n"
for a in ancoras:
  resumo.add "celulasAncora_" & a.nome & "\t" &
             $porAncora.getOrDefault(a.nome) & "\n"
writeFile(outDir / "resumo.tsv", resumo)
echo resumo
echo "saida em ", outDir
