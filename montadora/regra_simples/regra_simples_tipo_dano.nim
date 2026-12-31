## Regra simples de comparação da montadora: a heurística do vídeo
## twink do gzao1 indicado pelo usuário ("pegar o máximo de
## Elemental Damage na árvore de passivas"), generalizada por
## correção do usuário em 2026-12-31: a regra é pegar o máximo
## do dano DO TIPO da build na árvore. Elemental foi o exemplo
## do vídeo; pode ser dano de minion, de chaos, físico etc.
##
## Tipo de dano da build, a partir da skill principal no
## catálogo de gemas do PoB2 local (Data/Gems.lua, tagString e
## gemType), nesta prioridade escrita antes de medir:
##   1. tag Minion                     -> minion
##   2. tag Fire, Cold ou Lightning    -> elemental
##   3. tag Chaos                      -> chaos
##   4. tag Physical ou gemType Attack -> fisico
##      (ataque de arma sem tag de elemento/chaos tem base
##       física no catálogo; ex.: Oil Barrage, Hammer of the
##       Gods e Sunder não trazem tag de dano)
##   5. resto                          -> sem_tipo (fora da
##      comparação principal, contado e declarado)
##
## Pontuação da regra por build = soma dos percentuais dos nós
## passivos alocados que aumentam o tipo da build (catálogo
## TreeData 1_0 do PoB2 local, campo stats; id do nó = campo
## skill, o mesmo do nodes= do XML). Termos de cada tipo,
## escritos antes de medir a versão generalizada:
##   elemental: "N% increased Elemental Damage",
##     "N% increased Fire Damage", "N% increased Cold Damage",
##     "N% increased Lightning Damage" (sufixos como
##     "with Attacks", "while Shapeshifted" e condicionais
##     "if you've Chilled..." entram)
##   chaos:  "N% increased Chaos Damage"
##   fisico: "N% increased Physical Damage"
##   minion: "Minions deal N% increased Damage" e
##     "N% increased Minion Damage"
## Nó com mais de um mod do tipo soma cada mod 1 vez. Não
## entram: dano genérico ("N% increased Damage"), Attack/
## Spell/Projectile/Melee/Critical Damage, "Armour also
## applies to ... Damage", "Gain ... as Extra" e resistência:
## a regra conta só o mod que nomeia o tipo, como a busca do
## vídeo pelo termo. Joia NÃO entra: o catálogo de nós não
## expõe o mod da joia alocada de forma confiável (joia é
## item, com encaixe e raio). Declarado.
##
## Comparação principal DENTRO de cada tipo de dano (soma de
## percentual de tipos diferentes não é comparável); conjunto
## todo é leitura secundária declarada. Ranking de DPS da
## regra contra o da julgadora etapa 22, nas mesmas builds já
## medidas no PoB2 na régua honesta (Pinnacle, resistência
## -60, sem buff manual). Conjunto principal: holdout da
## etapa 22 (DPS pad > 0), previsão gerada aqui com o ensemble
## A (pesos-holdout.bin), que NÃO treinou nessas builds; o
## ensemble B em uso (pesos-tudo.bin) treinou também nelas e
## inflaria a julgadora aqui. Conjunto secundário: campeãs da
## etapa 22, previsão registrada na evolução (pesos-tudo,
## antes da medição) e DPS pad medido depois.
##
## Métricas, definidas antes de medir: por conjunto e tipo,
## Spearman (3 casas) e acerto de pares (1 casa) do ranking
## de DPS, regra e julgadora. Acerto de pares: pares com DPS
## real diferente; concordante vale 1, empate na previsão
## vale 0,5. Diferença julgadora menos regra > 0 =
## aprendizado além da contagem do tipo; <= 0 = não provado,
## sem trocar a régua depois. Tipo com n < 30 é declarado sem
## conclusão. Erro mediano absoluto de DPS da julgadora entra
## para contexto. A regra não tem escala de DPS: nenhum DPS é
## inventado para ela.
##
## Uso:
##   regra_simples_tipo_dano \
##     --rotulos=<rotulos-etapa22.tsv> \
##     --bin=<receitas-pad-direto.bin> \
##     --pesos=<pesos-holdout.bin> \
##     --tree=<TreeData/1_0/tree.json> \
##     --gems=<Data/Gems.lua> \
##     --campeas=<campeas.tsv> --campeas-xml-dir=<dir xmls> \
##     --out-tsv=<evidencia.tsv>
##   regra_simples_tipo_dano --detalhe=<build.xml> \
##     --tree=<tree.json> --tipo=elemental|chaos|fisico|minion
##     (lista os nós do tipo alocados e a soma, p/ conferência)
import std/[os, strutils, tables, algorithm, math, strformat, sequtils, json]

# ---------- regra simples (parte testável) ----------

type TipoDano* = enum
  tdElemental, tdChaos, tdFisico, tdMinion, tdSemTipo

proc nomeTipo*(t: TipoDano): string =
  case t
  of tdElemental: "elemental"
  of tdChaos: "chaos"
  of tdFisico: "fisico"
  of tdMinion: "minion"
  of tdSemTipo: "sem_tipo"

proc tipoPorNome*(s: string): TipoDano =
  case s
  of "elemental": tdElemental
  of "chaos": tdChaos
  of "fisico": tdFisico
  of "minion": tdMinion
  else: tdSemTipo

proc tipoPorTags*(tags: seq[string], gemType: string): TipoDano =
  ## Prioridade escrita no cabeçalho: minion, elemental, chaos,
  ## físico (tag Physical ou ataque de arma), resto sem tipo.
  if "Minion" in tags: tdMinion
  elif "Fire" in tags or "Cold" in tags or "Lightning" in tags: tdElemental
  elif "Chaos" in tags: tdChaos
  elif "Physical" in tags or gemType == "Attack": tdFisico
  else: tdSemTipo

proc termosDoTipo*(t: TipoDano): seq[string] =
  case t
  of tdElemental: @["Elemental Damage", "Fire Damage",
                    "Cold Damage", "Lightning Damage"]
  of tdChaos: @["Chaos Damage"]
  of tdFisico: @["Physical Damage"]
  of tdMinion: @["Minion Damage"]
  of tdSemTipo: @[]

proc percentualDoTipo*(stat: string, t: TipoDano): float =
  ## "12% increased Fire Damage ..." (elemental) -> 12;
  ## "Minions deal 20% increased Damage" (minion) -> 20.
  ## Linha de outro tipo ou genérica -> 0.
  let s = stat.strip()
  if t == tdMinion and s.startsWith("Minions deal "):
    let resto = s["Minions deal ".len .. ^1]
    var i = 0; var num = ""
    while i < resto.len and (resto[i] in Digits or resto[i] == '.'):
      num.add resto[i]; inc i
    if num.len > 0 and i < resto.len and resto[i] == '%' and
       resto[i + 1 .. ^1].strip().startsWith("increased Damage"):
      try: return parseFloat(num)
      except ValueError: return 0.0
    return 0.0
  var i = 0; var num = ""
  while i < s.len and (s[i] in Digits or s[i] == '.'):
    num.add s[i]; inc i
  if num.len == 0 or i >= s.len or s[i] != '%': return 0.0
  let resto = s[i + 1 .. ^1].strip()
  if not resto.startsWith("increased "): return 0.0
  let depois = resto["increased ".len .. ^1]
  for termo in termosDoTipo(t):
    if depois.startsWith(termo):
      let fim = depois[termo.len .. ^1]
      if fim.len == 0 or fim[0] notin Letters:
        try: return parseFloat(num)
        except ValueError: return 0.0
  0.0

proc somaDoTipoNo*(stats: seq[string], t: TipoDano): float =
  for st in stats: result += percentualDoTipo(st, t)

type Pontuacao* = object
  soma*: float
  nosAlocados*: int
  nosDoTipo*: int
  nosForaCatalogo*: int

proc pontuarBuild*(nos: seq[int],
                   catalogo: Table[int, array[4, float]],
                   t: TipoDano): Pontuacao =
  ## catalogo[id] = soma por tipo, na ordem do enum (sem_tipo fora).
  result.nosAlocados = nos.len
  for n in nos:
    if n in catalogo:
      if t != tdSemTipo:
        let v = catalogo[n][ord(t)]
        if v > 0:
          result.soma += v
          inc result.nosDoTipo
    else:
      inc result.nosForaCatalogo

# ---------- métricas de ranking (parte testável) ----------

proc mediana*(v: seq[float]): float =
  if v.len == 0: return -1
  let s = v.sorted
  if s.len mod 2 == 1: s[s.len div 2]
  else: (s[s.len div 2 - 1] + s[s.len div 2]) / 2

proc ranks*(v: seq[float]): seq[float] =
  var ord = toSeq(0 ..< v.len)
  ord.sort(proc(a, b: int): int = cmp(v[a], v[b]))
  result = newSeq[float](v.len)
  var i = 0
  while i < v.len:
    var j = i
    while j + 1 < v.len and v[ord[j + 1]] == v[ord[i]]: inc j
    let r = (i + j).float / 2 + 1
    for k in i .. j: result[ord[k]] = r
    i = j + 1

proc spearman*(a, b: seq[float]): float =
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

proc acertoPares*(previsto, real: seq[float]): tuple[acerto: float, pares: int] =
  ## Pares com DPS real diferente; empate na previsão vale 0,5.
  var pontos = 0.0
  for i in 0 ..< real.len:
    for j in i + 1 ..< real.len:
      if real[i] == real[j]: continue
      inc result.pares
      let dReal = cmp(real[i], real[j])
      let dPrev = cmp(previsto[i], previsto[j])
      if dPrev == 0: pontos += 0.5
      elif dPrev == dReal: pontos += 1.0
  result.acerto = if result.pares > 0: pontos / result.pares.float else: -1

proc erroMedianoAbs*(previsto, real: seq[float]): float =
  var errs: seq[float]
  for i in 0 ..< real.len:
    if real[i] > 0 and previsto[i] > 0:
      errs.add abs(previsto[i] - real[i]) / real[i]
  mediana(errs)

# ---------- catálogos locais ----------

type NoCatalogo = object
  nome: string
  stats: seq[string]
  somas: array[4, float]  # por tipo, na ordem do enum

proc carregarArvore(path: string): Table[int, NoCatalogo] =
  let raiz = parseFile(path)
  for _, no in raiz["nodes"]:
    if "skill" notin no: continue
    var stats: seq[string]
    if "stats" in no:
      for st in no["stats"]: stats.add st.getStr()
    let id = no["skill"].getInt()
    var somas: array[4, float]
    for t in [tdElemental, tdChaos, tdFisico, tdMinion]:
      somas[ord(t)] = somaDoTipoNo(stats, t)
    result[id] = NoCatalogo(
      nome: if "name" in no: no["name"].getStr() else: "",
      stats: stats, somas: somas)

proc carregarTiposSkill(path: string): Table[string, TipoDano] =
  ## Nome da gema -> tipo de dano, pela prioridade do cabeçalho.
  ## Nome repetido (variantes): vale o primeiro tipo com dano
  ## declarado; sem_tipo só se nenhuma variante declarar.
  var atual, gemType = ""
  for linha in readFile(path).splitLines():
    let t = linha.strip()
    if t.startsWith("name = \""):
      let fim = t.find('"', 8)
      if fim > 8: atual = t[8 ..< fim]
    elif t.startsWith("gemType = \""):
      gemType = t.split('"')[1]
    elif t.startsWith("tagString = \"") and atual.len > 0:
      let tags = t.split('"')[1].split(',').mapIt(it.strip())
      let tipo = tipoPorTags(tags, gemType)
      if atual notin result or result[atual] == tdSemTipo:
        result[atual] = tipo
      atual = ""; gemType = ""

proc nosDoXml(path: string): seq[int] =
  let xml = readFile(path)
  let ni = xml.find("nodes=\"")
  if ni < 0: return
  let fim = xml.find('"', ni + 7)
  for tok in xml[ni + 7 ..< fim].split(','):
    let t = tok.strip()
    if t.len > 0:
      try: result.add parseInt(t)
      except ValueError: discard

# ---------- julgadora etapa 22 (ensemble, sem retreinar) ----------
# Mesmo forward de avaliar_etapa22.nim: 5 redes 8994->256->128->2,
# GELU, saída log1p de DPS/EHP pad. Só gera previsão.

type Rede = object
  w1, b1, w2, b2, w3, b3: seq[float32]

proc carregarPesos(path: string): seq[Rede] =
  let buf = readFile(path)
  doAssert buf[0 ..< 5] == "TNIM1", path
  var pos = 5
  proc u32(): int =
    var v: int32; copyMem(addr v, unsafeAddr buf[pos], 4)
    pos += 4; int(v)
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
      b1: tab["net" & $i & ".l1.bias"], w2: tab["net" & $i & ".l2.weight"],
      b2: tab["net" & $i & ".l2.bias"], w3: tab["net" & $i & ".l3.weight"],
      b3: tab["net" & $i & ".l3.bias"])

proc gelu(x: float32): float32 =
  0.5'f32 * x * (1 + tanh(0.79788456'f32 * (x + 0.044715'f32 * x * x * x)))

proc preverDps(redes: seq[Rede], idx: seq[int32],
               val: seq[float32]): float =
  var soma = 0.0
  for rede in redes:
    var h1 = rede.b1
    for p in 0 ..< idx.len:
      let base = idx[p].int * 256; let v = val[p]
      for j in 0 ..< 256: h1[j] += v * rede.w1[base + j]
    for j in 0 ..< 256: h1[j] = gelu(h1[j])
    var h2 = rede.b2
    for a in 0 ..< 256:
      let base = a * 128; let v = h1[a]
      for j in 0 ..< 128: h2[j] += v * rede.w2[base + j]
    for j in 0 ..< 128: h2[j] = gelu(h2[j])
    var o0 = rede.b3[0].float
    for a in 0 ..< 128: o0 += h2[a].float * rede.w3[a * 2].float
    soma += o0
  exp(soma / redes.len.float) - 1

# ---------- conjuntos e comparação ----------

type Build = object
  conjunto, nome, grupo, skill, origem: string
  tipo: TipoDano
  pont: Pontuacao
  dpsReal, dpsPrev: float

proc relatar(nome: string, builds: seq[Build]) =
  var regra, julg, real: seq[float]
  for b in builds:
    regra.add b.pont.soma; julg.add b.dpsPrev; real.add b.dpsReal
  let spR = spearman(regra, real); let spJ = spearman(julg, real)
  let (apR, pares) = acertoPares(regra, real)
  let (apJ, _) = acertoPares(julg, real)
  echo &"{nome}: n={builds.len} pares={pares}"
  if regra.allIt(it == regra[0]):
    echo &"  regra    spearman=indefinido (soma igual em todas) " &
         &"pares={apR * 100:.1f}%"
  else:
    echo &"  regra    spearman={spR:.3f} pares={apR * 100:.1f}%"
  echo &"  julgadora spearman={spJ:.3f} pares={apJ * 100:.1f}% " &
       &"erro_mediano_abs={erroMedianoAbs(julg, real) * 100:.1f}%"
  if regra.allIt(it == regra[0]):
    echo &"  diferenca julgadora-regra spearman=indefinido " &
         &"pares={(apJ - apR) * 100:.1f}pp" &
         (if builds.len < 30: "  [n<30: sem conclusao]" else: "")
  else:
    echo &"  diferenca julgadora-regra spearman={spJ - spR:.3f} " &
         &"pares={(apJ - apR) * 100:.1f}pp" &
         (if builds.len < 30: "  [n<30: sem conclusao]" else: "")

when isMainModule:
  var args = initTable[string, string]()
  for a in commandLineParams():
    if a.startsWith("--") and '=' in a:
      let p = a[2 .. ^1].split('=', 1)
      args[p[0]] = p[1]
  if "detalhe" in args:
    let arvore = carregarArvore(args["tree"])
    let tipo = tipoPorNome(args.getOrDefault("tipo", "elemental"))
    var soma = 0.0; var cnt = 0
    for n in nosDoXml(args["detalhe"]):
      if n in arvore and tipo != tdSemTipo and
         arvore[n].somas[ord(tipo)] > 0:
        echo &"no {n} {arvore[n].nome}: {arvore[n].stats.join(\" | \")} " &
             &"-> {arvore[n].somas[ord(tipo)]:.1f}"
        soma += arvore[n].somas[ord(tipo)]; inc cnt
    echo &"tipo={nomeTipo(tipo)} nos_do_tipo={cnt} soma_tipo={soma:.1f}"
    quit(0)
  for k in ["rotulos", "bin", "pesos", "tree", "gems", "campeas",
            "campeas-xml-dir", "out-tsv"]:
    if k notin args:
      echo "falta --", k, "=<caminho> (ver cabeçalho do arquivo)"
      quit(1)
  let arvore = carregarArvore(args["tree"])
  var catalogo = initTable[int, array[4, float]]()
  var nosPorTipo: array[4, int]
  for id, no in arvore:
    catalogo[id] = no.somas
    for t in [tdElemental, tdChaos, tdFisico, tdMinion]:
      if no.somas[ord(t)] > 0: inc nosPorTipo[ord(t)]
  echo &"catalogo: nos={arvore.len} com_dano_elemental={nosPorTipo[0]} " &
       &"chaos={nosPorTipo[1]} fisico={nosPorTipo[2]} minion={nosPorTipo[3]}"
  let tiposSkill = carregarTiposSkill(args["gems"])
  echo &"catalogo_gemas: skills={tiposSkill.len}"
  proc classificar(skill: string): TipoDano =
    tiposSkill.getOrDefault(skill, tdSemTipo)

  # conjunto principal: holdout etapa 22, DPS pad > 0
  type Rot = object
    path, grupo, skill, origem: string
    dpsPad: float
    holdout: int
  var rots: seq[Rot]
  for linha in readFile(args["rotulos"]).splitLines():
    if linha.len == 0 or linha.startsWith("idx_v23"): continue
    let c = linha.split('\t')
    rots.add Rot(path: c[1], grupo: c[2], skill: c[3], origem: c[4],
      dpsPad: parseFloat(c[8]), holdout: parseInt(c[10]))
  # receitas bin alinhado aos rótulos; só extrai linhas do holdout
  let raw = readFile(args["bin"])
  doAssert raw[0 ..< 7] == "RECIPE1"
  proc getI32(off: int): int =
    var v: int32; copyMem(addr v, unsafeAddr raw[off], 4); int(v)
  let n = getI32(11); let dim = getI32(15)
  doAssert n == rots.len, "rotulos e bin desalinhados"
  echo &"bin: n={n} dim={dim}"
  let redes = carregarPesos(args["pesos"])
  var builds: seq[Build]
  var semXml = 0
  for i, r in rots:
    if r.holdout != 1 or r.dpsPad <= 0: continue
    if not fileExists(r.path):
      inc semXml; continue
    var idx: seq[int32]; var val: seq[float32]
    let base = 23 + i * dim * 4
    for j in 0 ..< dim:
      var v: float32
      copyMem(addr v, unsafeAddr raw[base + j * 4], 4)
      if v != 0: idx.add int32(j); val.add v
    let tipo = classificar(r.skill)
    builds.add Build(conjunto: "holdout-etapa22",
      nome: r.path.extractFilename(), grupo: r.grupo, skill: r.skill,
      origem: r.origem, tipo: tipo,
      pont: pontuarBuild(nosDoXml(r.path), catalogo, tipo),
      dpsReal: r.dpsPad, dpsPrev: preverDps(redes, idx, val))
  echo &"holdout: builds={builds.len} sem_xml={semXml}"

  # conjunto secundário: campeãs etapa 22, previsão registrada
  var campeas: seq[Build]
  for linha in readFile(args["campeas"]).splitLines():
    if linha.len == 0 or linha.startsWith("grupo\t"): continue
    let c = linha.split('\t')
    # grupo perfil ancora skill dps_pred ehp_pred dps_orig ehp_orig
    # dps_pad ehp_pad ok_orig ok_pad xml
    if c[11] != "true": continue
    let dpsPad = parseFloat(c[8])
    if dpsPad <= 0: continue
    let xmlPath = args["campeas-xml-dir"] / c[12]
    if not fileExists(xmlPath): continue
    let tipo = classificar(c[3])
    campeas.add Build(conjunto: "campeas-etapa22", nome: c[12],
      grupo: c[0], skill: c[3], origem: "campea22-" & c[1],
      tipo: tipo,
      pont: pontuarBuild(nosDoXml(xmlPath), catalogo, tipo),
      dpsReal: dpsPad, dpsPrev: parseFloat(c[4]))
  echo &"campeas: builds={campeas.len}"

  for (nome, conjunto) in [("holdout-etapa22", builds),
                           ("campeas-etapa22", campeas)]:
    echo &"== {nome}: todo={conjunto.len}"
    for t in [tdElemental, tdChaos, tdFisico, tdMinion, tdSemTipo]:
      let doTipo = conjunto.filterIt(it.tipo == t)
      let somaZero = doTipo.filterIt(it.pont.soma == 0).len
      echo &"   tipo {nomeTipo(t)}: n={doTipo.len} soma_zero={somaZero}"
      if doTipo.len >= 3:
        relatar(nome & " " & nomeTipo(t), doTipo)
    relatar(nome & " todo (secundario)", conjunto)

  var tsv = "conjunto\tbuild\tgrupo\tskill\ttipo_dano\tnos_alocados\t" &
    "nos_do_tipo\tnos_fora_catalogo\tsoma_tipo\tdps_medido\t" &
    "dps_previsto_julgadora\torigem\n"
  for b in builds & campeas:
    tsv.add &"{b.conjunto}\t{b.nome}\t{b.grupo}\t{b.skill}\t" &
      &"{nomeTipo(b.tipo)}\t{b.pont.nosAlocados}\t{b.pont.nosDoTipo}\t" &
      &"{b.pont.nosForaCatalogo}\t{b.pont.soma:.1f}\t{b.dpsReal:.1f}\t" &
      &"{b.dpsPrev:.1f}\t{b.origem}\n"
  writeFile(args["out-tsv"], tsv)
  echo "tsv: ", args["out-tsv"], " linhas=", builds.len + campeas.len
