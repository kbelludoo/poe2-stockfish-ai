## Gera rotulos-pob.txt (config original) em cada dir a partir
## dos shards de medicao, para o codificador do dataset.
## Uso: gerar_rotulos <shard.tsv...> -- <dir...>
import std/[os, strutils, tables]
var reais = initTable[string, string]()
var dirs: seq[string]
var depois = false
for a in commandLineParams():
  if a == "--": depois = true
  elif depois: dirs.add a
  else:
    for linha in readFile(a).splitLines():
      let c = linha.split('\t')
      if c.len < 13 or c[0] != "campea": continue
      reais[c[2]] = "VALIDACAO arquivo=" & c[2] & " ok=" & c[7] &
                    " dps=" & c[8] & " ehp=" & c[9]
for dir in dirs:
  var rot = ""
  var n = 0
  for f in walkFiles(dir / "*.xml"):
    let nome = f.extractFilename()
    if nome in reais:
      rot.add reais[nome] & "\n"; inc n
  writeFile(dir / "rotulos-pob.txt", rot)
  echo dir, " rotulos=", n
