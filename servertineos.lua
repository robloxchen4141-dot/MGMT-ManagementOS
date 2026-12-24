-- ServertineOS - OpenSecurity device manager
-- Safe discovery only: device methods are displayed, never invoked automatically.
local component=require("component")
local event=require("event")
local source=debug.getinfo(1,"S").source
local here=source:sub(1,1)=="@" and source:sub(2):match("^(.*)/[^/]+$") or "/mgmt"
here=here or "/mgmt"
local function path(p) return here.."/"..p end
local uiChunk,uiErr=loadfile(path("core/ui.lua"))
if not uiChunk then error("UI-Modul fehlt: "..tostring(uiErr)) end
local ui=uiChunk()
ui.init()
local w,h=ui.size()
local adapterPath=path("core/adapters/opensecurity.lua")
local data={detected=0,devices={},errors={}}
local page="devices"
local selected=1
local function scan()
 local f,e=loadfile(adapterPath)
 if not f then return {detected=0,devices={},errors={"Adapter fehlt: "..tostring(e)}} end
 local good,adapter=pcall(f)
 if not good then return {detected=0,devices={},errors={tostring(adapter)}} end
 local worked,result=pcall(adapter.scan,component)
 if worked and type(result)=="table" then return result end
 return {detected=0,devices={},errors={tostring(result)}}
end
local function drawDevices()
 ui.clear(); ui.header("SER VERTINE OS","Security Management")
 ui.text(3,5,"OpenSecurity-Geraete erkannt: "..tostring(data.detected),0x55C8FF)
 if data.detected==0 then
  ui.text(3,8,"Keine passenden Geraete gefunden.")
  for i,v in ipairs(data.errors or {}) do ui.text(3,9+i,tostring(v)) end
 else
  for i=1,math.min(data.detected,h-12) do
   local d=data.devices[i]
   local y=7+(i-1)*2
   ui.appIcon(4,y,"S")
   ui.text(13,y+1,(i==selected and "> " or "  ")..tostring(d.label).." ["..tostring(d.componentType).."]",i==selected and 0x55C8FF or 0xEAF2FF)
  end
 end
 ui.text(3,h-3,"[NEU SCANNEN]",0x55C8FF)
 ui.text(25,h-3,"[DESKTOP]",0x55C8FF)
 ui.text(3,h-2,"Geraet antippen fuer API-Details | ESC zurueck",0x9DB4D0)
end
local function drawDetail(d)
 ui.clear(); ui.header("SER VERTINE OS","Device Inspector")
 ui.text(3,5,"Geraet: "..tostring(d.label),0x55C8FF)
 ui.text(3,6,"Typ: "..tostring(d.componentType))
 ui.text(3,7,"Adresse: "..tostring(d.address))
 ui.text(3,9,"Verfuegbare Methoden:")
 local methods=d.methods or {}
 if #methods==0 then ui.text(5,11,tostring(d.methodsError or "Keine Methoden gemeldet."))
 else
  local first=math.max(1,selectedMethod or 1)
  for i=first,math.min(#methods,first+h-14) do ui.text(5,10+i-first,tostring(methods[i])) end
 end
 ui.text(3,h-2,"[ZURUECK]",0x55C8FF)
 ui.text(18,h-2,"Methoden werden hier nur angezeigt.",0x9DB4D0)
end
data=scan()
while true do
 if page=="devices" then drawDevices() else drawDetail(data.devices[selected]) end
 local name,addr,x,y,button=event.pull()
 if name=="touch" or name=="drop" then
  if page=="detail" then
   if y>=h-3 then page="devices" end
  else
   if y>=h-4 and x<22 then data=scan(); selected=1
   elseif y>=h-4 and x>=22 then break
   elseif y>=7 then
    local index=math.floor((y-7)/2)+1
    if data.devices[index] then selected=index; page="detail" end
   end
  end
 elseif name=="key_down" then
  if x==1 or y==1 then if page=="detail" then page="devices" else break end end
 end
end
ui.clear()
