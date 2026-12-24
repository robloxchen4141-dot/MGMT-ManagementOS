-- MGMT Installer 1.0 - safe copy to a separate filesystem.
-- Does not format, partition, or erase disks. Existing /mgmt targets are skipped.
local component=require("component")
local computer=require("computer")
local event=require("event")
local filesystem=require("filesystem")
local internet=require("internet")
local uiChunk,uiErr=loadfile("/mgmt/core/ui.lua")
if not uiChunk then error("MGMT UI fehlt: "..tostring(uiErr)) end
local ui=uiChunk()
ui.init()
local W,H=ui.size()
local BASE="https://raw.githubusercontent.com/robloxchen4141-dot/MGMT-ManagementOS/main/"
local TEMP="/tmp/mgmt-setup"
local FILES={"mgmt.lua","boot.lua","desktop.lua","servertineos.lua","core/ui.lua","core/hardware.lua","core/compat.lua","core/adapters/opensecurity.lua"}
local function key()
  local _,_,char,code=event.pull("key_down")
  return char,code
end
local function page(title,lines,footer)
  ui.clear(); ui.header("MGMT SETUP",title)
  for i,line in ipairs(lines) do ui.text(3,4+i,tostring(line)) end
  ui.footer(footer or "ENTER: Weiter")
end
local function scan()
  local list={}
  local boot
  pcall(function() boot=computer.getBootAddress() end)
  for address in component.list("filesystem") do
    local ok,proxy=pcall(component.proxy,address)
    if ok and proxy then
      local d={address=address,proxy=proxy,label="Unbenannt",boot=(address==boot)}
      pcall(function() d.label=proxy.getLabel() or d.label end)
      pcall(function() d.total=proxy.spaceTotal() end)
      pcall(function() d.used=proxy.spaceUsed() end)
      pcall(function() d.readOnly=proxy.isReadOnly() end)
      local existsOk,exists=pcall(proxy.exists,"mgmt")
      d.hasMgmt=existsOk and exists or false
      if not d.boot and not d.readOnly and not d.hasMgmt then list[#list+1]=d end
    end
  end
  table.sort(list,function(a,b) return tostring(a.label)<tostring(b.label) end)
  return list
end
local function download(relative)
  local target=TEMP.."/"..relative
  filesystem.makeDirectory(target:match("^(.*)/[^/]+$"))
  local ok,response,reason=pcall(internet.request,BASE..relative)
  if not ok or not response then return false,tostring(reason or response or "HTTP-Fehler") end
  local file,err=io.open(target,"wb")
  if not file then return false,tostring(err) end
  local total=0
  local readOk,readErr=pcall(function()
    for chunk in response do if chunk and #chunk>0 then file:write(chunk); total=total+#chunk end end
  end)
  file:close()
  if not readOk or total<20 then filesystem.remove(target); return false,tostring(readErr or "Download unvollstaendig") end
  return true,total
end
local function copyToDisk(disk,relative)
  local source,err=io.open(TEMP.."/"..relative,"rb")
  if not source then return false,tostring(err) end
  local handle,why=disk.proxy.open("mgmt/"..relative,"w")
  if not handle then source:close(); return false,tostring(why or "Zieldatei nicht oeffnbar") end
  local ok,problem=pcall(function()
    while true do
      local chunk=source:read(4096)
      if not chunk then break end
      local wrote,writeErr=disk.proxy.write(handle,chunk)
      if wrote==false or wrote==nil then error(writeErr or "Schreibfehler") end
    end
  end)
  source:close()
  pcall(disk.proxy.close,handle)
  if not ok then return false,tostring(problem) end
  return true
end
local function install(disk)
  filesystem.remove(TEMP)
  filesystem.makeDirectory(TEMP)
  for i,relative in ipairs(FILES) do
    page("Download "..i.."/"..#FILES,{"Lade "..relative,"Ziellaufwerk bleibt bis zum Kopieren unveraendert."},"Bitte warten")
    local ok,result=download(relative)
    if not ok then return false,"Download "..relative..": "..tostring(result) end
  end
  local ok,err=pcall(function()
    local made,why=disk.proxy.makeDirectory("mgmt")
    if made==false then error(why or "Ordner mgmt konnte nicht erstellt werden") end
    disk.proxy.makeDirectory("mgmt/core")
    disk.proxy.makeDirectory("mgmt/core/adapters")
    for _,relative in ipairs(FILES) do
      local copied,copyErr=copyToDisk(disk,relative)
      if not copied then error(relative..": "..tostring(copyErr)) end
    end
  end)
  filesystem.remove(TEMP)
  if not ok then return false,tostring(err) end
  return true
end
local function run()
  page("Willkommen",{"MGMT ManagementOS Setup","Waehle eine separate Festplatte.","Es wird nichts formatiert oder partitioniert.","Das OpenOS-Startlaufwerk wird ausgeschlossen."})
  local _,code=key()
  if code~=28 then return end
  if not component.isAvailable("internet") then page("Fehler",{"Keine Internetkarte gefunden."}); key(); return end
  local disks=scan()
  if #disks==0 then page("Keine Zielfestplatte",{"Kein beschreibbares Zusatzlaufwerk ohne /mgmt gefunden.","Vorhandene Daten wurden nicht veraendert."}); key(); return end
  local selected=1
  while true do
    ui.clear(); ui.header("MGMT SETUP","Ziellaufwerk auswaehlen")
    for i,d in ipairs(disks) do
      if i<=H-8 then
        local mark=i==selected and "> " or "  "
        ui.text(3,5+i,mark..tostring(d.label).." | "..tostring(math.floor((d.total or 0)/1024)).." KB",i==selected and 0x55C8FF or 0xFFFFFF)
      end
    end
    ui.footer("Pfeile: Auswahl | ENTER: Installieren | ESC: Abbruch")
    local _,c=key()
    if c==200 then selected=math.max(1,selected-1)
    elseif c==208 then selected=math.min(#disks,selected+1)
    elseif c==1 then return
    elseif c==28 then break end
  end
  local d=disks[selected]
  page("Bestaetigen",{"Laufwerk: "..d.label,"Ziel: /mgmt","Keine Formatierung oder Partitionierung.","ENTER startet die Installation."})
  local _,c=key()
  if c~=28 then return end
  local ok,err=install(d)
  if ok then page("Fertig",{"MGMT wurde auf "..d.label.." installiert.","Start: lua /mnt/<laufwerk>/mgmt/mgmt.lua","BIOS-Autostart ist noch nicht eingerichtet."})
  else page("Installation fehlgeschlagen",{tostring(err),"Das Laufwerk wurde nicht formatiert."}) end
  key()
end
local ok,err=pcall(run)
if not ok then ui.message("MGMT SETUP FEHLER",tostring(err)); event.pull("key_down") end
ui.reset()
