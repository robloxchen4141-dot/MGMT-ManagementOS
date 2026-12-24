-- MGMT bootstrap downloader
-- Run from OpenOS after downloading this file to /tmp/get-mgmt.lua.
-- Downloads the MGMT prototype into /mgmt. Does not touch other disks/files.

local component = require("component")
local filesystem = require("filesystem")
local internet = require("internet")

local BASE = "https://raw.githubusercontent.com/robloxchen4141-dot/MGMT-ManagementOS/main/"
local ROOT = "/mgmt"

local files = {
  "installer.lua",
  "mgmt.lua",
  "core/ui.lua",
  "core/hardware.lua"
}

local function stop(message)
  io.stderr:write("MGMT Downloader: " .. tostring(message) .. "\n")
  return false
end

if not component.isAvailable("internet") then
  stop("Keine Internetkarte gefunden.")
  return
end

if filesystem.exists(ROOT) then
  stop(ROOT .. " existiert bereits. Bitte benenne den Ordner zuerst um, damit nichts ueberschrieben wird.")
  return
end

local ok, err = pcall(filesystem.makeDirectory, ROOT .. "/core")
if not ok or not filesystem.exists(ROOT .. "/core") then
  stop("Zielordner konnte nicht erstellt werden: " .. tostring(err))
  return
end

local function download(url, path)
  local requestOk, response, reason = pcall(internet.request, url)
  if not requestOk then return false, tostring(response) end
  if not response then return false, tostring(reason or "Keine HTTP-Antwort") end

  local file, fileError = io.open(path, "wb")
  if not file then return false, tostring(fileError) end

  local total = 0
  local readOk, readError = pcall(function()
    for chunk in response do
      if chunk and #chunk > 0 then
        file:write(chunk)
        total = total + #chunk
      end
    end
  end)
  file:close()

  if not readOk then
    filesystem.remove(path)
    return false, tostring(readError)
  end
  if total < 20 then
    filesystem.remove(path)
    return false, "Download war leer oder unvollstaendig."
  end
  return true, total
end

print("MGMT ManagementOS - Downloader")
print("Repository: robloxchen4141-dot/MGMT-ManagementOS")
print("")

for i = 1, #files do
  local relative = files[i]
  local target = ROOT .. "/" .. relative
  io.write("Lade " .. relative .. " ... ")
  local success, result = download(BASE .. relative, target)
  if not success then
    print("FEHLER")
    stop(result)
    print("Bereits geladene MGMT-Dateien liegen in " .. ROOT .. ".")
    print("Du kannst den Ordner nach Behebung des Fehlers entfernen und erneut starten.")
    return
  end
  print("OK (" .. tostring(result) .. " Bytes)")
end

print("")
print("MGMT wurde nach " .. ROOT .. " heruntergeladen.")
print("Starte den grafischen Installer mit:")
print("lua /mgmt/installer.lua")
