## Spirit Walker jogavel: camada defensiva obrigatoria sobre a
## campea de 243142 DPS / 5770 EHP / Spirit corrigido +78
## (rodada julgadora-ascendencias-fracas, 2026-12-31).
##
## Criterio de jogavel declarado ANTES de medir (pedido refinado
## nota 88/100, 0 graves): camada defensiva presente (pelo menos
## uma de Ghost Dance, Convalescence, Pain Offering, gema e grupo
## ligados), Spirit corrigido >= 0 e EHP medido >= 15000, tudo
## medido no PoB2 na regua honesta (medir_distancia). Previsao da
## julgadora e filtro, nunca resultado.
##
## Modos:
##   teste
##   variantes --campea=<xml> --out=<dir>
##     Gera base + 3 pecas sozinhas + 3 pares + trio (8 XMLs),
##     candidatos.tsv (formato do evoluir_sementes analisar,
##     pred=0 declarado: sem julgadora nesta etapa) e
##     lista-medicao.tsv para o medir_distancia. Cada peca entra
##     como grupo novo no fim do SkillSet ativo, gema nivel 20
##     qualidade 20 sozinha no grupo (isolamento limpo, sem
##     suporte de confusao); gemId/skillId/variantId copiados do
##     material local existente (Ghost Dance de
##     ascendencia-ritualist.xml, Convalescence de
##     ascendencia-lich.xml, Pain Offering de foco-infernalist.xml,
##     todos em montadora/builds-xml).
##   pais --tsvs=<campeas.tsv,...> --dirs=<dir,...> --out=<dir>
##        [--n=7]
##     Escolhe pais da proxima geracao entre medidos com camada
##     defensiva e Spirit corrigido >= 0: fronteira de Pareto
##     DPS x EHP amostrada de forma espalhada (extremos incluidos);
##     se a fronteira tiver menos de n, completa por
##     ln(DPS)+1,5*ln(EHP). Copia os XMLs para --out.
##   fronteira --tsvs=<campeas.tsv,...> --dirs=<dir,...>
##             --out=<tsv> [--base-dps=243142 --base-ehp=5770]
##     Junta todas as candidatas medidas (dedupe por id), marca
##     camada/pecas pelo XML, jogavel pelo criterio declarado e
##     fronteira de Pareto entre camada+Spirit>=0; imprime o
##     resumo com percentuais de 1 casa decimal.
import std/[os, strutils, tables, algorithm, math, sets, sequtils]

const pecasDefensivas* = ["Ghost Dance", "Convalescence",
                          "Pain Offering"]
const ehpJogavel* = 15000

proc attr(s, nome: string): string =
  let chave = nome & "=\""
  let i = s.find(chave)
  if i < 0: return ""
  let j = s.find('"', i + chave.len)
  if j < 0: return ""
  s[i + chave.len ..< j]

proc pecasPresentes*(xml: string): seq[string] =
  ## Pecas defensivas com gema ligada dentro de grupo ligado.
  var pos = 0
  while true:
    let s = xml.find("<Skill ", pos)
    if s < 0: break
    let e = xml.find("</Skill>", s)
    if e < 0: break
    let bloco = xml[s ..< e]
    let tagFim = bloco.find('>')
    if tagFim >= 0 and attr(bloco[0 ..< tagFim], "enabled") != "false":
      var gp = 0
      while true:
        let gi = bloco.find("<Gem ", gp)
        if gi < 0: break
        let gf = bloco.find("/>", gi)
        if gf < 0: break
        let tag = bloco[gi ..< gf + 2]
        let nome = attr(tag, "nameSpec")
        if nome in pecasDefensivas and
           attr(tag, "enabled") != "false" and nome notin result:
          result.add nome
        gp = gf + 2
    pos = e + 8

proc temCamada*(xml: string): bool = pecasPresentes(xml).len > 0

proc grupoDaPeca(nome: string): string =
  let gem = case nome
    of "Ghost Dance":
      "<Gem variantId=\"GhostDance\" skillId=\"GhostDancePlayer\" " &
      "corrupted=\"false\" nameSpec=\"Ghost Dance\" count=\"1\" " &
      "enabled=\"true\" enableGlobal2=\"true\" " &
      "statSetIndex=\"nil\" statSetIndexCalcs=\"nil\" level=\"20\" " &
      "enableGlobal1=\"true\" " &
      "gemId=\"Metadata/Items/Gems/SkillGemGhostDance\" " &
      "corruptLevel=\"0\" quality=\"20\"/>"
    of "Convalescence":
      "<Gem corruptLevel=\"0\" corrupted=\"nil\" count=\"1\" " &
      "enableGlobal1=\"true\" enableGlobal2=\"true\" " &
      "enabled=\"true\" " &
      "gemId=\"Metadata/Items/Gem/SkillGemConvalescence\" " &
      "level=\"20\" nameSpec=\"Convalescence\" quality=\"20\" " &
      "skillId=\"ConvalescencePlayer\" " &
      "variantId=\"Convalescence\"/>"
    else:
      "<Gem gemId=\"Metadata/Items/Gems/SkillGemPainOffering\" " &
      "skillId=\"PainOfferingPlayer\" nameSpec=\"Pain Offering\" " &
      "level=\"20\" quality=\"20\" enabled=\"true\" count=\"1\"/>"
  "\t\t\t<Skill mainActiveSkillCalcs=\"nil\" enabled=\"true\" " &
  "mainActiveSkill=\"nil\" label=\"\" includeInFullDPS=\"false\">\n" &
  "\t\t\t\t" & gem & "\n\t\t\t</Skill>\n"

proc inserirPecas*(xml: string, pecas: seq[string]): string =
  ## Insere os grupos no fim do SkillSet (nao desloca o grupo
  ## principal). Sem SkillSet, antes de </Skills>.
  var blocos = ""
  for p in pecas: blocos.add grupoDaPeca(p)
  let ss = xml.find("</SkillSet>")
  if ss >= 0:
    return xml[0 ..< ss] & blocos & xml[ss .. ^1]
  let sk = xml.find("</Skills>")
  if sk >= 0:
    return xml[0 ..< sk] & blocos & xml[sk .. ^1]
  xml

proc pct*(novo, base: int): float =
  if base == 0: 0.0
  else: (novo.float - base.float) / base.float * 100.0

proc fmtPct*(x: float): string =
  (if x > 0: "+" else: "") & x.formatFloat(ffDecimal, 1) & "%"

# ---------- variantes -------------------------------------------

proc variantes(args: Table[string, string]) =
  let campea = readFile(args["campea"])
  let outDir = args["out"]
  createDir(outDir)
  let combos: seq[tuple[id, rotulo: string, pecas: seq[string]]] = @[
    ("sw-base", "base sem camada", @[]),
    ("sw-ghost-dance", "Ghost Dance", @["Ghost Dance"]),
    ("sw-convalescence", "Convalescence", @["Convalescence"]),
    ("sw-pain-offering", "Pain Offering", @["Pain Offering"]),
    ("sw-gd-conv", "Ghost Dance+Convalescence",
     @["Ghost Dance", "Convalescence"]),
    ("sw-gd-po", "Ghost Dance+Pain Offering",
     @["Ghost Dance", "Pain Offering"]),
    ("sw-conv-po", "Convalescence+Pain Offering",
     @["Convalescence", "Pain Offering"]),
    ("sw-trio", "Ghost Dance+Convalescence+Pain Offering",
     @["Ghost Dance", "Convalescence", "Pain Offering"])]
  var cand = "id\tsemente\tgeracao\tpai\toperadores\tmudancas\t" &
             "pred_dps\tpred_ehp\tdesvio\tfitness\tarquivo\n"
  var lista = "grupo\torigem\tid\tcaminho\n"
  for c in combos:
    let arquivo = c.id & ".xml"
    writeFile(outDir / arquivo, inserirPecas(campea, c.pecas))
    cand.add [c.id, "spirit-walker", "0", "campea-atual.xml",
              "camada:" & c.rotulo, $c.pecas.len, "0", "0", "0",
              "0", arquivo].join("\t") & "\n"
    lista.add ["variante", "spirit-walker", c.id,
               absolutePath(outDir / arquivo)].join("\t") & "\n"
  writeFile(outDir / "candidatos.tsv", cand)
  writeFile(outDir / "lista-medicao.tsv", lista)
  echo "variantes=", combos.len, " out=", outDir

# ---------- leitura de campeas.tsv (formato analisar) -----------

type Medida = object
  id, pai, operadores, arquivo, dir: string
  geracao, dps, ehp, spirit: int
  pecas: seq[string]

proc lerMedidas(tsvs, dirs: seq[string]): seq[Medida] =
  var vistos = initHashSet[string]()
  for path in tsvs:
    let linhas = readFile(path).splitLines()
    for linha in linhas[1 .. ^1]:
      if linha.strip().len == 0: continue
      let c = linha.split('\t')
      if c.len < 17 or c[0] in vistos: continue
      vistos.incl c[0]
      var m = Medida(id: c[0], pai: c[3], operadores: c[4],
                     arquivo: c[16])
      try: m.geracao = parseInt(c[2])
      except ValueError: m.geracao = 0
      m.dps = parseInt(c[9]); m.ehp = parseInt(c[10])
      m.spirit = parseInt(c[11])
      for d in dirs:
        if fileExists(d / m.arquivo):
          m.dir = d
          m.pecas = pecasPresentes(readFile(d / m.arquivo))
          break
      result.add m

proc elegivel(m: Medida): bool =
  m.pecas.len > 0 and m.spirit >= 0 and m.dps > 0

proc fronteiraPareto(ms: seq[Medida]): seq[Medida] =
  ## Nao dominados em (DPS, EHP), ordenados por EHP crescente.
  for m in ms:
    var dominado = false
    for o in ms:
      if o.id != m.id and o.dps >= m.dps and o.ehp >= m.ehp and
         (o.dps > m.dps or o.ehp > m.ehp):
        dominado = true; break
    if not dominado: result.add m
  result.sort(proc(a, b: Medida): int =
    if a.ehp != b.ehp: cmp(a.ehp, b.ehp) else: cmp(b.dps, a.dps))
  # mesmo EHP: fica so o maior DPS (primeiro apos ordenar desc)
  var limpa: seq[Medida]
  for m in result:
    if limpa.len > 0 and limpa[^1].ehp == m.ehp: continue
    limpa.add m
  limpa

proc scoreDefesa(m: Medida): float =
  ln(max(1, m.dps).float) + 1.5 * ln(max(1, m.ehp).float)

# ---------- pais -------------------------------------------------

proc pais(args: Table[string, string]) =
  let ms = lerMedidas(args["tsvs"].split(','),
                      args["dirs"].split(','))
  let n = parseInt(args.getOrDefault("n", "7"))
  let eleg = ms.filterIt(it.elegivel)
  doAssert eleg.len > 0, "sem elegiveis (camada+Spirit>=0)"
  let front = fronteiraPareto(eleg)
  var escolhidos: seq[Medida]
  if front.len <= n:
    escolhidos = front
  else:
    for i in 0 ..< n:
      let idx = i * (front.len - 1) div (n - 1)
      if front[idx] notin escolhidos: escolhidos.add front[idx]
  if escolhidos.len < n:
    var resto = eleg.filterIt(it notin escolhidos)
    resto.sort(proc(a, b: Medida): int =
      cmp(scoreDefesa(b), scoreDefesa(a)))
    for m in resto:
      if escolhidos.len >= n: break
      escolhidos.add m
  let outDir = args["out"]
  createDir(outDir)
  for m in escolhidos:
    doAssert m.dir.len > 0, "xml nao encontrado: " & m.arquivo
    copyFile(m.dir / m.arquivo, outDir / m.arquivo)
    echo "pai ", m.id, " dps=", m.dps, " ehp=", m.ehp,
         " spirit=", m.spirit, " pecas=", m.pecas.join("+")
  echo "pais=", escolhidos.len, " elegiveis=", eleg.len,
       " fronteira=", front.len, " out=", outDir

# ---------- fronteira / resumo -----------------------------------

proc fronteira(args: Table[string, string]) =
  let ms = lerMedidas(args["tsvs"].split(','),
                      args["dirs"].split(','))
  let baseDps = parseInt(args.getOrDefault("base-dps", "243142"))
  let baseEhp = parseInt(args.getOrDefault("base-ehp", "5770"))
  let eleg = ms.filterIt(it.elegivel)
  let front = fronteiraPareto(eleg)
  let frontIds = front.mapIt(it.id).toHashSet()
  var ordenadas = ms
  ordenadas.sort(proc(a, b: Medida): int =
    if a.ehp != b.ehp: cmp(b.ehp, a.ehp) else: cmp(b.dps, a.dps))
  var tsv = "id\tgeracao\tpai\toperadores\tpecas\tdps\tehp\t" &
    "spirit_corrigido\tdps_vs_base_pct\tehp_vs_base_pct\t" &
    "jogavel\tfronteira\tarquivo\n"
  for m in ordenadas:
    let jogavel = m.elegivel and m.ehp >= ehpJogavel
    tsv.add [m.id, $m.geracao, m.pai, m.operadores,
             if m.pecas.len > 0: m.pecas.join("+") else: "-",
             $m.dps, $m.ehp, $m.spirit,
             pct(m.dps, baseDps).formatFloat(ffDecimal, 1),
             pct(m.ehp, baseEhp).formatFloat(ffDecimal, 1),
             $jogavel, $(m.id in frontIds), m.arquivo].join("\t") &
            "\n"
  writeFile(args["out"], tsv)
  echo "medidas=", ms.len, " elegiveis(camada+Spirit>=0)=",
       eleg.len, " fronteira=", front.len
  echo "fronteira dano x defesa (EHP crescente):"
  for m in front:
    echo "  ", m.id, " dps=", m.dps, " (", fmtPct(pct(m.dps, baseDps)),
         ") ehp=", m.ehp, " (", fmtPct(pct(m.ehp, baseEhp)),
         ") spirit=", m.spirit, " pecas=", m.pecas.join("+"),
         if m.ehp >= ehpJogavel: " JOGAVEL" else: ""
  let jogaveis = eleg.filterIt(it.ehp >= ehpJogavel)
  if jogaveis.len > 0:
    var campea = jogaveis[0]
    for m in jogaveis:
      if m.dps > campea.dps: campea = m
    echo "CAMPEA JOGAVEL ", campea.id, " dps=", campea.dps, " (",
         fmtPct(pct(campea.dps, baseDps)), ") ehp=", campea.ehp,
         " (", fmtPct(pct(campea.ehp, baseEhp)), ") spirit=",
         campea.spirit, " pecas=", campea.pecas.join("+"),
         " arquivo=", campea.arquivo
  else:
    var teto = eleg[0]
    for m in eleg:
      if m.ehp > teto.ehp: teto = m
    echo "SEM JOGAVEL: maior EHP com camada+Spirit>=0 = ", teto.ehp,
         " (", teto.id, ", dps=", teto.dps, ", spirit=",
         teto.spirit, ") abaixo do criterio ", ehpJogavel

# ---------- teste ------------------------------------------------

proc teste() =
  var n = 0
  template ok(cond: bool, nome: string) =
    inc n
    if not cond: echo "FALHOU ", nome; quit(1)
  let base = "<PathOfBuilding2><Skills><SkillSet id=\"1\">" &
    "<Skill enabled=\"true\"><Gem nameSpec=\"Wolf Pack\" " &
    "enabled=\"true\"/></Skill></SkillSet></Skills>" &
    "</PathOfBuilding2>"
  ok(pecasPresentes(base).len == 0, "base sem camada")
  let comGd = inserirPecas(base, @["Ghost Dance"])
  ok(pecasPresentes(comGd) == @["Ghost Dance"], "insere Ghost Dance")
  ok(comGd.find("Wolf Pack") < comGd.find("Ghost Dance"),
     "grupo novo no fim, principal nao desloca")
  let trio = inserirPecas(base, @["Ghost Dance", "Convalescence",
                                  "Pain Offering"])
  ok(pecasPresentes(trio).len == 3, "trio presente")
  let desligada = trio.replace(
    "nameSpec=\"Ghost Dance\" count=\"1\" enabled=\"true\"",
    "nameSpec=\"Ghost Dance\" count=\"1\" enabled=\"false\"")
  ok("Ghost Dance" notin pecasPresentes(desligada),
     "gema desligada nao conta")
  ok(abs(pct(15000, 10000) - 50.0) < 0.001, "pct +50")
  ok(abs(pct(5000, 10000) + 50.0) < 0.001, "pct -50")
  ok(fmtPct(12.34) == "+12.3%", "fmtPct positivo 1 casa")
  ok(fmtPct(-12.36) == "-12.4%", "fmtPct negativo 1 casa")
  let a = Medida(id: "a", dps: 100, ehp: 5000, spirit: 0,
                 pecas: @["Ghost Dance"])
  let b = Medida(id: "b", dps: 80, ehp: 9000, spirit: 0,
                 pecas: @["Ghost Dance"])
  let c = Medida(id: "c", dps: 70, ehp: 8000, spirit: 0,
                 pecas: @["Ghost Dance"])
  let d = Medida(id: "d", dps: 200, ehp: 20000, spirit: -1,
                 pecas: @["Ghost Dance"])
  ok(a.elegivel and not d.elegivel, "elegivel exige Spirit>=0")
  let front = fronteiraPareto(@[a, b, c])
  ok(front.len == 2 and front[0].id == "a" and front[1].id == "b",
     "pareto remove dominado e ordena por EHP")
  ok(ehpJogavel == 15000, "criterio EHP declarado")
  echo "teste spirit_walker_jogavel: ", n, "/", n, " ok"

when isMainModule:
  if paramCount() >= 1 and paramStr(1) == "teste":
    teste(); quit(0)
  if paramCount() < 1:
    echo "uso: spirit_walker_jogavel teste|variantes|pais|fronteira --chave=valor"
    quit(1)
  var args = initTable[string, string]()
  for i in 2 .. paramCount():
    let p = paramStr(i)
    if p.startsWith("--") and '=' in p:
      let kv = p[2 .. ^1].split('=', 1)
      args[kv[0]] = kv[1]
  case paramStr(1)
  of "variantes": variantes(args)
  of "pais": pais(args)
  of "fronteira": fronteira(args)
  else:
    echo "modo desconhecido: ", paramStr(1); quit(1)
