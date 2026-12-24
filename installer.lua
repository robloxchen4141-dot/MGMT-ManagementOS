-- MGMT Clean Installer 2.0
-- Deletes ONLY the selected disk's /mgmt directory. Other files are preserved.
local component=require("component")
local computer=require("computer")
local event=require("event")
local internet=require("internet")
local filesystem=require("filesystem")
local BASE="https://raw.githubusercontent.com/robloxchen4141-dot/MGMT-ManagementOS/main/"
local TEMP="/tmp/mgmt-clean-install"
local FILES={"mgmt.lua","boot.lua","desktop.lua","servertineos.lua","core/ui.lua","core/hardware.lua","core/compat.lua","core/adapters/opensecurity.lua"}
local function say(s) print(tostring(s)) end
local function waitKey() local _,_,ch,code=event.pull("key_down"); return ch,code end
local function mkdir(path) if not filesystem.exists(path) then local ok,e=filesystem.makeDirectory(path); if not ok then error(e or "mkdir failed: "..path) end end end
local function download(path)
  local dest=TEMP.."/"..path
  local parent=dest:match("^(.*)/[^/]+$")
  if parent then mkdir(parent) end
  local response,reason=internet.request(BASE..path)
  if not response then return false,tostring(reason or "HTTP request failed") end
  local f,e=io.open(dest,"wb"); if not f then return false,tostring(e) end
  local total=0
  local ok,err=pcall(function()
    for chunk in response do if chunk and #chunk>0 then f:write(chunk); total=total+#chunk end end
  end)
  f:close()
  if not ok or total<30 then filesystem.remove(dest); return false,tostring(err or "download empty/incomplete") end
  return true,total
end
local function removeTree(proxy,path)
  local isDir=false
  local ok,value=pcall(proxy.isDirectory,path)
  if ok then isDir=value end
  if isDir then
    local iter,err=proxy.list(path)
    if not iter then error("Cannot list "..path..": "..tostring(err)) end
    for name in iter do
      name=tostring(name):gsub("/$","")
      if name~="" and name~="." and name~=".." then removeTree(proxy,path.."/"..name) end
    end
  end
  local removed,why=proxy.remove(path)
  if removed==false or removed==nil then
    local exists=proxy.exists(path)
    if exists then error("Cannot delete "..path..": "..tostring(why)) end
  end
end
local function writeFile(proxy,relative)
  local src,e=io.open(TEMP.."/"..relative,"rb"); if not src then error(e) end
  local handle,why=proxy.open("mgmt/"..relative,"w")
  if not handle then src:close(); error(why or "target open failed") end
  local ok,err=pcall(function()
    while true do
      local chunk=src:read(2048)
      if not chunk then break end
      local wrote,werr=proxy.write(handle,chunk)
      if wrote==false or wrote==nil then error(werr or "write failed") end
    end
  end)
  src:close(); pcall(proxy.close,handle)
  if not ok then error(err) end
end
local function run()
  say("================================")
  say("       MGMT CLEAN INSTALLER")
  say("================================")
  say("Nur der Ordner /mgmt auf dem Ziel-Laufwerk wird geloescht.")
  say("Alle anderen Dateien bleiben erhalten.")
  say("ENTER = Weiter | ESC = Abbruch")
  local _,code=waitKey(); if code==1 then return end
  if not component.isAvailable("internet") then error("Internetkarte nicht gefunden") end
  local boot=computer.getBootAddress()
  local disks={}
  for address in component.list("filesystem") do
    local p=component.proxy(address)
    local label="Unbenannt"; pcall(function() label=p.getLabel() or label end)
    local ro=false; pcall(function() ro=p.isReadOnly() end)
    if address~=boot and not ro then
      disks[#disks+1]={address=address,proxy=p,label=label}
    end
  end
  if #disks==0 then error("Keine beschreibbare Zusatzfestplatte gefunden") end
  say("\nZiel-Laufwerke:")
  for i,d in ipairs(disks) do say(i..") "..d.label.." ["..d.address:sub(1,8).."]") end
  say("Nummer eingeben und ENTER druecken:")
  local choice=""
  while true do
    local _,_,ch,code=event.pull("key_down")
    if code==28 then break
    elseif code==14 then choice=choice:sub(1,-2)
    elseif ch and ch>=48 and ch<=57 then choice=choice..string.char(ch) end
  end
  local d=disks[tonumber(choice) or 0]
  if not d then say("Ungueltige Auswahl."); return end
  say("\nAusgewaehlt: "..d.label)
  say("ENTER bestaetigt das Loeschen von NUR /mgmt. ESC bricht ab.")
  local _,confirm=waitKey(); if confirm~=28 then return end

  say("\n[1/4] Lade neue MGMT-Dateien herunter...")
  filesystem.remove(TEMP); mkdir(TEMP)
  for i,path in ipairs(FILES) do
    say("  "..i.."/"..#FILES.." "..path)
    local ok,result=download(path)
    if not ok then error("Download "..path.." fehlgeschlagen: "..tostring(result)) end
  end

  say("\n[2/4] Loesche alte MGMT-Installation...")
  if d.proxy.exists("mgmt") then removeTree(d.proxy,"mgmt") end
  say("Loeschen abgeschlossen.")

  say("\n[3/4] Warte 5 Sekunden...")
  computer.sleep(5)

  say("\n[4/4] Installiere MGMT neu...")
  local ok,err=pcall(function()
    local made,why=d.proxy.makeDirectory("mgmt")
    if made==false then error(why or "mgmt directory could not be created") end
    for _,path in ipairs({"mgmt/core","mgmt/core/adapters"}) do
      local result,reason=d.proxy.makeDirectory(path)
      if result==false then error(reason or "mkdir failed: "..path) end
    end
    for _,path in ipairs(FILES) do
      local parent=path:match("^(.*)/[^/]+$")
      if parent then
        local result,reason=d.proxy.makeDirectory("mgmt/"..parent)
        if result==false then error(reason or "mkdir failed: "..parent) end
      end
      writeFile(d.proxy,path)
      say("  Installiert: "..path)
    end
  end)
  filesystem.remove(TEMP)
  if not ok then error("Installation unvollstaendig: "..tostring(err)) end
  say("\nMGMT wurde auf "..d.label.." installiert.")
  say("Starte mit: lua /mnt/<LAUFWERK>/mgmt/mgmt.lua")
  say("ENTER beendet den Installer.")
  waitKey()
end
local ok,err=pcall(run)
if not ok then say("\nINSTALLATIONSFEHLER: "..tostring(err)); say("ENTER beendet den Installer."); waitKey() end
