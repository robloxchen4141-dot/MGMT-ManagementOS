-- ServertineOS 2.0 - OpenSecurity management app
local component=require("component")
local event=require("event")
local src=debug.getinfo(1,"S").source or ""
local ROOT=src:sub(1,1)=="@" and src:sub(2):match("^(.*)/[^/]+$") or "/mgmt"
local chunk,err=loadfile(ROOT.."/core/ui.lua")
if not chunk then error("ServertineOS: UI-Modul fehlt: "..tostring(err)) end
local ui=chunk(); ui.init()
local W,H=ui.size()
local function find(kindPart)
  local out={}
  for address,kind in component.list() do
    local low=tostring(kind):lower()
    if low:find(kindPart,1,true) then
      local ok,p=pcall(component.proxy,address)
      if ok and p then out[#out+1]={address=address,kind=tostring(kind),proxy=p} end
    end
  end
  return out
end
local writers=find("cardwriter")
local alarms=find("alarm")
local page="home"
local note="Bereit"
local data,name="", "Access Card"
local selectedField=1
local locked=false
local sounds={"klaxon1"}
local soundIndex=1
local confirm=false
local function refresh()
  writers=find("cardwriter"); alarms=find("alarm")
  note="Geraete aktualisiert."
end
local function invoke(proxy,method,...)
  local ok,fn=pcall(function() return proxy[method] end)
  if not ok or type(fn)~="function" then return false,"Methode "..method.." nicht vorhanden" end
  return pcall(fn,...)
end
local function loadSounds()
  sounds={}
  local a=alarms[1]
  if a then
    local ok,list=invoke(a.proxy,"listSounds")
    if ok and type(list)=="table" then for _,v in pairs(list) do sounds[#sounds+1]=tostring(v) end end
  end
  table.sort(sounds)
  if #sounds==0 then sounds={"klaxon1"} end
  soundIndex=math.min(soundIndex,#sounds)
end
local function draw()
  ui.clear()
  if page=="home" then
    ui.header("SER VERTINE OS","Security Management")
    ui.text(3,6,"[1] Karten-Writer",0x55C8FF)
    ui.text(3,9,"[2] Alarmverwaltung",0x55C8FF)
    ui.text(3,12,"[R] Geraete neu suchen",0x55C8FF)
    ui.text(3,15,"Writer: "..#writers.." | Alarme: "..#alarms,0x9DB4D0)
  elseif page=="writer" then
    ui.header("SER VERTINE OS","Card Writer")
    ui.text(3,5,"Gefundene Writer: "..#writers)
    ui.text(3,7,(selectedField==1 and "> " or "  ").."Daten: "..data)
    ui.text(3,9,(selectedField==2 and "> " or "  ").."Name: "..name)
    ui.text(3,11,"[L] Schreibschutz: "..(locked and "AN" or "AUS"))
    ui.text(3,14,"[W] Karte schreiben")
    ui.text(3,17,"[B] Zurueck")
  else
    ui.header("SER VERTINE OS","Alarmverwaltung")
    ui.text(3,5,"Alarmgeraete: "..#alarms)
    if #alarms>0 then
      ui.text(3,7,"Geraet: "..alarms[1].kind)
      ui.text(3,9,"Signal: "..tostring(sounds[soundIndex]))
      ui.text(3,11,"[N] Signal wechseln")
      ui.text(3,13,"[A] Alarm aktivieren (Bestaetigung)")
      ui.text(3,15,"[S] Alarm stoppen")
    else ui.text(3,9,"Keine Alarm-Komponente erkannt.") end
    ui.text(3,18,"[B] Zurueck")
  end
  ui.text(3,H-2,note,0x9DB4D0)
  ui.footer("Tastatur oder Touch | Q: Desktop")
end
local function writeCard()
  if #writers==0 then note="Kein CardWriter erkannt."; return end
  if data=="" then note="Bitte zuerst Kartendaten eingeben."; return end
  local ok,result=invoke(writers[1].proxy,"write",data,name,locked)
  note=ok and "Write-Aufruf gesendet. Karte ggf. einlegen." or ("Fehler: "..tostring(result))
end
local function alarm(method)
  if #alarms==0 then note="Kein Alarmgeraet erkannt."; return end
  local p=alarms[1].proxy
  if method=="activate" then
    local ok,err=invoke(p,"setAlarm",sounds[soundIndex] or "klaxon1")
    if not ok then note="Signalfehler: "..tostring(err); return end
  end
  local ok,result=invoke(p,method)
  note=ok and ("Befehl gesendet: "..method) or ("Fehler: "..tostring(result))
end
local running=true
while running do
  local ok,err=pcall(draw)
  if not ok then ui.clear(); ui.header("SER VERTINE OS","Anzeigeproblem"); ui.text(2,6,tostring(err)) end
  local ev,_,a,b=event.pull()
  if ev=="key_down" then
    local ch,code=a,b
    if ch==113 or ch==81 or code==1 then running=false
    elseif page=="home" then
      if ch==49 then page="writer"
      elseif ch==50 then page="alarm"; loadSounds()
      elseif ch==114 or ch==82 then refresh() end
    elseif page=="writer" then
      if ch==98 or ch==66 then page="home"
      elseif ch==9 then selectedField=selectedField%2+1
      elseif ch==108 or ch==76 then locked=not locked
      elseif ch==119 or ch==87 then writeCard()
      elseif code==14 then if selectedField==1 then data=data:sub(1,-2) else name=name:sub(1,-2) end
      elseif ch and ch>=32 and ch<=126 then
        if selectedField==1 and #data<64 then data=data..string.char(ch)
        elseif selectedField==2 and #name<32 then name=name..string.char(ch) end
      end
    else
      if ch==98 or ch==66 then page="home"; confirm=false
      elseif ch==110 or ch==78 then soundIndex=soundIndex%#sounds+1
      elseif ch==97 or ch==65 then
        if confirm then alarm("activate"); confirm=false else confirm=true; note="A erneut druecken zum Bestaetigen." end
      elseif ch==115 or ch==83 then alarm("deactivate"); confirm=false end
    end
  elseif ev=="touch" then
    local x,y=a,b
    if page=="home" then
      if y>=5 and y<=7 then page="writer"
      elseif y>=8 and y<=10 then page="alarm"; loadSounds()
      elseif y>=11 and y<=13 then refresh() end
    elseif page=="writer" then
      if y>=6 and y<=8 then selectedField=1
      elseif y>=8 and y<=10 then selectedField=2
      elseif y>=10 and y<=12 then locked=not locked
      elseif y>=13 and y<=15 then writeCard()
      elseif y>=16 and y<=19 then page="home" end
    else
      if y>=10 and y<=12 then soundIndex=soundIndex%#sounds+1
      elseif y>=12 and y<=14 then
        if confirm then alarm("activate"); confirm=false else confirm=true; note="Erneut antippen zum Bestaetigen." end
      elseif y>=14 and y<=16 then alarm("deactivate")
      elseif y>=17 then page="home"; confirm=false end
    end
  end
end
ui.clear(); ui.reset()
