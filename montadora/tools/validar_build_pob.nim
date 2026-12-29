## Valida XML de build no PoB2 headless local (montadora etapa 3).
## Uso: validar_build_pob <repoRoot> <build.xml> [outros.xml...]
## Imprime VALIDACAO arquivo=.. ok=.. dps=.. ehp=.. (número do PoB).
import std/[os, json, strutils]
import ../src/pob_lua_host

if paramCount() < 2:
  echo "uso: validar_build_pob <repoRoot> <build.xml> [...]"
  quit(1)
let repoRoot = paramStr(1)
putEnv("POB2_DIR", repoRoot / "pob2")
let info = findPob2Installation()
if not info.installed:
  echo "ERRO: PoB2 nao encontrado"
  quit(1)
if not bootPobLuaHost(gPobLuaHost, info.pobDir, repoRoot):
  echo "ERRO boot: ", gPobLuaHost.lastError
  quit(1)
if not loadCustomLuaScript(gPobLuaHost, repoRoot / "lua" / "stockfish_pob_bridge.lua"):
  echo "ERRO bridge: ", gPobLuaHost.lastError
  quit(1)
for a in 2 .. paramCount():
  let arquivo = paramStr(a)
  let xml = readFile(arquivo)
  let req = $(%*{"xml": xml, "name": arquivo.extractFilename()})
  let rpc = gPobLuaHost.dispatchCustomLuaRpc("sf_dispatch", "sf_eval_build", req)
  if not rpc.ok:
    echo "VALIDACAO arquivo=", arquivo.extractFilename(), " ok=false erro=", rpc.error
    continue
  let j = parseJson(rpc.rawJson)
  if not j.getOrDefault("ok").getBool(false):
    echo "VALIDACAO arquivo=", arquivo.extractFilename(),
         " ok=false erro=", j.getOrDefault("error").getStr("?")
    continue
  echo "VALIDACAO arquivo=", arquivo.extractFilename(), " ok=true",
       " dps=", j.getOrDefault("effectiveDps").getFloat(0).formatFloat(ffDecimal, 1),
       " ehp=", j.getOrDefault("totalEhp").getFloat(0).formatFloat(ffDecimal, 1),
       " life=", j.getOrDefault("life").getFloat(0).formatFloat(ffDecimal, 0),
       " es=", j.getOrDefault("es").getFloat(0).formatFloat(ffDecimal, 0),
       " res=", j.getOrDefault("fireRes").getFloat(0).formatFloat(ffDecimal, 0),
       "/", j.getOrDefault("coldRes").getFloat(0).formatFloat(ffDecimal, 0),
       "/", j.getOrDefault("lightningRes").getFloat(0).formatFloat(ffDecimal, 0),
       "/", j.getOrDefault("chaosRes").getFloat(0).formatFloat(ffDecimal, 0),
       " exportCodeLen=", j.getOrDefault("exportCode").getStr("").len
shutdownPobLuaHost(gPobLuaHost)
