-- MGMT bootstrap 1.0 - downloads installer and required modules into OpenOS.
local component=require("component")
local filesystem=require("filesystem")
local internet=require("internet")
local ROOT="/mgmt"
local BASE="https://raw.githubusercontent.com/robloxchen4141-dot/MGMT-ManagementOS/main/"
local FILES={"installer.lua","mgmt.lua","boot.lua","desktop.lua","servertineos.lua","core/ui.lua","core/hardware.lua","core/compat.lua","core/adapters/opensecurity.lua"}
if not component.isAvailable("internet") then print("MGMT: Internetkarte fehlt."); return end
if filesystem.exists(ROOT) then
  print("MGMT: /mgmt existiert bereits. Es wurde nichts ueberschrieben.")
  print("Bitte sichere den Ordner vor einem Update.")
  return
end
local function download(relative)
  local target=ROOT.."/"..relative
  local parent=target:match("^(.*)/[^/]+$")
  if parent then filesystem.makeDirectory(parent) end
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
filesystem.makeDirectory(ROOT)
for _,relative in ipairs(FILES) do
  io.write("Lade "..relative.." ... ")
  local ok,result=download(relative)
  if not ok then print("FEHLER: "..tostring(result)); print("Unvollstaendiger Ordner: "..ROOT); return end
  print("OK ("..result.." Bytes)")
end
print("")
print("MGMT Bootstrap abgeschlossen.")
print("Installer starten mit: lua /mgmt/installer.lua")
