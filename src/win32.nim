## win32 dispatch: original no Windows, shim Linux mínimo (só o que o builder usa).
when defined(windows):
  include win32_windows
else:
  import std/[os, strutils, httpclient, times]

  type
    HWND* = pointer
    HINSTANCE* = pointer
    HANDLE* = pointer
    BOOL* = int32
    UINT* = uint32
    DWORD* = uint32
    WORD* = uint16
    HttpResponse* = object
      statusCode*: int
      headersRaw*: string
      body*: string
      error*: string

  const ERROR_ALREADY_EXISTS* = 183'u32

  proc Sleep*(dwMilliseconds: DWORD) = sleep(int(dwMilliseconds))
  proc GetTickCount64*(): uint64 = uint64(epochTime() * 1000.0)
  proc GetTickCount*(): DWORD = DWORD(GetTickCount64() and 0xffffffff'u64)
  proc GetLastError*(): DWORD = 0
  proc CreateMutexW*(a: pointer, b: BOOL, name: WideCString): HANDLE = cast[HANDLE](1)
  proc CloseHandle*(h: HANDLE): BOOL = 1
  proc getWorkingSetMB*(): float =
    try:
      for line in lines("/proc/self/status"):
        if line.startsWith("VmRSS:"):
          return parseFloat(line.splitWhitespace()[1]) / 1024.0
    except CatchableError: discard
    0.0

  proc httpRequest*(httpMethod, host, pathAndQuery: string,
                    extraHeaders = "", body = "",
                    timeoutMs = 12000'i32, useTls = true): HttpResponse =
    let url = (if useTls: "https://" else: "http://") & host & pathAndQuery
    var headers = newHttpHeaders()
    headers["User-Agent"] = "poe2-stockfish-linux/0.1 (uso pessoal)"
    for line in extraHeaders.splitLines():
      let t = line.strip()
      if t.len > 0 and ':' in t:
        let p = t.split(':', 1)
        headers[p[0].strip()] = p[1].strip()
    let client = newHttpClient(timeout = int(timeoutMs), headers = headers)
    defer: client.close()
    try:
      let resp = if httpMethod.toUpperAscii() == "POST":
                   client.post(url, body = body)
                 else:
                   client.get(url)
      result.statusCode = resp.code.int
      result.body = resp.body
      result.headersRaw = $resp.headers
    except CatchableError as e:
      result.error = e.msg
