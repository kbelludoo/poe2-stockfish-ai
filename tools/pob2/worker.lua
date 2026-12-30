-- Worker persistente do PoB2 oficial para validação em lote via stdin/stdout.
-- Inicializa Modules/Main uma única vez e nunca encerra por erro de 1 build.
arg={}
package.path="lua/?.lua;lua/?/init.lua;?.lua;"..package.path
package.cpath="./?.dll;"..package.cpath
function LoadModule(path,...) return assert(loadfile(path:match("%.lua$") and path or path..".lua"))(...) end
function PCall(f,...)
  local ok,a,b,c=pcall(f,...)
  if not ok then return a end
  return nil,a,b,c
end
function PLoadModule(...) return PCall(LoadModule,...) end
local function nop() end
local function zero() return 0 end
local function no() return false end
function GetScreenSize() return 1920,1080 end
GetVirtualScreenSize=GetScreenSize
GetCursorPos=GetScreenSize
function GetTime() return math.floor(os.clock()*1000) end
function GetScriptPath() return "." end
GetRuntimePath=GetScriptPath
function NewImageHandle() return { Load=nop,Unload=nop,IsValid=no,ImageSize=GetScreenSize,GetSize=GetScreenSize,IsLoading=no } end
function ConPrintf(...) end
function NewFileSearch() end
for _,k in ipairs({"SetWindowTitle","ConExecute","ConClear","MakeDir","SetDrawColor","DrawString","DrawImage","DrawImageQuad","SetDrawLayer","SetViewport","SetCursorPos","SetCursorShape","SetDrawSubLayer","SetMainObject","SetCallback","SetScreenSize","RenderInit"}) do _G[k]=nop end
IsKeyDown=no
GetStringWidth=zero
DrawStringWidth=zero
GetStringWidthUTF8=zero
DrawStringCursorIndex=zero
APP_NAME="Path of Building (PoE2)"
launch={devMode=false,installedMode=false,versionNumber="0.27.0",versionBranch="master",subScripts={},ShowErrMsg=function(_,...) error(string.format(...)) end}

local main=LoadModule("Modules/Main")
launch.main=main
main:Init()
io.stdout:setvbuf("line")
io.stdout:write("READY|"..tostring(launch.versionNumber).."\n")
io.stdout:flush()

local evalCount=0
local function optNum(v)
  if v == nil then return "NA" end
  return tostring(v)
end
local function evalOne(path)
  local f,ferr=io.open(path,"rb")
  if not f then error("open failed: "..tostring(ferr)) end
  local xml=f:read("*a")
  f:close()
  local b=LoadModule("Modules/Build")
  main.modes.BUILD=b
  b:Init(false,"TorchNim",xml)
  local o=b.calcsTab.mainOutput
  local env=b.calcsTab.mainEnv
  local skill=env.player.mainSkill
  local pts,asc=b.spec:CountAllocNodes()
  local count=0
  for slot,_ in pairs(env.player.itemList) do
    if not slot:match("Jewel") then count=count+1 end
  end
  local mainDps = o.CombinedDPS or o.TotalDPS
  if (mainDps == nil or mainDps == 0) and o.Minion then
    mainDps = o.Minion.CombinedDPS or o.Minion.TotalDPS or mainDps
  end
  local vals={
    optNum(mainDps),
    optNum(o.TotalEHP),
    optNum(o.PhysicalMaximumHitTaken),
    optNum(o.Life),
    optNum(o.EnergyShield),
    optNum(pts),
    optNum(skill and skill.supportList and #skill.supportList or nil),
    tostring(skill and skill.activeEffect and skill.activeEffect.grantedEffect and skill.activeEffect.grantedEffect.name or ""),
    tostring(b.spec.curClassName or ""),
    tostring(b.spec.curAscendClassName or ""),
    optNum(o.Str),
    optNum(o.Dex),
    optNum(o.Int),
    optNum(o.SpiritUnreserved),
    optNum(o.FullDPS),
    optNum(o.SpiritReserved)
  }
  for i=1,#vals do
    vals[i]=vals[i]:gsub("[|\r\n]"," ")
  end
  evalCount=evalCount+1
  if evalCount % 25 == 0 then collectgarbage("collect") end
  return table.concat(vals,"|")
end

while true do
  local line=io.stdin:read("*l")
  if not line then break end
  line=line:gsub("\r$","")
  if line=="QUIT" or line=="" then break end
  local ok,res=xpcall(function() return evalOne(line) end, function(e) return tostring(e):gsub("[|\r\n]"," ") end)
  if ok then
    io.stdout:write("OK|"..res.."\n")
  else
    io.stdout:write("ERR|"..res.."\n")
  end
  io.stdout:flush()
end
