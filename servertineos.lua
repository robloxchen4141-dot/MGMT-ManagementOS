-- ServertineOS 1.0 - OpenSecurity management application
local component=require("component")
local event=require("event")
local source=debug.getinfo(1,"S").source or ""
local ROOT=(source:sub(1,1)=="@" and source:sub(2):match("^(.*)/[^/]+$")) or "/mgmt"
local uiChunk,uiErr=loadfile(ROOT.."/core/ui.lua")
if not uiChunk then error("MGMT UI fehlt: "..tostring(uiErr)) end
local ui=uiChunk()
ui.init()
local W,H=ui.size()
local function devices(part)
  local list={}
  for address,kind in component.list() do
    if string.find(string.lower(tostring(kind)),part,1,true) then
      local ok,p=pcall(component.proxy,address)
      if ok and p then list[#list+1]={address=address,kind=tostring(kind),proxy=p} end
    end
  end
  return list
end
local writers,alarms=devices("cardwriter"),devices("alarm")
local page="home"
local note="Bereit."
local cardData,cardName="", ""
local field,locked=1,false
local alarmIndex,sounds,soundIndex=1,{},1
local confirm=false
local function call(proxy,name,...)
  local ok,fn=pcall(function() return proxy[name] end)
  if not ok or type(fn)~="function" then return false,"Methode "..name.." fehlt" end
  return pcall(fn,...)
end
local function refresh()
  writers,alarms=devices("cardwriter"),devices("alarm")
end
local function getSounds()
  sounds={}
  local d=alarms[alarmIndex]
  if d then
    local ok,list=call(d.proxy,"listSounds")
    if ok and type(list)=="table" then for _,v in pairs(list) do sounds[#sounds+1]=tostring(v) end end
  end
  table.sort(sounds)
  if #sounds==0 then sounds={"klaxon1"} end
  soundIndex=math.min(soundIndex,#sounds)
end
local function draw()
  ui.clear()
  if page=="home" then
    ui.header("SER VERTINE OS","OpenSecurity Control Center")
    ui.text(3,6,"[1] Karten-Writer",0x55C8FF)
    ui.text(3,9,"[2] Alarmverwaltung",0x55C8FF)
    ui.text(3,13,"Writer: "..#writers.." | Alarmgeraete: "..#alarms,0x9DB4D0)
    ui.text(3,H-2,note,0x9DB4D0)
    ui.footer("1/2: Oeffnen | R: Geraete suchen | Q: Desktop")
  elseif page=="writer" then
    ui.header("SER VERTINE OS","Card Writer")
    ui.text(3,5,"Gefundene Writer: "..#writers,0x55C8FF)
    ui.text(3,7,(field==1 and "> " or "  ").."Daten: "..cardData,field==1 and 0x55C8FF or 0xFFFFFF)
    ui.text(3,9,(field==2 and "> " or "  ").."Name: "..cardName,field==2 and 0x55C8FF or 0xFFFFFF)
    ui.text(3,11,"[L] Schreibschutz: "..(locked and "AN" or "AUS"))
    ui.text(3,14,"[W] Karte schreiben",0x65D6A3)
    ui.text(3,17,"[B] Zurueck",0x55C8FF)
    ui.text(3,H-2,note,0x9DB4D0)
    ui.footer("TAB: Feld | Tastatur: Eingabe | W: Schreiben")
  else
    ui.header("SER VERTINE OS","Alarmverwaltung")
    ui.text(3,5,"Alarmgeraete: "..#alarms)
    if #alarms>0 then
      ui.text(3,7,"Geraet "..alarmIndex.."/"..#alarms.." "..alarms[alarmIndex].kind)
      ui.text(3,9,"Signal: "..tostring(sounds[soundIndex] or "-"))
      ui.text(3,11,"[N] Signal wechseln")
      ui.text(3,13,"[A] Alarm aktivieren (zweimal)")
      ui.text(3,15,"[S] Alarm stoppen")
      ui.text(3,17,"[D] Naechstes Geraet")
    else ui.text(3,9,"Keine Alarm-Komponente gefunden.",0xFFB454) end
    ui.text(3,H-2,note,0x9DB4D0)
    ui.footer("B: Zurueck | A: Bestaetigen")
  end
end
local function writeCard()
  if #writers==0 then note="Kein Karten-Writer erkannt."; return end
  if cardData=="" or cardName=="" then note="Daten und Name eingeben."; return end
  local kind=string.lower(writers[1].kind)
  local limit=string.find(kind,"rfid",1,true) and 64 or 128
  if #cardData>limit then note="Maximal "..limit.." Zeichen erlaubt."; return end
  local ok,res=call(writers[1].proxy,"write",cardData,cardName,locked)
  note=ok and "Schreibfunktion aufgerufen; Karte einlegen." or ("Fehler: "..tostring(res))
end
local function alarmAction(method)
  local d=alarms[alarmIndex]
  if not d then note="Kein Alarmgeraet erkannt."; return end
  local ok,res
  if method=="activate" then
    if type(d.proxy.setAlarm)=="function" then
      ok,res=call(d.proxy,"setAlarm",sounds[soundIndex] or "klaxon1")
      if not ok then note="Signalfehler: "..tostring(res); return end
    end
  end
  ok,res=call(d.proxy,method)
  note=ok and "Befehl gesendet: "..method or ("Fehler: "..tostring(res))
end
local running=true
while running do
  local ok,err=pcall(draw)
  if not ok then ui.clear(); ui.header("SER VERTINE OS","UI-Fehler"); ui.text(2,6,tostring(err)) end
  local name,address,a,b=event.pull()
  if name=="key_down" then
    local char,code=a,b
    if char==113 or char==81 then running=false
    elseif char==114 or char==82 then refresh(); note="Geraete neu gesucht."
    elseif page=="home" then
      if char==49 then page="writer"
      elseif char==50 then page="alarm"; getSounds() end
    elseif page=="writer" then
      if char==98 or char==66 then page="home"
      elseif char==108 or char==76 then locked=not locked
      elseif char==119 or char==87 then writeCard()
      elseif code==15 then field=field%2+1
      elseif code==14 then
        if field==1 then cardData=cardData:sub(1,-2) else cardName=cardName:sub(1,-2) end
      elseif char and char>=32 and char<=126 then
        if field==1 then cardData=cardData..string.char(char) else cardName=cardName..string.char(char) end
      end
    else
      if char==98 or char==66 then page="home"; confirm=false
      elseif char==110 or char==78 then soundIndex=soundIndex%#sounds+1
      elseif char==100 or char==68 then if #alarms>1 then alarmIndex=alarmIndex%#alarms+1; getSounds() end
      elseif char==97 or char==65 then
        if confirm then alarmAction("activate"); confirm=false
        else confirm=true; note="A erneut druecken zum Bestaetigen." end
      elseif char==115 or char==83 then alarmAction("deactivate"); confirm=false end
    end
  elseif name=="touch" then
    local x,y=a,b
    if page=="home" then
      if y>=5 and y<=7 then page="writer"
      elseif y>=8 and y<=10 then page="alarm"; getSounds() end
    elseif page=="writer" then
      if y>=6 and y<=8 then field=1
      elseif y>=8 and y<=10 then field=2
      elseif y>=10 and y<=12 then locked=not locked
      elseif y>=13 and y<=15 then writeCard()
      elseif y>=16 and y<=18 then page="home" end
    else
      if y>=10 and y<=12 then soundIndex=soundIndex%#sounds+1
      elseif y>=12 and y<=14 then
        if confirm then alarmAction("activate"); confirm=false else confirm=true; note="Erneut antippen zum Bestaetigen." end
      elseif y>=14 and y<=16 then alarmAction("deactivate")
      elseif y>=16 and y<=18 and #alarms>1 then alarmIndex=alarmIndex%#alarms+1; getSounds()
      elseif y>=H-2 then page="home"; confirm=false end
    end
  end
end
ui.clear()
