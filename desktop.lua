-- MGMT 2.0 desktop
local component=require("component")
local event=require("event")
local computer=require("computer")
local src=debug.getinfo(1,"S").source or ""
local ROOT=src:sub(1,1)=="@" and src:sub(2):match("^(.*)/[^/]+$") or "/mgmt"
local uiChunk,err=loadfile(ROOT.."/core/ui.lua")
if not uiChunk then error("UI-Modul fehlt: "..tostring(err)) end
local ui=uiChunk(); ui.init()
local W,H=ui.size()
local function waitBack()
  while true do
    local name,_,a,b=event.pull()
    if name=="key_down" and (a==113 or a==81 or b==1) then return end
    if name=="touch" and b>=H-2 then return end
  end
end
local function show(title,lines)
  ui.clear(); ui.header("MGMT MANAGEMENTOS",title)
  for i,line in ipairs(lines) do if i<H-7 then ui.text(3,4+i,line) end end
  ui.footer("Q oder unten antippen = Zurueck")
  waitBack()
end
local function app(file)
  local f,e=loadfile(ROOT.."/"..file)
  if not f then show("Startfehler",{tostring(e)}); return end
  local ok,why=pcall(f)
  if not ok then show("App-Fehler",{tostring(why)}) end
end
local run=true
while run do
  ui.clear(); ui.header("MGMT MANAGEMENTOS","Desktop 2.0")
  ui.text(3,5,"Waehle eine Anwendung:",0x9DB4D0)
  ui.text(4,8,"[1] ServertineOS",0x55C8FF)
  ui.text(4,11,"[2] Hardware Monitor",0x55C8FF)
  ui.text(4,14,"[3] Compatibility Center",0x55C8FF)
  ui.text(4,17,"[Q] OpenOS",0xFFFFFF)
  ui.text(3,H-2,"RAM frei: "..math.floor(computer.freeMemory()/1024).." KB",0x9DB4D0)
  ui.footer("Taste 1-3 oder Touchscreen | Q beendet")
  local name,_,a,b=event.pull()
  if name=="key_down" then
    if a==113 or a==81 or b==1 then run=false
    elseif a==49 then app("servertineos.lua")
    elseif a==50 then
      local hw=loadfile(ROOT.."/core/hardware.lua")()
      local list=hw.scan(component); local lines={}
      for i,d in ipairs(list) do lines[#lines+1]=d.type.." "..d.address:sub(1,8) end
      show("Hardware Monitor",lines)
    elseif a==51 then
      local mod=loadfile(ROOT.."/core/compat.lua")()
      local data=mod.scan(component); local lines={}
      for _,v in ipairs(data.integrations) do lines[#lines+1]=v.name..": "..v.status end
      show("Compatibility Center",lines)
    end
  elseif name=="touch" then
    if b>=7 and b<=9 then app("servertineos.lua")
    elseif b>=10 and b<=12 then
      local hw=loadfile(ROOT.."/core/hardware.lua")(); local list=hw.scan(component); local lines={}
      for _,d in ipairs(list) do lines[#lines+1]=d.type.." "..d.address:sub(1,8) end
      show("Hardware Monitor",lines)
    elseif b>=13 and b<=15 then
      local mod=loadfile(ROOT.."/core/compat.lua")(); local data=mod.scan(component); local lines={}
      for _,v in ipairs(data.integrations) do lines[#lines+1]=v.name..": "..v.status end
      show("Compatibility Center",lines)
    elseif b>=16 then run=false end
  end
end
ui.clear(); ui.reset()
