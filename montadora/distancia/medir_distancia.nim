## Mede builds no PoB2 headless na regua honesta do projeto:
## enemyIsBoss=Pinnacle, resistancePenalty=-60 (endgame), nenhuma
## condicao/multiplicador/buff manual; mantem so as recompensas de
## quest do ConfigSet ativo. Mesma padronizacao de
## montadora/tools/medir_builds_reais.nim, com uma diferenca: aqui
## sai tambem o Spirit nao reservado (spiritUnreserved da ponte Lua)
## e so a configuracao padronizada e medida.
##
## Correcao de Spirit da campanha (2026-12-31): os 100 de Spirit
## das tres caveiras (30+30+40) sao nos de quest na arvore 1_0
## (14354=+30, 46213=+30, 55625=+40). Build de arvore antiga sem
## esses nos perde os 100 na medicao, embora em jogo o personagem
## tenha a campanha completa. Formula declarada:
##   Spirit corrigido = Spirit medido +
##     (100 - soma dos nos de quest de Spirit alocados),
##   com piso de correcao 0 e teto 100; build com os 3 nos
##   recebe correcao 0. DPS/EHP nao mudam com a correcao.
##
## Uso: medir_distancia <repoRootComPob2> <lista.tsv> <saida.tsv>
##   lista.tsv: grupo \t origem \t id \t caminho_do_xml
##   saida.tsv: 1 linha por build da lista, falha declarada com motivo.
##   medir_distancia teste
import std/[os, json, strutils]
import ../../src/pob_lua_host

proc attrVal(tag, attr: string): string =
  let needle = attr & "=\""
  var i = tag.find(needle)
  if i < 0: return ""
  i += needle.len
  let j = tag.find('"', i)
  if j < 0: return ""
  tag[i ..< j]

proc padronizar(xml: string): string =
  ## Troca a secao <Config> inteira pela padronizada, preservando
  ## quest inputs do ConfigSet ativo (identico a medir_builds_reais).
  let cfgStart = xml.find("<Config")
  if cfgStart < 0: return xml
  let cfgEndTag = "</Config>"
  let cfgEnd = xml.find(cfgEndTag, cfgStart)
  if cfgEnd < 0: return xml
  let cfg = xml[cfgStart ..< cfgEnd + cfgEndTag.len]
  let activeId = attrVal(cfg[0 ..< cfg.find('>')], "activeConfigSet")
  var setBlock = cfg
  var pos = 0
  while true:
    let s = cfg.find("<ConfigSet", pos)
    if s < 0: break
    let e = cfg.find("</ConfigSet>", s)
    if e < 0: break
    let head = cfg[s ..< cfg.find('>', s)]
    if activeId.len == 0 or attrVal(head, "id") == activeId:
      setBlock = cfg[s ..< e]
      break
    pos = e + 1
  var quests: seq[string] = @[]
  var seen: seq[string] = @[]
  var p = 0
  while true:
    let s = setBlock.find("<Input", p)
    if s < 0: break
    let e = setBlock.find("/>", s)
    if e < 0: break
    let el = setBlock[s ..< e + 2]
    let nome = attrVal(el, "name")
    if nome.startsWith("quest") and nome notin seen:
      seen.add nome
      quests.add el
    p = e + 2
  var novo = "<Config activeConfigSet=\"1\">\n" &
    "\t\t<ConfigSet id=\"1\" title=\"Padronizada\">\n" &
    "\t\t\t<Input name=\"resistancePenalty\" number=\"-60\"/>\n" &
    "\t\t\t<Input name=\"enemyIsBoss\" string=\"Pinnacle\"/>\n"
  for q in quests:
    novo.add("\t\t\t" & q & "\n")
  novo.add("\t\t</ConfigSet>\n\t</Config>")
  xml[0 ..< cfgStart] & novo & xml[cfgEnd + cfgEndTag.len .. ^1]

const nosQuestSpirit = [(14354, 30), (46213, 30), (55625, 40)]

proc somaNosQuestSpirit(xml: string): int =
  ## Soma os nos de quest de Spirit alocados no Spec ativo.
  ## Spec ativo: id igual ao activeSpec da arvore/build; sem
  ## activeSpec, o primeiro Spec com nodes=.
  var activeSpec = ""
  let ti = xml.find("<Tree")
  if ti >= 0:
    let fim = xml.find('>', ti)
    if fim >= 0: activeSpec = attrVal(xml[ti ..< fim], "activeSpec")
  if activeSpec.len == 0:
    let bi = xml.find("<Build")
    if bi >= 0:
      let fim = xml.find('>', bi)
      if fim >= 0: activeSpec = attrVal(xml[bi ..< fim], "activeSpec")
  var nodesTxt = ""
  var pos = 0
  while true:
    let si = xml.find("<Spec", pos)
    if si < 0: break
    let fim = xml.find('>', si)
    if fim < 0: break
    let tag = xml[si ..< fim]
    let nodes = attrVal(tag, "nodes")
    if nodes.len > 0:
      if activeSpec.len == 0 or attrVal(tag, "id") == activeSpec:
        nodesTxt = nodes
        break
      if nodesTxt.len == 0: nodesTxt = nodes
    pos = fim + 1
  if nodesTxt.len == 0: return 0
  var alocados: seq[int]
  for tok in nodesTxt.split(','):
    let t = tok.strip()
    if t.len > 0:
      try: alocados.add parseInt(t)
      except ValueError: discard
  for (no, valor) in nosQuestSpirit:
    if no in alocados: result += valor

proc correcaoSpirit(xml: string): int =
  ## 100 da campanha menos o que os nos de quest ja contam,
  ## piso 0 e teto 100.
  result = 100 - somaNosQuestSpirit(xml)
  if result < 0: result = 0
  if result > 100: result = 100

proc teste() =
  var n = 0
  template ok(cond: bool, nome: string) =
    inc n
    if not cond: echo "FALHOU ", nome; quit(1)
  let xml = "<PathOfBuilding2><Build className=\"Witch\"/>" &
    "<Config activeConfigSet=\"2\">" &
    "<ConfigSet id=\"1\"><Input name=\"questA\" boolean=\"true\"/>" &
    "<Input name=\"enemyIsBoss\" string=\"None\"/></ConfigSet>" &
    "<ConfigSet id=\"2\"><Input name=\"questB\" boolean=\"true\"/>" &
    "<Input name=\"conditionShock\" boolean=\"true\"/>" &
    "<Input name=\"resistancePenalty\" number=\"0\"/></ConfigSet>" &
    "</Config><Skills/></PathOfBuilding2>"
  let pad = padronizar(xml)
  ok("enemyIsBoss\" string=\"Pinnacle\"" in pad, "boss Pinnacle")
  ok("resistancePenalty\" number=\"-60\"" in pad, "resistencia -60")
  ok("questB" in pad, "quest do ConfigSet ativo mantida")
  ok("questA" notin pad, "quest de outro ConfigSet fora")
  ok("conditionShock" notin pad, "condicao manual fora")
  ok(padronizar("<sem config/>") == "<sem config/>", "sem Config intacto")
  ok(attrVal("<Build className=\"Witch\" level=\"95\">", "level") == "95",
     "attrVal")
  # correcao de Spirit da campanha: 0, parcial e 100
  let semNos = "<Tree activeSpec=\"1\"><Spec id=\"1\" " &
    "nodes=\"1,2,3\"/></Tree>"
  ok(somaNosQuestSpirit(semNos) == 0, "quest spirit soma 0")
  ok(correcaoSpirit(semNos) == 100, "correcao 100 sem nos")
  let umNo = "<Tree activeSpec=\"1\"><Spec id=\"1\" " &
    "nodes=\"1,14354,3\"/></Tree>"
  ok(somaNosQuestSpirit(umNo) == 30, "quest spirit soma 30")
  ok(correcaoSpirit(umNo) == 70, "correcao parcial 70")
  let doisNos = "<Tree activeSpec=\"1\"><Spec id=\"1\" " &
    "nodes=\"46213,55625\"/></Tree>"
  ok(somaNosQuestSpirit(doisNos) == 70, "quest spirit soma 70")
  ok(correcaoSpirit(doisNos) == 30, "correcao parcial 30")
  let tresNos = "<Tree activeSpec=\"1\"><Spec id=\"1\" " &
    "nodes=\"14354,46213,55625\"/></Tree>"
  ok(somaNosQuestSpirit(tresNos) == 100, "quest spirit soma 100")
  ok(correcaoSpirit(tresNos) == 0, "correcao 0 com 3 nos")
  let specAtivo = "<Tree activeSpec=\"2\">" &
    "<Spec id=\"1\" nodes=\"14354,46213,55625\"/>" &
    "<Spec id=\"2\" nodes=\"1,2\"/></Tree>"
  ok(correcaoSpirit(specAtivo) == 100,
     "correcao usa Spec ativo, nao o primeiro")
  ok(correcaoSpirit("<sem arvore/>") == 100,
     "sem Spec correcao 100 declarada")
  echo "teste medir_distancia: ", n, "/", n, " ok"

if paramCount() >= 1 and paramStr(1) == "teste":
  teste(); quit(0)
if paramCount() < 3:
  echo "uso: medir_distancia <repoRootComPob2> <lista.tsv> <saida.tsv>"
  quit(1)

let repoRoot = paramStr(1)
putEnv("POB2_DIR", repoRoot / "pob2")
let info = findPob2Installation()
if not info.installed:
  echo "ERRO: PoB2 nao encontrado em ", repoRoot / "pob2"; quit(1)
if not bootPobLuaHost(gPobLuaHost, info.pobDir, repoRoot):
  echo "ERRO boot: ", gPobLuaHost.lastError; quit(1)
if not loadCustomLuaScript(gPobLuaHost,
                           repoRoot / "lua" / "stockfish_pob_bridge.lua"):
  echo "ERRO bridge: ", gPobLuaHost.lastError; quit(1)

proc classeAscNivel(xml: string): (string, string, int) =
  let s = xml.find("<Build")
  if s < 0: return ("", "", 0)
  let e = xml.find('>', s)
  let tag = xml[s ..< e]
  (attrVal(tag, "className"), attrVal(tag, "ascendClassName"),
   try: parseInt(attrVal(tag, "level")) except: 0)

# saida incremental, linha a linha com flush: se o processo morrer
# (ex.: OOM disputando maquina com outra rodada), o ja medido fica.
let saida = open(paramStr(3), fmWrite)
saida.writeLine("grupo\torigem\tid\tarquivo\tclasse\tascendencia\tnivel" &
                "\tskill\tok\tdps_pad\tehp_pad\tspirit_livre\terro" &
                "\tspirit_corrigido\tcorrecao_spirit\tnos_quest_spirit")
saida.flushFile()
var total, okN, falhas = 0
for linha in readFile(paramStr(2)).splitLines():
  if linha.strip().len == 0 or linha.startsWith("grupo\t"): continue
  let p = linha.split('\t')
  if p.len < 4: continue
  inc total
  let (grupo, origem, id, caminho) = (p[0], p[1], p[2], p[3])
  var xml = ""
  try: xml = readFile(caminho)
  except CatchableError as e:
    inc falhas
    saida.writeLine([grupo, origem, id, caminho.extractFilename(), "",
                     "", "0", "", "false", "0", "0", "0",
                     "ler xml: " & e.msg.replace("\t", " "),
                     "0", "0", "0"].join("\t"))
    saida.flushFile()
    continue
  let (classe, asc, nivel) = classeAscNivel(xml)
  let req = $(%*{"xml": padronizar(xml), "name": caminho.extractFilename()})
  let rpc = gPobLuaHost.dispatchCustomLuaRpc("sf_dispatch",
                                             "sf_eval_build", req)
  var ok = false
  var dps, ehp, spirit = 0.0
  var skill, erro = ""
  if not rpc.ok:
    erro = rpc.error
  else:
    let j = parseJson(rpc.rawJson)
    ok = j.getOrDefault("ok").getBool(false)
    if ok:
      dps = j.getOrDefault("effectiveDps").getFloat(0)
      ehp = j.getOrDefault("totalEhp").getFloat(0)
      spirit = j.getOrDefault("spiritUnreserved").getFloat(0)
      skill = j.getOrDefault("mainSkillName").getStr("")
    else:
      erro = j.getOrDefault("error").getStr("?")
  if ok: inc okN else: inc falhas
  if total mod 25 == 0:
    stderr.writeLine("progresso ", total, " ok=", okN, " falhas=", falhas)
  let spiritMedido = int(spirit + (if spirit >= 0: 0.5 else: -0.5))
  let nosQuest = somaNosQuestSpirit(xml)
  let correcao = if ok: correcaoSpirit(xml) else: 0
  saida.writeLine([grupo, origem, id, caminho.extractFilename(), classe,
                   asc, $nivel, skill.replace("\t", " "), $ok,
                   $int(dps + 0.5), $int(ehp + 0.5),
                   $spiritMedido,
                   erro.replace("\t", " ").replace("\n", " "),
                   $(spiritMedido + correcao), $correcao,
                   $nosQuest].join("\t"))
  saida.flushFile()

saida.close()
shutdownPobLuaHost(gPobLuaHost)
echo "OK total=", total, " ok=", okN, " falhas=", falhas,
     " saida=", paramStr(3)
