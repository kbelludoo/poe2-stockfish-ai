## Reconstrucoes do video top10 meta 1.0 (sem PoB na descricao).
## Conceitos do video; execucao nossa: doador de maior DPS rotulado
## da ascendencia no manifesto v19, gema principal trocada pela
## skill do conceito (ids reais do Gems.lua do PoB2 local).
## Nao e a build original. Conceitos cuja skill nao existe no
## catalogo local ficam de fora e declarados no README gerado.
## Uso: reconstruir_video2 <manifesto> <Gems.lua> <dirSaida>
import std/[os, strutils, tables]

let manifesto = paramStr(1)
let gemsLua = readFile(paramStr(2))
let outDir = paramStr(3)
createDir(outDir)

# skill -> (gemId, variantId, grantedEffectId) do Gems.lua
proc dadosSkill(nome: string): (string, string, string) =
  let marcador = "name = \"" & nome & "\""
  let i = gemsLua.find(marcador)
  if i < 0: return ("", "", "")
  let trecho = gemsLua[i ..< min(gemsLua.len, i + 600)]
  proc campo(chave: string): string =
    let j = trecho.find(chave & " = \"")
    if j < 0: return ""
    let ini = j + chave.len + 4
    let fim = trecho.find('"', ini)
    trecho[ini ..< fim]
  (campo("gameId"), campo("variantId"), campo("grantedEffectId"))

# melhor doador por classe/ascendencia (DPS rotulado no manifesto)
var melhor = initTable[string, (float, string, string)]()
for linha in readFile(manifesto).splitLines():
  let c = linha.split('\t')
  if c.len < 8: continue
  var dps = 0.0
  for campo in c:
    if campo.startsWith("DPS="):
      try: dps = parseFloat(campo[4 .. ^1])
      except ValueError: discard
  if dps <= 0: continue
  if c[1] notin melhor or dps > melhor[c[1]][0]:
    melhor[c[1]] = (dps, c[0], c[2])

let conceitos = [
  ("master-at-arms-sandblast", "Duelist/Master at Arms", "Sandblast",
   "snapshot (conceito do video; config nao reproduzida)"),
  ("infernalist-tornado", "Witch/Infernalist", "Tornado",
   "mana stacker Archmage+Lundara's Pact (nomes nao confirmados; so a skill)"),
  ("chayula-thunderous-impact", "Monk/Acolyte of Chayula",
   "Thunderous Impact", ""),
  ("blood-mage-doom", "Witch/Blood Mage", "Doom Blast",
   "video diz Doom Toads; catalogo tem Doom Blast (proxy declarado)"),
  ("gemling-cyclone", "Mercenary/Gemling Legionnaire", "Cyclone",
   "blood stance nao reproduzida"),
  ("infiltrator-gas-arrow", "Shadow/Infiltrator", "Gas Arrow", "")]
var readme = "# Reconstrucoes video top10 meta PoE2 1.0\n\n" &
  "Sem PoB na descricao. Doador = maior DPS rotulado da " &
  "ascendencia no manifesto v19; edicao nossa = gema principal " &
  "trocada (nameSpec/gemId/variantId/skillId do Gems.lua local). " &
  "Suportes/itens/passivas sao do doador, nao do video.\n\n"
for (slug, classeAsc, skill, nota) in conceitos:
  let (gemId, variantId, skillId) = dadosSkill(skill)
  if gemId.len == 0 or classeAsc notin melhor:
    readme.add "- " & slug & ": NAO FEITA (skill/doador ausente)\n"
    echo "NAO FEITA ", slug
    continue
  let (dpsDoador, fonte, skillDoador) = melhor[classeAsc]
  var xml = readFile(fonte)
  # troca attrs da primeira <Gem .../> (gema principal do doador)
  let gi = xml.find("<Gem ")
  let gj = xml.find("/>", gi)
  var tag = xml[gi ..< gj]
  proc trocaAttr(tag: var string, attr, valor: string) =
    let chave = attr & "=\""
    let i = tag.find(chave)
    if i < 0: return
    let ini = i + chave.len
    let fim = tag.find('"', ini)
    tag = tag[0 ..< ini] & valor & tag[fim .. ^1]
  trocaAttr(tag, "nameSpec", skill)
  trocaAttr(tag, "gemId", gemId)
  trocaAttr(tag, "variantId", variantId)
  trocaAttr(tag, "skillId", skillId)
  xml = xml[0 ..< gi] & tag & xml[gj .. ^1]
  writeFile(outDir / (slug & ".xml"), xml)
  readme.add "- " & slug & ": " & classeAsc & " + " & skill &
    " | doador " & fonte.extractFilename() & " (skill " &
    skillDoador & ", DPS rotulo " & $dpsDoador.int & ")" &
    (if nota.len > 0: " | " & nota else: "") & "\n"
  echo "ok ", slug, " doador=", fonte.extractFilename()
readme.add "\nFora (skill nao existe no catalogo local): " &
  "Ritualist Gloomswarm, Gemling Instant Snipe+Opportunity, " &
  "Radiant Fire autobomber (Radiant Grief existe como unico, " &
  "skill nao), Squire minion (so SquireCompanion, incerto).\n"
writeFile(outDir / "README.md", readme)
echo "readme em ", outDir / "README.md"
