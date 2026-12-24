-- ServertineOS - OpenSecurity control panel for OpenComputers
-- Supports OpenSecurity Card Writer and Alarm components.
-- No weapon/turret controls are exposed.
local component=require("component")
local event=require("event")
local source=debug.getinfo(1,"S").source
local here=source:sub(1,1)=="@" and source:sub(2):match("^(.*)/[^/]+$") or "/mgmt"
here=here or "/mgmt"
local uiChunk,uiErr=loadfile(here.."/core/ui.lua")
if not uiChunk then error("UI-Modul fehlt: "..tostring(uiErr)) end
local ui=uiChunk()
ui.init()
local w,h=ui.size()

local function findDevices(part)
 local out={}
 for address,kind in component.list() do
  if string.find(string.lower(tostring(kind)),part,1,true) then
   local ok,proxy=pcall(component.proxy,address)
   if ok and proxy then out[#out+1]={address=address,kind=kind,proxy=proxy} end
  end
 end
 return out
end
local writers=findDevices("cardwriter")
local alarms=findDevices("alarm")
local page="home"
local message="Bereit."
local dataText=""
local displayName=""
local activeField=1
local lockCard=false
local selectedAlarm=1
local sounds={}
local soundIndex=1
local confirmAlarm=false

local function refreshDevices()
 writers=findDevices("cardwriter")
 alarms=findDevices("alarm")
end
local function getSounds()
 sounds={}
 local d=alarms[selectedAlarm]
 if d and type(d.proxy.listSounds)=="function" then
  local ok,result=pcall(d.proxy.listSounds)
  if ok and type(result)=="table" then
   for _,v in pairs(result) do sounds[#sounds+1]=tostring(v) end
   table.sort(sounds)
  else message="listSounds Fehler: "..tostring(result) end
 end
 if #sounds==0 then sounds={"klaxon1","klaxon2"} end
 soundIndex=math.min(soundIndex,#sounds)
end
local function drawHome()
 ui.clear(); ui.header("SER VERTINE OS","Security Management")
 ui.text(3,5,"OpenSecurity-Steuerzentrale",0x55C8FF)
 ui.text(4,8,"[1] RFID / Mag-Karten schreiben",0xFFFFFF)
 ui.text(4,11,"[2] Alarmanlage verwalten",0xFFFFFF)
 ui.text(4,15,"Karten-Writer gefunden: "..#writers,0x9DB4D0)
 ui.text(4,16,"Alarm-Komponenten gefunden: "..#alarms,0x9DB4D0)
 ui.text(3,h-3,"[Desktop]",0x55C8FF)
 ui.text(3,h-2,message,0x9DB4D0)
end
local function drawWriter()
 ui.clear(); ui.header("SER VERTINE OS","Card Writer")
 ui.text(3,5,"Writer: "..#writers.." | Datenlimit: RFID 64 / Mag 128 Zeichen",0x55C8FF)
 ui.text(3,7,"Kartendaten: "..(activeField==1 and ">" or " ")..dataText,activeField==1 and 0x55C8FF or 0xFFFFFF)
 ui.text(3,9,"Anzeigename: "..(activeField==2 and ">" or " ")..displayName,activeField==2 and 0x55C8FF or 0xFFFFFF)
 ui.text(3,11,"Schreibschutz: "..(lockCard and "AN" or "AUS").."  [Umschalten]",0xEAF2FF)
 ui.text(3,14,"[ KARTE SCHREIBEN ]",0x55C8FF)
 ui.text(3,17,"[ ZURUECK ]",0x55C8FF)
 ui.text(3,h-2,message,0x9DB4D0)
 ui.text(3,h-3,"Feld antippen, dann mit Tastatur schreiben.",0x9DB4D0)
end
local function drawAlarm()
 ui.clear(); ui.header("SER VERTINE OS","Alarm Control")
 ui.text(3,5,"Alarmgeraete: "..#alarms,0x55C8FF)
 if #alarms==0 then
  ui.text(3,8,"Kein OpenSecurity-Alarm gefunden.")
 else
  ui.text(3,7,"Geraet "..selectedAlarm..": "..tostring(alarms[selectedAlarm].kind))
  ui.text(3,8,"Sound: "..tostring(sounds[soundIndex] or "Standard"))
  ui.text(3,11,"[ SOUND WECHSELN ]",0xFFFFFF)
  ui.text(3,13,"[ ALARM AUSLOESEN ]",0xFFAA55)
  ui.text(3,15,"[ ALARM STOPPEN ]",0x55C8FF)
  if confirmAlarm then ui.text(3,17,"Nochmal antippen zum Bestaetigen!",0xFFAA55) end
 end
 ui.text(3,h-3,"[ ZURUECK ]",0x55C8FF)
 ui.text(3,h-2,message,0x9DB4D0)
end
local function draw()
 if page=="home" then drawHome()
 elseif page=="writer" then drawWriter()
 elseif page=="alarm" then drawAlarm() end
end
local function writeCard()
 if #writers==0 then message="Kein Card Writer verbunden."; return end
 if dataText=="" or displayName=="" then message="Bitte Kartendaten und Anzeigenamen eingeben."; return end
 local limit=128
 local kind=tostring(writers[1].kind):lower()
 if string.find(kind,"rfid",1,true) then limit=64 end
 if #dataText>limit then message="Zu viele Zeichen. Limit: "..limit; return end
 local writer=writers[1].proxy
 if type(writer.write)~="function" then message="Diese Writer-Komponente hat keine write-Methode."; return end
 local ok,result=pcall(writer.write,dataText,displayName,lockCard)
 if ok and result~=false then message="Schreibbefehl gesendet. Karte muss im Writer liegen."
 else message="Schreiben fehlgeschlagen: "..tostring(result) end
end
local function activateAlarm()
 if #alarms==0 then message="Keine Alarm-Komponente verbunden."; return end
 local alarm=alarms[selectedAlarm].proxy
 if type(alarm.setAlarm)=="function" then
  local ok,err=pcall(alarm.setAlarm,sounds[soundIndex] or "klaxon1")
  if not ok then message="Sound konnte nicht gesetzt werden: "..tostring(err); return end
 end
 if type(alarm.activate)~="function" then message="activate-Methode fehlt."; return end
 local ok,err=pcall(alarm.activate)
 if ok then message="Alarm-Aktivierung gesendet." else message="Alarmfehler: "..tostring(err) end
end
local function stopAlarm()
 if #alarms==0 then message="Keine Alarm-Komponente verbunden."; return end
 local fn=alarms[selectedAlarm].proxy.deactivate
 if type(fn)~="function" then message="deactivate-Methode fehlt."; return end
 local ok,err=pcall(fn)
 if ok then message="Alarm-Stopp gesendet." else message="Alarmfehler: "..tostring(err) end
end

refreshDevices()
if #alarms>0 then getSounds() end
while true do
 draw()
 local name,address,a,b=event.pull()
 if name=="touch" then
  local x,y=a,b
  if page=="home" then
   if y>=7 and y<=9 then page="writer"; message="Karte in den Card Writer einlegen."
   elseif y>=10 and y<=12 then page="alarm"; refreshDevices(); getSounds()
   elseif y>=h-4 then break end
  elseif page=="writer" then
   if y==7 then activeField=1
   elseif y==9 then activeField=2
   elseif y>=11 and y<=12 then lockCard=not lockCard
   elseif y>=13 and y<=15 then writeCard()
   elseif y>=16 and y<=18 then page="home" end
  elseif page=="alarm" then
   if y>=6 and y<=8 and x>45 and #alarms>1 then
    selectedAlarm=selectedAlarm%#alarms+1; getSounds(); confirmAlarm=false
   elseif y>=10 and y<=12 then
    soundIndex=soundIndex%#sounds+1
    if #alarms>0 and type(alarms[selectedAlarm].proxy.setAlarm)=="function" then
     local ok,err=pcall(alarms[selectedAlarm].proxy.setAlarm,sounds[soundIndex])
     message=ok and "Alarmton ausgewaehlt: "..sounds[soundIndex] or tostring(err)
    end
   elseif y>=12 and y<=14 then
    if confirmAlarm then activateAlarm(); confirmAlarm=false
    else confirmAlarm=true; message="Zur Bestaetigung erneut antippen." end
   elseif y>=15 and y<=16 then stopAlarm(); confirmAlarm=false
   elseif y>=h-4 then page="home"; confirmAlarm=false end
  end
 elseif name=="key_down" then
  local char,code=a,b
  if code==1 then
   if page=="home" then break else page="home"; confirmAlarm=false end
  elseif page=="home" then
   if char==49 then page="writer" elseif char==50 then page="alarm"; refreshDevices(); getSounds() end
  elseif page=="writer" then
   local target=activeField==1 and dataText or displayName
   if code==14 then target=target:sub(1,-2)
   elseif code==28 then activeField=activeField%2+1
   elseif char and char>=32 and char<=126 then target=target..string.char(char) end
   if activeField==1 then dataText=target else displayName=target end
  elseif page=="alarm" then
   if char==49 then soundIndex=soundIndex%#sounds+1; getSounds()
   elseif char==50 then confirmAlarm=true
   elseif char==51 then stopAlarm() end
  end
 end
end
ui.clear()
