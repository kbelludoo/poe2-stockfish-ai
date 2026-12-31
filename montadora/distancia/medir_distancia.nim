## Mede builds no PoB2 headless na regua honesta do projeto:
## enemyIsBoss=Pinnacle, resistancePenalty=-60 (endgame), nenhuma
## condicao/multiplicador/buff manual; mantem so as recompensas de
## quest do ConfigSet ativo. Mesma padronizacao de
## montadora/tools/medir_builds_reais.nim, com uma diferenca: aqui
## sai tambem o Spirit nao reservado (spiritUnreserved da ponte Lua)
## e so a configuracao padronizada e medida.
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
                "\tskill\tok\tdps_pad\tehp_pad\tspirit_livre\terro")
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
                     "ler xml: " & e.msg.replace("\t", " ")].join("\t"))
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
  saida.writeLine([grupo, origem, id, caminho.extractFilename(), classe,
                   asc, $nivel, skill.replace("\t", " "), $ok,
                   $int(dps + 0.5), $int(ehp + 0.5),
                   $int(spirit + (if spirit >= 0: 0.5 else: -0.5)),
                   erro.replace("\t", " ").replace("\n", " ")].join("\t"))
  saida.flushFile()

saida.close()
shutdownPobLuaHost(gPobLuaHost)
echo "OK total=", total, " ok=", okN, " falhas=", falhas,
     " saida=", paramStr(3)
