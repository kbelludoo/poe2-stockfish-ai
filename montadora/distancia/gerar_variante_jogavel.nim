## Gera a variante jogavel da campea Deadeye Snipe: desliga os
## grupos de skill Rhoa Mount e Ghost Dance, que e o ajuste que
## fecha o Spirit em +2 (medido no PC do usuario em 2026-12-30:
## DPS padronizado 2.457.864, EHP 21.835). So mexe no enabled dos
## dois grupos; o resto do XML fica identico.
##
## Uso: gerar_variante_jogavel <entrada.xml> <saida.xml>
##      gerar_variante_jogavel teste
import std/[os, strutils]

proc desligarGrupos(xml: string, nomes: seq[string]): (string, int) =
  var res = xml
  var desligados = 0
  var pos = 0
  while true:
    let s = res.find("<Skill ", pos)
    if s < 0: break
    let e = res.find("</Skill>", s)
    if e < 0: break
    let bloco = res[s ..< e]
    # primeira gema do grupo define a skill principal do grupo
    let g = bloco.find("nameSpec=\"")
    var principal = ""
    if g >= 0:
      let ini = g + "nameSpec=\"".len
      let fim = bloco.find('"', ini)
      if fim > ini: principal = bloco[ini ..< fim]
    if principal in nomes:
      let tagFim = res.find('>', s)
      var tag = res[s ..< tagFim]
      if "enabled=\"true\"" in tag:
        tag = tag.replace("enabled=\"true\"", "enabled=\"false\"")
        res = res[0 ..< s] & tag & res[tagFim .. ^1]
        inc desligados
    pos = e + "</Skill>".len
  (res, desligados)

proc teste() =
  var n = 0
  template ok(cond: bool, nome: string) =
    inc n
    if not cond: echo "FALHOU ", nome; quit(1)
  let xml = "<Skills>" &
    "<Skill enabled=\"true\"><Gem nameSpec=\"Snipe\"/></Skill>" &
    "<Skill enabled=\"true\"><Gem nameSpec=\"Rhoa Mount\"/>" &
    "<Gem nameSpec=\"Rapid Attacks III\"/></Skill>" &
    "<Skill enabled=\"true\"><Gem nameSpec=\"Ghost Dance\"/></Skill>" &
    "</Skills>"
  let (outXml, qtd) = desligarGrupos(xml, @["Rhoa Mount", "Ghost Dance"])
  ok(qtd == 2, "dois grupos desligados")
  ok(outXml.count("enabled=\"false\"") == 2, "enabled false x2")
  ok(outXml.count("enabled=\"true\"") == 1, "Snipe continua ligado")
  echo "teste gerar_variante_jogavel: ", n, "/", n, " ok"

if paramCount() >= 1 and paramStr(1) == "teste":
  teste(); quit(0)
if paramCount() < 2:
  echo "uso: gerar_variante_jogavel <entrada.xml> <saida.xml>"; quit(1)
let (outXml, qtd) = desligarGrupos(readFile(paramStr(1)),
                                   @["Rhoa Mount", "Ghost Dance"])
if qtd != 2:
  echo "ERRO: grupos desligados=", qtd, " (esperado 2)"; quit(2)
writeFile(paramStr(2), outXml)
echo "OK grupos_desligados=", qtd, " saida=", paramStr(2)
