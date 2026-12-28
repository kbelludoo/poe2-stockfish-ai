## Standalone PoB2 LuaJIT host (Nim 2.4+, --mm:orc, zero external dependencies).
## Loads the user's own installed lua51.dll via dynamic Win32 bindings and boots
## lua/pob_headless_wrapper.lua + lua/pob_simplegraphic.def.lua without modifying PoB2.

import std/[os, strutils, json]
import win32
when not defined(windows):
  import std/dynlib

const
  LUA_GLOBALSINDEX = -10002'i32
  LUA_MULTRET = -1'i32

type
  LuaCFunction = proc(L: pointer): int32 {.cdecl.}
  LuaNewStateFn = proc(): pointer {.cdecl.}
  LuaCloseFn = proc(L: pointer) {.cdecl.}
  LuaOpenLibsFn = proc(L: pointer) {.cdecl.}
  LuaLoadBufferFn = proc(L: pointer, buff: cstring, sz: uint, name: cstring): int32 {.cdecl.}
  LuaLoadStringFn = proc(L: pointer, s: cstring): int32 {.cdecl.}
  LuaPCallFn = proc(L: pointer, nargs, nresults, errfunc: int32): int32 {.cdecl.}
  LuaGetFieldFn = proc(L: pointer, idx: int32, k: cstring) {.cdecl.}
  LuaSetFieldFn = proc(L: pointer, idx: int32, k: cstring) {.cdecl.}
  LuaPushLStringFn = proc(L: pointer, s: cstring, len: uint) {.cdecl.}
  LuaPushStringFn = proc(L: pointer, s: cstring) {.cdecl.}
  LuaPushNilFn = proc(L: pointer) {.cdecl.}
  LuaPushCClosureFn = proc(L: pointer, fn: LuaCFunction, n: int32) {.cdecl.}
  LuaToLStringFn = proc(L: pointer, idx: int32, len: ptr uint): cstring {.cdecl.}
  LuaGetTopFn = proc(L: pointer): int32 {.cdecl.}
  LuaSetTopFn = proc(L: pointer, idx: int32) {.cdecl.}

  ZlibCompress2Fn = proc(dest: ptr byte, destLen: ptr uint32, source: ptr byte, sourceLen: uint32, level: int32): int32 {.cdecl.}
  ZlibUncompressFn = proc(dest: ptr byte, destLen: ptr uint32, source: ptr byte, sourceLen: uint32): int32 {.cdecl.}

  PobStatus* = object
    installed*: bool
    pobDir*: string

  PobLuaHost* = object
    loaded*: bool
    booted*: bool
    pobDir*: string
    programPath*: string
    runtimePath*: string
    luaModulesPath*: string
    luaDllPath*: string
    repoRoot*: string
    lastError*: string
    reqId*: int
    dllHandle*: HINSTANCE
    depHandles*: seq[HINSTANCE]
    L*: pointer
    fnNewState: LuaNewStateFn
    fnClose: LuaCloseFn
    fnOpenLibs: LuaOpenLibsFn
    fnLoadBuffer: LuaLoadBufferFn
    fnLoadString: LuaLoadStringFn
    fnPCall: LuaPCallFn
    fnGetField: LuaGetFieldFn
    fnSetField: LuaSetFieldFn
    fnPushLString: LuaPushLStringFn
    fnPushString: LuaPushStringFn
    fnPushNil: LuaPushNilFn
    fnPushCClosure: LuaPushCClosureFn
    fnToLString: LuaToLStringFn
    fnGetTop: LuaGetTopFn
    fnSetTop: LuaSetTopFn
    fnCompress2: ZlibCompress2Fn
    fnUncompress: ZlibUncompressFn

var
  gPobLuaHost*: PobLuaHost

when defined(windows):
  proc loadLibCompat(path: string): HINSTANCE = LoadLibraryW(newWideCString(path))
  proc symCompat(h: HINSTANCE, name: cstring): pointer = GetProcAddress(h, name)
else:
  proc loadLibCompat(path: string): HINSTANCE = cast[HINSTANCE](loadLib(path))
  proc symCompat(h: HINSTANCE, name: cstring): pointer = cast[LibHandle](h).symAddr($name)

proc findPob2Installation*(): PobStatus =
  var dirs: seq[string]
  let envDir = getEnv("POB2_DIR")
  if envDir.len > 0: dirs.add(envDir)
  dirs.add(getCurrentDir() / "pob2")
  dirs.add(getAppDir() / "pob2")
  dirs.add(getAppDir() / ".." / "pob2")
  for envK in ["APPDATA", "LOCALAPPDATA", "ProgramFiles", "ProgramFiles(x86)"]:
    let v = getEnv(envK)
    if v.len > 0:
      dirs.add(v / "Path of Building Community (PoE2)")
      dirs.add(v / "Programs" / "Path of Building Community (PoE2)")
  for d in dirs:
    if dirExists(d):
      result.installed = true
      result.pobDir = d
      break

proc findLua51Dll*(pobDir: string): string =
  if pobDir.len == 0: return ""
  when not defined(windows):
    let envLib = getEnv("LUAJIT_LIB")
    if envLib.len > 0 and fileExists(envLib): return envLib
    for c in [pobDir / "libluajit-5.1.so", "/usr/lib/x86_64-linux-gnu/libluajit-5.1.so",
              "/usr/lib/libluajit-5.1.so", "/usr/local/lib/libluajit-5.1.so",
              "/usr/lib/x86_64-linux-gnu/liblua5.1.so", "/usr/lib/liblua5.1.so"]:
      if fileExists(c): return c
    return ""
  for c in [pobDir / "lua51.dll", pobDir / "runtime" / "lua51.dll", pobDir / "x64" / "lua51.dll"]:
    if fileExists(c): return c
  ""

proc toPosixPath(p: string): string =
  p.replace('\\', '/')

proc luaQuoteStr(s: string): string =
  s.replace("\\", "\\\\").replace("\"", "\\\"").replace("\r", "\\r").replace("\n", "\\n")

proc readTopString(h: PobLuaHost, idx = -1'i32): string =
  var n: uint = 0
  let p = h.fnToLString(h.L, idx, addr n)
  if p != nil and n > 0:
    result = newString(int(n))
    copyMem(addr result[0], p, int(n))

proc readLuaBuf(fnToL: LuaToLStringFn, L: pointer, idx: int32): tuple[ok: bool, data: string] =
  var n: uint = 0
  let p = fnToL(L, idx, addr n)
  if p == nil: return (false, "")
  var s = newString(int(n))
  if n > 0: copyMem(addr s[0], p, int(n))
  (true, s)

proc cbConPrintf(L: pointer): int32 {.cdecl.} =
  discard L
  0'i32

proc cbConPrintTable(L: pointer): int32 {.cdecl.} =
  discard L
  0'i32

proc cbDeflate(L: pointer): int32 {.cdecl.} =
  if gPobLuaHost.fnGetTop == nil or gPobLuaHost.fnCompress2 == nil:
    return 0'i32
  if gPobLuaHost.fnGetTop(L) < 1:
    gPobLuaHost.fnPushNil(L)
    gPobLuaHost.fnPushString(L, "Deflate expects 1 argument")
    return 2'i32
  let got = readLuaBuf(gPobLuaHost.fnToLString, L, 1)
  if not got.ok:
    gPobLuaHost.fnPushNil(L)
    gPobLuaHost.fnPushString(L, "Deflate argument must be a string")
    return 2'i32
  var capLen = uint32(max(64, got.data.len + (got.data.len div 10) + 64))
  var outBuf = newString(int(capLen))
  let srcPtr = if got.data.len > 0: cast[ptr byte](unsafeAddr got.data[0]) else: nil
  let rc = gPobLuaHost.fnCompress2(cast[ptr byte](addr outBuf[0]), addr capLen, srcPtr, uint32(got.data.len), 6)
  if rc != 0:
    gPobLuaHost.fnPushNil(L)
    gPobLuaHost.fnPushString(L, "zlib compress2 failed")
    return 2'i32
  gPobLuaHost.fnPushLString(L, outBuf.cstring, uint(capLen))
  1'i32

proc cbInflate(L: pointer): int32 {.cdecl.} =
  if gPobLuaHost.fnGetTop == nil or gPobLuaHost.fnUncompress == nil:
    return 0'i32
  if gPobLuaHost.fnGetTop(L) < 1:
    gPobLuaHost.fnPushNil(L)
    gPobLuaHost.fnPushString(L, "Inflate expects 1 argument")
    return 2'i32
  let got = readLuaBuf(gPobLuaHost.fnToLString, L, 1)
  if not got.ok:
    gPobLuaHost.fnPushNil(L)
    gPobLuaHost.fnPushString(L, "Inflate argument must be a string")
    return 2'i32
  var capLen = uint32(max(4096, got.data.len * 8))
  for _ in 0 ..< 8:
    var outBuf = newString(int(capLen))
    var dstLen = capLen
    let srcPtr = if got.data.len > 0: cast[ptr byte](unsafeAddr got.data[0]) else: nil
    let rc = gPobLuaHost.fnUncompress(cast[ptr byte](addr outBuf[0]), addr dstLen, srcPtr, uint32(got.data.len))
    if rc == 0:
      gPobLuaHost.fnPushLString(L, outBuf.cstring, uint(dstLen))
      return 1'i32
    if rc == -5:
      capLen = capLen * 4
      continue
    break
  gPobLuaHost.fnPushNil(L)
  gPobLuaHost.fnPushString(L, "zlib uncompress failed")
  2'i32

proc bindCallbacks(h: var PobLuaHost) =
  h.fnPushCClosure(h.L, cbConPrintf, 0)
  h.fnSetField(h.L, LUA_GLOBALSINDEX, "ConPrintf")
  h.fnPushCClosure(h.L, cbConPrintTable, 0)
  h.fnSetField(h.L, LUA_GLOBALSINDEX, "ConPrintTable")
  if h.fnCompress2 != nil:
    h.fnPushCClosure(h.L, cbDeflate, 0)
    h.fnSetField(h.L, LUA_GLOBALSINDEX, "Deflate")
  if h.fnUncompress != nil:
    h.fnPushCClosure(h.L, cbInflate, 0)
    h.fnSetField(h.L, LUA_GLOBALSINDEX, "Inflate")

proc execFileInLua(h: var PobLuaHost, filePath: string): bool =
  let data = try: readFile(filePath) except CatchableError:
    h.lastError = "Falha ao ler " & filePath
    return false
  let chunkName = "@" & toPosixPath(filePath)
  let cptr = if data.len > 0: data.cstring else: "".cstring
  if h.fnLoadBuffer(h.L, cptr, uint(data.len), chunkName.cstring) != 0:
    h.lastError = "Lua load error (" & extractFilename(filePath) & "): " & h.readTopString()
    h.fnSetTop(h.L, 0)
    return false
  if h.fnPCall(h.L, 0, LUA_MULTRET, 0) != 0:
    h.lastError = "Lua runtime error (" & extractFilename(filePath) & "): " & h.readTopString()
    h.fnSetTop(h.L, 0)
    return false
  h.fnSetTop(h.L, 0)
  true

proc shutdownPobLuaHost*(h: var PobLuaHost) =
  if h.L != nil and h.fnClose != nil:
    h.fnClose(h.L)
    h.L = nil
  when defined(windows):
    if h.dllHandle != nil:
      discard FreeLibrary(h.dllHandle)
      h.dllHandle = nil
    for dh in h.depHandles:
      if dh != nil: discard FreeLibrary(dh)
  else:
    if h.dllHandle != nil:
      unloadLib(cast[LibHandle](h.dllHandle))
      h.dllHandle = nil
    for dh in h.depHandles:
      if dh != nil: unloadLib(cast[LibHandle](dh))
  h.depHandles.setLen(0)
  h.loaded = false
  h.booted = false
  h.fnCompress2 = nil
  h.fnUncompress = nil

proc resolveLayout(pobDir: string): tuple[prog, runtime, luaMods, luaDll: string] =
  let dll = findLua51Dll(pobDir)
  if dll.len == 0: return ("", "", "", "")
  let rt = parentDir(dll)
  let prog = if fileExists(pobDir / "Launch.lua"): pobDir
             elif dirExists(pobDir / "src") and fileExists(pobDir / "src" / "Launch.lua"): pobDir / "src"
             else: pobDir
  let mods = if dirExists(pobDir / "lua"): pobDir / "lua"
             elif dirExists(rt / "lua"): rt / "lua"
             elif dirExists(prog / "lua"): prog / "lua"
             else: prog
  (prog, rt, mods, dll)

proc bootPobLuaHost*(h: var PobLuaHost, pobDir, repoRoot: string): bool =
  if h.booted and h.pobDir == pobDir and h.L != nil:
    return true
  shutdownPobLuaHost(h)
  h.pobDir = pobDir
  h.repoRoot = repoRoot
  let lay = resolveLayout(pobDir)
  if lay.luaDll.len == 0:
    h.lastError = "POB2_MISSING: lua51.dll nao encontrado"
    return false
  h.programPath = lay.prog
  h.runtimePath = lay.runtime
  h.luaModulesPath = lay.luaMods
  h.luaDllPath = lay.luaDll

  when defined(windows):
    discard SetDllDirectoryW(newWideCString(h.runtimePath))
    for dep in ["zlib1.dll", "libcurl.dll", "lcurl.dll"]:
      let dp = h.runtimePath / dep
      if fileExists(dp):
        let dh = loadLibCompat(dp)
        if dh != nil:
          h.depHandles.add(dh)
          if dep == "zlib1.dll":
            h.fnCompress2 = cast[ZlibCompress2Fn](symCompat(dh, "compress2"))
            h.fnUncompress = cast[ZlibUncompressFn](symCompat(dh, "uncompress"))
  else:
    for zp in ["/usr/lib/x86_64-linux-gnu/libz.so.1", "/usr/lib/libz.so.1", "libz.so.1"]:
      let dh = loadLibCompat(zp)
      if dh != nil:
        h.depHandles.add(dh)
        h.fnCompress2 = cast[ZlibCompress2Fn](symCompat(dh, "compress2"))
        h.fnUncompress = cast[ZlibUncompressFn](symCompat(dh, "uncompress"))
        break

  let modH = loadLibCompat(h.luaDllPath)
  if modH == nil:
    h.lastError = "loadLib falhou: " & h.luaDllPath
    return false
  h.dllHandle = modH
  h.fnNewState = cast[LuaNewStateFn](symCompat(modH, "luaL_newstate"))
  h.fnClose = cast[LuaCloseFn](symCompat(modH, "lua_close"))
  h.fnOpenLibs = cast[LuaOpenLibsFn](symCompat(modH, "luaL_openlibs"))
  h.fnLoadBuffer = cast[LuaLoadBufferFn](symCompat(modH, "luaL_loadbuffer"))
  h.fnLoadString = cast[LuaLoadStringFn](symCompat(modH, "luaL_loadstring"))
  h.fnPCall = cast[LuaPCallFn](symCompat(modH, "lua_pcall"))
  h.fnGetField = cast[LuaGetFieldFn](symCompat(modH, "lua_getfield"))
  h.fnSetField = cast[LuaSetFieldFn](symCompat(modH, "lua_setfield"))
  h.fnPushLString = cast[LuaPushLStringFn](symCompat(modH, "lua_pushlstring"))
  h.fnPushString = cast[LuaPushStringFn](symCompat(modH, "lua_pushstring"))
  h.fnPushNil = cast[LuaPushNilFn](symCompat(modH, "lua_pushnil"))
  h.fnPushCClosure = cast[LuaPushCClosureFn](symCompat(modH, "lua_pushcclosure"))
  h.fnToLString = cast[LuaToLStringFn](symCompat(modH, "lua_tolstring"))
  h.fnGetTop = cast[LuaGetTopFn](symCompat(modH, "lua_gettop"))
  h.fnSetTop = cast[LuaSetTopFn](symCompat(modH, "lua_settop"))

  if h.fnNewState == nil or h.fnOpenLibs == nil or h.fnLoadBuffer == nil or
     h.fnLoadString == nil or h.fnPCall == nil or h.fnGetField == nil or
     h.fnSetField == nil or h.fnPushLString == nil or h.fnPushString == nil or
     h.fnPushNil == nil or h.fnPushCClosure == nil or h.fnToLString == nil or
     h.fnGetTop == nil or h.fnSetTop == nil or h.fnClose == nil:
    h.lastError = "Simbolos Lua 5.1 ausentes em lua51.dll"
    shutdownPobLuaHost(h)
    return false

  h.L = h.fnNewState()
  if h.L == nil:
    h.lastError = "luaL_newstate retornou nil"
    shutdownPobLuaHost(h)
    return false
  h.fnOpenLibs(h.L)
  h.loaded = true

  let luaDir = absolutePath(repoRoot) / "lua"
  let wrapperPath = luaDir / "pob_headless_wrapper.lua"
  let defPath = luaDir / "pob_simplegraphic.def.lua"
  if not fileExists(wrapperPath) or not fileExists(defPath):
    h.lastError = "Scripts Lua headless nao encontrados em " & luaDir
    shutdownPobLuaHost(h)
    return false

  let src = toPosixPath(h.programPath)
  let rt = toPosixPath(h.runtimePath)
  let mods = toPosixPath(h.luaModulesPath)
  let prelude =
    "POE2VALUE_POB_PROGRAM = \"" & luaQuoteStr(src) & "\"\n" &
    "POE2VALUE_SIMPLEGRAPHIC_DEF = \"" & luaQuoteStr(toPosixPath(defPath)) & "\"\n" &
    "package.path = table.concat({ \"" & luaQuoteStr(src) & "/?.lua\", \"" & luaQuoteStr(src) & "/?/init.lua\", \"" & luaQuoteStr(mods) & "/?.lua\", \"" & luaQuoteStr(mods) & "/?/init.lua\", package.path }, \";\")\n" &
    "package.cpath = table.concat({ \"" & luaQuoteStr(mods) & "/?.so\", \"" & luaQuoteStr(rt) & "/?.so\", \"" & luaQuoteStr(rt) & "/?.dll\", package.cpath }, \";\")\n" &
    "arg = { [0] = \"" & luaQuoteStr(toPosixPath(wrapperPath)) & "\" }\n" &
    "io.stdout:setvbuf(\"no\")\n" &
    "io.stdout = io.stderr\n" &
    "local _orig_req = require\n" &
    "dofile(\"" & luaQuoteStr(toPosixPath(wrapperPath)) & "\")\n" &
    "require = _orig_req\n"

  let prevCwd = getCurrentDir()
  try:
    setCurrentDir(h.programPath)
    if h.fnLoadString(h.L, prelude.cstring) != 0 or h.fnPCall(h.L, 0, 0, 0) != 0:
      h.lastError = "Bootstrap headless PoB2 falhou: " & h.readTopString()
      h.fnSetTop(h.L, 0)
      shutdownPobLuaHost(h)
      return false
  finally:
    try: setCurrentDir(prevCwd) except CatchableError: discard

  h.bindCallbacks()
  h.booted = true
  h.lastError = ""
  true

proc loadCustomLuaScript*(h: var PobLuaHost, scriptPath: string): bool =
  if not h.booted or h.L == nil:
    h.lastError = "POB2_MISSING"
    return false
  let absScript = absolutePath(scriptPath)
  if not fileExists(absScript):
    h.lastError = "Script Lua nao encontrado: " & absScript
    return false
  let prevCwd = getCurrentDir()
  try:
    setCurrentDir(h.programPath)
    if not h.execFileInLua(absScript): return false
  finally:
    try: setCurrentDir(prevCwd) except CatchableError: discard
  true

proc dispatchCustomLuaRpc*(h: var PobLuaHost, globalFn, methodName, paramsJson: string): tuple[ok: bool, rawJson, error: string] =
  if not h.booted or h.L == nil:
    return (false, "", if h.lastError.len > 0: h.lastError else: "POB2_MISSING")
  inc h.reqId
  var pNode: JsonNode
  try: pNode = parseJson(paramsJson)
  except CatchableError: pNode = newJObject()
  let reqStr = $(%*{"id": h.reqId, "method": methodName, "params": pNode})
  let prevCwd = getCurrentDir()
  try:
    setCurrentDir(h.programPath)
    h.fnSetTop(h.L, 0)
    h.fnGetField(h.L, LUA_GLOBALSINDEX, globalFn.cstring)
    h.fnPushLString(h.L, reqStr.cstring, uint(reqStr.len))
    if h.fnPCall(h.L, 1, 1, 0) != 0:
      let errMsg = h.readTopString()
      h.fnSetTop(h.L, 0)
      h.lastError = errMsg
      return (false, "", errMsg)
    let outStr = h.readTopString()
    h.fnSetTop(h.L, 0)
    return (true, outStr, "")
  finally:
    try: setCurrentDir(prevCwd) except CatchableError: discard
