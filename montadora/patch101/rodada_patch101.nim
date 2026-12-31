## Rodada patch 1.0.1 da montadora (Nim puro).
##
## Uso:
##   rodada_patch101 gerar <colabDir> <pob2Dir> <outDir>
##   rodada_patch101 megalomaniac <medicao.tsv> <saida.tsv> [pisoDps] [pisoEhp]
##
## gerar: monta os conjuntos de XML para conferir no PoB2 na regua
## honesta (medir_builds_reais): campeas etapa 22 (topo pad), as
## reconstrucoes ja montadas, Rakin e Squire montados aqui de
## doadoras declaradas, foco do patch (crossbow/trap/Cyclone/
## Infernalist) e campeas com Megalomaniac + auxiliares.
## Spirit of the Primate fica fora (catalogo_patch101).
## megalomaniac: classifica sucesso/fracasso de cada combo medido
## e emite linhas de treino rotuladas para a julgadora; rodada sem
## combo ou sem fracasso rotulado e erro (etapa_megalomaniac_auxiliares).
## Nenhum DPS/EHP e inventado aqui: numero so vem do PoB2.

import std/[os, strutils, tables, algorithm, json, sequtils]
import catalogo_patch101
import etapa_megalomaniac_auxiliares

proc dadosGem(gemsLua, nome: string): (string, string, string) =
  let marcador = "name = \"" & nome & "\""
  let i = gemsLua.find(marcador)
  if i < 0: return ("", "", "")
  let trecho = gemsLua[i ..< min(gemsLua.len, i + 700)]
  proc campo(chave: string): string =
    let j = trecho.find(chave & " = \"")
    if j < 0: return ""
    let ini = j + chave.len + 4
    let fim = trecho.find('"', ini)
    trecho[ini ..< fim]
  (campo("gameId"), campo("variantId"), campo("grantedEffectId"))

proc trocaAttr(tag: var string, attr, valor: string) =
  let chave = attr & "=\""
  let i = tag.find(chave)
  if i < 0:
    tag.add(" " & attr & "=\"" & valor & "\"")
    return
  let ini = i + chave.len
  let fim = tag.find('"', ini)
  tag = tag[0 ..< ini] & valor & tag[fim .. ^1]

proc attrVal(tag, attr: string): string =
  let chave = attr & "=\""
  let i = tag.find(chave)
  if i < 0: return ""
  let ini = i + chave.len
  let fim = tag.find('"', ini)
  tag[ini ..< fim]

proc copiar(origem, destinoDir, nome: string, manifesto: var seq[string],
            grupo, nota: string) =
  if not fileExists(origem):
    manifesto.add([grupo, nome, "AUSENTE", origem, nota].join("\t"))
    return
  copyFile(origem, destinoDir / nome)
  manifesto.add([grupo, nome, "ok", origem, nota].join("\t"))

proc gerar(colab, pob2, outDir: string) =
  let gemsLua = readFile(pob2 / "src/Data/Gems.lua")
  var manifesto = @["grupo\tarquivo\testado\torigem\tnota"]
  for sub in ["campeas", "reconstrucoes", "foco101", "megalomaniac"]:
    createDir(outDir / sub)

  # Campeas etapa 22: topo por DPS padronizado (campeas.tsv ja medido)
  let campeasTsv = colab / "montadora-etapa22-mapelites/rodada-final/campeas.tsv"
  var linhas: seq[seq[string]] = @[]
  for linha in readFile(campeasTsv).splitLines()[1 .. ^1]:
    if linha.strip().len == 0: continue
    linhas.add(linha.split('\t'))
  linhas.sort(proc(a, b: seq[string]): int =
    cmp(parseFloat(b[8]), parseFloat(a[8])))
  for i in 0 ..< min(12, linhas.len):
    let xml = linhas[i][12]
    copiar(colab / "montadora-etapa22-mapelites/rodada-final/xmls" / xml,
      outDir / "campeas", xml, manifesto, "campea-etapa22",
      linhas[i][0] & " " & linhas[i][1] & " " & linhas[i][3] &
      " dps_pad_registrado=" & linhas[i][8])

  # Reconstrucoes ja montadas (autobomber, minions gelo, Zyraan)
  for f in walkFiles(colab / "reconstrucoes/xmls/*.xml"):
    copiar(f, outDir / "reconstrucoes", f.extractFilename(), manifesto,
      "reconstrucao", "montada em reconstrucoes/ (doadora declarada)")

  # Manifesto v24: melhor doadora por skill/grupo
  type Doadora = tuple[dps: float, arquivo, grupo, skill: string]
  var melhorSkill = initTable[string, Doadora]()
  var melhorGrupo = initTable[string, Doadora]()
  for linha in readFile(colab / "kaggle-input/receitas-v24.manifesto.txt").splitLines():
    let c = linha.split('\t')
    if c.len < 8: continue
    var dps = 0.0
    for campo in c:
      if campo.startsWith("DPS="):
        try: dps = parseFloat(campo[4 .. ^1])
        except ValueError: discard
    if dps <= 0: continue
    let d: Doadora = (dps, c[0], c[1], c[2])
    if c[2] notin melhorSkill or dps > melhorSkill[c[2]].dps:
      melhorSkill[c[2]] = d
    if c[1] notin melhorGrupo or dps > melhorGrupo[c[1]].dps:
      melhorGrupo[c[1]] = d

  # Foco 1.0.1: crossbow, trap, Cyclone, Infernalist
  for skill in ["Fragmentation Rounds", "Galvanic Rounds", "Rapid Shot",
                "Ice Shards", "Shockburst Shards", "Armour Piercing Rounds",
                "Fire Trap", "Poison Trap", "Cyclone", "Explosive Grenade"]:
    if not disponivelNaBusca(skill): continue
    if skill in melhorSkill:
      let d = melhorSkill[skill]
      copiar(d.arquivo, outDir / "foco101",
        "foco-" & skill.toLowerAscii().replace(" ", "-") & ".xml",
        manifesto, "foco101", d.grupo & " " & skill &
        " dps_rotulo=" & $d.dps.int)
    else:
      manifesto.add(["foco101", skill, "SEM_DOADORA", "",
        "skill do patch sem doadora rotulada no v24"].join("\t"))
  if "Witch/Infernalist" in melhorGrupo:
    let d = melhorGrupo["Witch/Infernalist"]
    copiar(d.arquivo, outDir / "foco101", "foco-infernalist.xml",
      manifesto, "foco101", d.grupo & " " & d.skill &
      " dps_rotulo=" & $d.dps.int)

  # Rakin: Witch/Lich, Despair + Doedre's Undoing (grupo ja na
  # doadora campea etapa 22) + Cursed Ground + Windscream + CI.
  block rakin:
    let origem = colab /
      "montadora-etapa22-mapelites/rodada-final/xmls/celula-witch-lich-tank-faixa3.xml"
    var xml = readFile(origem)
    # mainSocketGroup = grupo do Despair (3o Skill do SkillSet ativo)
    let gi = xml.find("nameSpec=\"Despair\"")
    var grupoIdx = 0
    var pos = xml.find("<SkillSet")
    while true:
      let s = xml.find("<Skill ", pos)
      if s < 0 or s > gi: break
      inc grupoIdx
      pos = s + 1
    let bi = xml.find("<Build")
    let bj = xml.find("/>", bi)
    var buildTag = xml[bi ..< bj]
    trocaAttr(buildTag, "mainSocketGroup", $grupoIdx)
    xml = xml[0 ..< bi] & buildTag & xml[bj .. ^1]
    # Cursed Ground entra no lugar do ultimo suporte do grupo
    let (cgId, cgVar, cgSkill) = dadosGem(gemsLua, "Cursed Ground")
    let wt = xml.find("nameSpec=\"Withering Touch\"")
    if wt > 0 and cgId.len > 0:
      let gs = xml.rfind("<Gem ", 0, wt)
      let ge = xml.find("/>", wt)
      var tag = xml[gs ..< ge]
      trocaAttr(tag, "nameSpec", "Cursed Ground")
      trocaAttr(tag, "gemId", cgId)
      trocaAttr(tag, "variantId", cgVar)
      trocaAttr(tag, "skillId", cgSkill)
      xml = xml[0 ..< gs] & tag & xml[ge .. ^1]
    # Windscream (texto do PoB local) no slot Boots
    var bootsId = ""
    var p = 0
    while true:
      let s = xml.find("<Slot ", p)
      if s < 0: break
      let e = xml.find("/>", s)
      let tag = xml[s ..< e]
      if attrVal(tag, "name") == "Boots":
        bootsId = attrVal(tag, "itemId")
        break
      p = e + 1
    if bootsId.len > 0:
      let ii = xml.find("<Item id=\"" & bootsId & "\">")
      let ie = xml.find("</Item>", ii)
      let windscream = "<Item id=\"" & bootsId & "\">\n" &
        "Rarity: UNIQUE\nWindscream\nFeathered Sandals\n" &
        "Item Level: 82\nQuality: 20\nImplicits: 0\n" &
        "18% increased Movement Speed\n" &
        "75% increased Energy Shield\n+15 to Intelligence\n" &
        "Curse Skills have 15% increased Cast Speed\n" &
        "Curses have no Activation Delay\nWhispers of Doom\n\t\t"
      xml = xml[0 ..< ii] & windscream & xml[ie .. ^1]
    # Chaos Inoculation: no da arvore 1_0 pelo nome
    var ciNode = ""
    let tree = parseJson(readFile(pob2 / "src/TreeData/1_0/tree.json"))
    if tree.hasKey("nodes"):
      for id, node in tree["nodes"]:
        if node.hasKey("name") and node["name"].getStr() == "Chaos Inoculation":
          ciNode = id
          break
    var notaCi = "CI nao localizado na arvore"
    if ciNode.len > 0:
      let ni = xml.find("nodes=\"")
      let nj = xml.find('"', ni + 7)
      let nodes = xml[ni + 7 ..< nj]
      if ciNode notin nodes.split(','):
        xml = xml[0 ..< nj] & "," & ciNode & xml[nj .. ^1]
        notaCi = "no CI " & ciNode & " alocado (declarado; pode estar desconectado)"
      else:
        notaCi = "CI ja alocado na doadora (no " & ciNode & ")"
    writeFile(outDir / "reconstrucoes/rakin-despair-doedre.xml", xml)
    manifesto.add(["reconstrucao", "rakin-despair-doedre.xml", "ok",
      origem, "Witch/Lich Despair+Doedre's Undoing grupo " & $grupoIdx &
      " + Cursed Ground + Windscream; " & notaCi].join("\t"))

  # Squire: Duelist/Knight + Summon Squire (gema de ascendencia
  # no catalogo local; item Squire nao existe no PoB local)
  block squire:
    if "Duelist/Knight" in melhorGrupo:
      let d = melhorGrupo["Duelist/Knight"]
      var xml = readFile(d.arquivo)
      let (gId, gVar, gSkill) = dadosGem(gemsLua, "Summon Squire")
      let gi = xml.find("<Gem ")
      let gj = xml.find("/>", gi)
      var tag = xml[gi ..< gj]
      trocaAttr(tag, "nameSpec", "Summon Squire")
      trocaAttr(tag, "gemId", gId)
      trocaAttr(tag, "variantId", gVar)
      trocaAttr(tag, "skillId", gSkill)
      xml = xml[0 ..< gi] & tag & xml[gj .. ^1]
      let bi = xml.find("<Build")
      let bj = xml.find("/>", bi)
      var buildTag = xml[bi ..< bj]
      trocaAttr(buildTag, "mainSocketGroup", "1")
      xml = xml[0 ..< bi] & buildTag & xml[bj .. ^1]
      writeFile(outDir / "reconstrucoes/zyraan-squire.xml", xml)
      manifesto.add(["reconstrucao", "zyraan-squire.xml", "ok",
        d.arquivo, "Duelist/Knight + Summon Squire (gema local); " &
        "item Squire ausente do catalogo"].join("\t"))

  # Megalomaniac + auxiliares: campeas etapa 22 com Megalomaniac,
  # uma por grupo/perfil (diversidade), ate 27
  var vistos = initTable[string, bool]()
  var conta = 0
  for linha in linhas:
    if conta >= 27: break
    let xmlNome = linha[12]
    let caminho = colab / "montadora-etapa22-mapelites/rodada-final/xmls" / xmlNome
    if not fileExists(caminho): continue
    if "Megalomaniac" notin readFile(caminho): continue
    let chave = linha[0] & "|" & linha[1]
    if chave in vistos: continue
    vistos[chave] = true
    inc conta
    copiar(caminho, outDir / "megalomaniac", xmlNome, manifesto,
      "megalomaniac", "Megalomaniac+auxiliar " & linha[0] & " " &
      linha[1] & " " & linha[3])

  writeFile(outDir / "manifesto-rodada.tsv", manifesto.join("\n") & "\n")
  echo "gerado em ", outDir, " linhas=", manifesto.len - 1,
    " megalomaniac=", conta

proc megalomaniac(medicao, saida: string, pisoDps, pisoEhp: float,
                  filtroDir = "") =
  var filtro = initTable[string, bool]()
  if filtroDir.len > 0:
    for f in walkFiles(filtroDir / "*.xml"):
      filtro[f.extractFilename()] = true
  var resultados: seq[ResultadoCombo] = @[]
  let ls = readFile(medicao).splitLines()
  let cab = ls[0].split('\t')
  proc col(nome: string): int = cab.find(nome)
  for linha in ls[1 .. ^1]:
    if linha.strip().len == 0: continue
    let c = linha.split('\t')
    if filtro.len > 0 and c[col("arquivo")] notin filtro: continue
    let dps = parseFloat(c[col("dps_pad")])
    let ehp = parseFloat(c[col("ehp_pad")])
    resultados.add(ResultadoCombo(
      combo: "Megalomaniac+auxiliar:" & c[col("arquivo")],
      classe: c[col("classe")], ascendencia: c[col("ascendencia")],
      skill: c[col("skill")], dpsPad: dps, ehpPad: ehp,
      # sustentacao nao medida nesta regua: DPS zero ou EHP baixo
      # nao e sucesso; mana/vida seguem pendencia declarada
      sustentado: dps > 0 and ehp >= pisoEhp,
      conferidoNoPob: c[col("ok_pad")] == "true"))
  let linhasTreino = gerarLinhasTreino(resultados, pisoDps, pisoEhp)
  let erros = validarEtapaDaRodada(resultados, linhasTreino)
  var outLinhas = @["combo\tclasse\tascendencia\tskill\tdps_pad\tehp_pad\trotulo\tmotivo"]
  for i, r in resultados:
    outLinhas.add([r.combo, r.classe, r.ascendencia, r.skill,
      r.dpsPad.formatFloat(ffDecimal, 1),
      r.ehpPad.formatFloat(ffDecimal, 1),
      linhasTreino[i].rotulo, linhasTreino[i].motivo].join("\t"))
  writeFile(saida, outLinhas.join("\n") & "\n")
  let sucessos = linhasTreino.countIt(it.rotulo == "sucesso")
  echo "combos=", resultados.len, " sucessos=", sucessos,
    " fracassos=", resultados.len - sucessos,
    " pisoDps=", pisoDps.int, " pisoEhp=", pisoEhp.int
  for e in erros:
    echo "ERRO_ETAPA: ", e
  if erros.len > 0: quit(2)

when isMainModule:
  if paramCount() < 1:
    echo "uso: rodada_patch101 gerar|megalomaniac ..."
    quit(1)
  case paramStr(1)
  of "gerar":
    gerar(paramStr(2), paramStr(3), paramStr(4))
  of "megalomaniac":
    let pisoDps = if paramCount() >= 4: parseFloat(paramStr(4)) else: 100000.0
    let pisoEhp = if paramCount() >= 5: parseFloat(paramStr(5)) else: 8000.0
    let filtroDir = if paramCount() >= 6: paramStr(6) else: ""
    megalomaniac(paramStr(2), paramStr(3), pisoDps, pisoEhp, filtroDir)
  else:
    echo "comando desconhecido: ", paramStr(1)
    quit(1)
