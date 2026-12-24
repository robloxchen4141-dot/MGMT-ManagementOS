-- MGMT Desktop 1.0 - stable touch and keyboard launcher
local component=require("component")
local computer=require("computer")
local event=require("event")
local source=debug.getinfo(1,"S").source or ""
local ROOT=(source:sub(1,1)=="@" and source:sub(2):match("^(.*)/[^/]+$")) or "/mgmt"
local uiChunk,uiErr=loadfile(ROOT.."/core/ui.lua")
if not uiChunk then error("UI-Modul fehlt: "..tostring(uiErr)) end
local ui=uiChunk()
local displayOk,displayError=ui.init()
local W,H=ui.size()
local apps={{name="ServertineOS",file="servertineos.lua",key=1,desc="OpenSecurity"},{name="Hardware",key=2,desc="Komponenten"},{name="Kompatibilitaet",key=3,desc="Mod-Adapter"}}
local function waitReturn()
  while true do
    local n,addr,a,b=event.pull()
    if n=="key_down" and (a==113 or a==81 or b==1) then return end
    if n=="touch" and b>=H-3 then return end
  end
end
local function show(title,lines)
  ui.clear(); ui.header("MGMT MANAGEMENTOS",title)
  for i=1,#lines do ui.text(3,5+i,lines[i]) end
  ui.footer("Q/ESC oder Zurueck antippen")
  waitReturn()
end
local function hardwarePage()
  local lines={}
  for address,kind in component.list() do lines[#lines+1]=tostring(kind).."  "..tostring(address):sub(1,8) end
  table.sort(lines)
  show("Hardware Monitor",lines)
end
local function compatPage()
  local lines={}
  local f,e=loadfile(ROOT.."/core/compat.lua")
  if not f then lines[1]="Kompatibilitaetsmodul fehlt: "..tostring(e)
  else
    local ok,mod=pcall(f)
    if ok and mod and mod.scan then
      local good,data=pcall(mod.scan,component)
      if good then
        for _,v in ipairs(data.integrations or {}) do lines[#lines+1]=v.name..": "..v.status end
        lines[#lines+1]=""
        lines[#lines+1]="Erkannte Komponenten: "..tostring(data.total)
      else lines[1]="Scanfehler: "..tostring(data) end
    else lines[1]="Modulfehler: "..tostring(mod) end
  end
  show("Compatibility Center",lines)
end
local function launch(path)
  local f,e=loadfile(ROOT.."/"..path)
  if not f then show("Startfehler",{"Datei nicht gefunden:",tostring(e)}); return end
  local ok,err=pcall(f)
  if not ok then show("App abgestuerzt",{tostring(err)}) end
end
local running=true
while running do
  ui.clear(); ui.header("MGMT MANAGEMENTOS","Desktop 1.0")
  ui.text(3,5,"ManagementOS",0x55C8FF)
  ui.text(3,7,"Waehle eine Anwendung:",0x9DB4D0)
  ui.text(4,10,"[1] SER VERTINE OS",0x55C8FF)
  ui.text(4,12,"[2] Hardware Monitor",0x55C8FF)
  ui.text(4,14,"[3] Compatibility Center",0x55C8FF)
  ui.text(4,17,"[Q] Ausschalten / zurueck zu OpenOS",0xFFFFFF)
  ui.text(3,H-3,"RAM frei: "..math.floor(computer.freeMemory()/1024).." KB",0x9DB4D0)
  if not displayOk then ui.text(3,H-5,"Grafik nicht verfuegbar: "..tostring(displayError),0xFFB454) end
  ui.footer("Tastatur 1-3 oder Touchscreen verwenden")
  local name,address,a,b=event.pull()
  if name=="key_down" then
    if a==113 or a==81 or b==1 then running=false
    elseif a==49 then launch("servertineos.lua")
    elseif a==50 then hardwarePage()
    elseif a==51 then compatPage() end
  elseif name=="touch" then
    local x,y=a,b
    if y>=9 and y<=11 then launch("servertineos.lua")
    elseif y>=11 and y<=13 then hardwarePage()
    elseif y>=13 and y<=15 then compatPage()
    elseif y>=16 and y<=19 then running=false end
  end
end
ui.clear(); ui.reset()
