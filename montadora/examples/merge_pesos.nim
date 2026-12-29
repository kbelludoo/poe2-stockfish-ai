import std/os
import torchnim
var sd: seq[(string, Tensor[float32])]
for a in 2 .. paramCount():
  for (nome, t) in loadStateDictFile[float32](paramStr(a)):
    sd.add (nome, t)
saveStateDict(paramStr(1), sd)
echo "merged ", sd.len, " tensores -> ", paramStr(1)
