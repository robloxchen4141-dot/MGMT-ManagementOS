-- MGMT graphical installer
-- 0.2-dev: downloads MGMT from GitHub and copies it to a selected filesystem.
-- It does NOT format or partition disks and never overwrites an existing /mgmt folder.
-- Run from OpenOS: lua /mgmt/installer.lua

local component = require("component")
local computer = require("computer")
local event = require("event")
local filesystem = require("filesystem")
local internet = require("internet")

local BASE = "https://raw.githubusercontent.com/robloxchen4141-dot/MGMT-ManagementOS/main/"
local TEMP = "/tmp/mgmt-install-download"
local FILES = {
  "mgmt.lua",
  "installer.lua",
  "core/ui.lua",
  "core/hardware.lua",
  "core/compat.lua",
  "core/adapters/opensecurity.lua",
  "desktop.lua",
  "servertineos.lua",
  "boot.lua"
}

local function loadUI()
  local chunk, err = loadfile("/mgmt/core/ui.lua")
  if not chunk then error(err) end
  return chunk()
end

local ui = loadUI()
local _, initError = ui.init()
local _, screenHeight = ui.size()

local function key()
  local _, _, char, code = event.pull("key_down")
  return char, code
end

local function waitForKey()
  key()
end

local function frame(title, subtitle)
  ui.clear()
  ui.header(title, subtitle)
end

local function scanDisks()
  local disks = {}
  local bootAddress
  pcall(function() bootAddress = computer.getBootAddress() end)

  for address in component.list("filesystem") do
    local proxy = component.proxy(address)
    local d = { address = address, proxy = proxy, label = "Unbenannt" }
    pcall(function() d.label = proxy.getLabel() or d.label end)
    pcall(function() d.total = proxy.spaceTotal() end)
    pcall(function() d.used = proxy.spaceUsed() end)
    pcall(function() d.readOnly = proxy.isReadOnly() end)
    pcall(function() d.hasMgmt = proxy.exists("mgmt") end)
    d.isBoot = (bootAddress ~= nil and address == bootAddress)
    disks[#disks + 1] = d
  end
  table.sort(disks, function(a, b) return tostring(a.label) < tostring(b.label) end)
  return disks
end

local function kb(value)
  if not value then return "unbekannt" end
  return tostring(math.floor(value / 1024)) .. " KB"
end

local function showMessage(title, lines, footer)
  frame("MGMT INSTALLER", title)
  for i = 1, #lines do ui.text(3, 5 + i * 2, lines[i]) end
  ui.footer(footer or "Beliebige Taste: Weiter")
  waitForKey()
end

local function downloadFile(relative)
  local url = BASE .. relative
  local requestOk, response, reason = pcall(internet.request, url)
  if not requestOk then return false, tostring(response) end
  if not response then return false, tostring(reason or "Keine HTTP-Antwort") end

  local path = TEMP .. "/" .. relative
  local parent = path:match("^(.*)/[^/]+$")
  if parent then filesystem.makeDirectory(parent) end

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
    return false, "Download leer oder unvollstaendig: " .. relative
  end
  return true, total
end

local function writeToDisk(proxy, relative)
  local sourcePath = TEMP .. "/" .. relative
  local source, readError = io.open(sourcePath, "rb")
  if not source then return false, tostring(readError) end

  local targetPath = "mgmt/" .. relative
  local handle, writeError = proxy.open(targetPath, "w")
  if not handle then source:close(); return false, tostring(writeError or "Zieldatei konnte nicht geoeffnet werden") end

  local ok, err = pcall(function()
    while true do
      local chunk = source:read(4096)
      if not chunk then break end
      local wrote, why = proxy.write(handle, chunk)
      if wrote == false or wrote == nil then error(why or "Schreibfehler") end
    end
  end)
  source:close()
  pcall(proxy.close, handle)
  if not ok then return false, tostring(err) end
  return true
end

local function installToDisk(disk)
  if disk.isBoot then return false, "Das aktuell verwendete OpenOS-Startlaufwerk ist geschuetzt." end
  if disk.readOnly then return false, "Das ausgewaehlte Laufwerk ist schreibgeschuetzt." end
  if disk.hasMgmt then return false, "Auf diesem Laufwerk existiert bereits /mgmt. Es wird nichts ueberschrieben." end
  if not component.isAvailable("internet") then return false, "Keine Internetkarte gefunden." end

  filesystem.remove(TEMP)
  filesystem.makeDirectory(TEMP)

  frame("MGMT INSTALLER", "1 / 2 - Systemdateien herunterladen")
  ui.text(3, 6, "Quelle: GitHub / MGMT-ManagementOS")
  ui.text(3, 8, "Dateien werden zuerst temporaer geladen.")
  ui.text(3, 10, "Die Zielfestplatte bleibt bis dahin unveraendert.")
  ui.refresh()

  for i = 1, #FILES do
    local ok, result = downloadFile(FILES[i])
    if not ok then return false, "Download fehlgeschlagen (" .. FILES[i] .. "): " .. tostring(result) end
    ui.text(3, 13 + i, "OK: " .. FILES[i] .. " (" .. tostring(result) .. " Bytes)")
  end

  frame("MGMT INSTALLER", "2 / 2 - Auf Ziellaufwerk schreiben")
  ui.text(3, 6, "Ziellaufwerk: " .. tostring(disk.label))
  ui.text(3, 8, "Zielordner: /mgmt")
  ui.text(3, 10, "Es wird nichts formatiert oder partitioniert.")
  ui.refresh()

  local ok, err = pcall(function()
    local made, why = disk.proxy.makeDirectory("mgmt")
    if made == false then error(why or "Ordner mgmt konnte nicht erstellt werden") end
    local coreMade, coreWhy = disk.proxy.makeDirectory("mgmt/core")
    if coreMade == false then error(coreWhy or "Ordner mgmt/core konnte nicht erstellt werden") end
    for i = 1, #FILES do
      local copied, copyError = writeToDisk(disk.proxy, FILES[i])
      if not copied then error(FILES[i] .. ": " .. tostring(copyError)) end
      ui.text(3, 13 + i, "Installiert: " .. FILES[i])
    end
  end)

  filesystem.remove(TEMP)
  if not ok then return false, tostring(err) end
  return true
end

local function run()
  frame("MGMT INSTALLER", "Willkommen")
  ui.text(3, 6, "MGMT ManagementOS Setup")
  ui.text(3, 8, "Dieser Installer laedt MGMT von GitHub herunter")
  ui.text(3, 9, "und kopiert die Dateien auf eine ausgewaehlte Festplatte.")
  ui.text(3, 11, "Es wird NICHTS formatiert oder partitioniert.")
  ui.text(3, 13, "Das OpenOS-Startlaufwerk wird nicht angeboten.")
  ui.footer("ENTER: Weiter")
  waitForKey()

  frame("MGMT INSTALLER", "Hardware-Pruefung")
  ui.text(3, 6, "Internetkarte: " .. (component.isAvailable("internet") and "gefunden" or "FEHLT"))
  ui.text(3, 8, "Grafische Oberflaeche: " .. (initError and tostring(initError) or "bereit"))
  ui.text(3, 10, "Arbeitsspeicher: " .. kb(computer.totalMemory()))
  ui.footer("ENTER: Laufwerke suchen")
  waitForKey()

  local disks = scanDisks()
  local choices = {}
  for i = 1, #disks do
    local d = disks[i]
    if not d.isBoot and not d.readOnly and not d.hasMgmt then
      choices[#choices + 1] = d
    end
  end

  if #choices == 0 then
    showMessage("Keine geeignete Zielfestplatte", {
      "Es wurde kein beschreibbares Zusatzlaufwerk gefunden.",
      "Leere Festplatte anschliessen und erneut starten.",
      "Vorhandene Daten wurden nicht veraendert."
    })
    return
  end

  local selected = 1
  while true do
    frame("MGMT INSTALLER", "Zielfestplatte auswaehlen")
    ui.text(3, 5, "Pfeiltasten: Auswahl | ENTER: Installieren")
    for i = 1, math.min(#choices, math.max(1, screenHeight - 10)) do
      local d = choices[i]
      local marker = i == selected and "> " or "  "
      ui.text(3, 8 + i, marker .. tostring(d.label) .. " | " .. kb(d.total),
        i == selected and 0x55C8FF or 0xEAF2FF)
    end
    ui.footer("ESC: Abbrechen | ENTER: Weiter")
    local _, code = key()
    if code == 200 then selected = math.max(1, selected - 1)
    elseif code == 208 then selected = math.min(#choices, selected + 1)
    elseif code == 1 then return
    elseif code == 28 then break end
  end

  local disk = choices[selected]
  frame("MGMT INSTALLER", "Installation bestaetigen")
  ui.text(3, 6, "Ausgewaehlt: " .. tostring(disk.label))
  ui.text(3, 8, "Adresse: " .. tostring(disk.address))
  ui.text(3, 10, "MGMT wird nach /mgmt geschrieben.")
  ui.text(3, 12, "Es werden keine vorhandenen /mgmt-Ordner ueberschrieben.")
  ui.text(3, 15, "ENTER = Installation starten | ESC = Abbrechen", 0x55C8FF)
  local _, code = key()
  if code ~= 28 then return end

  local ok, err = installToDisk(disk)
  if not ok then
    showMessage("Installation fehlgeschlagen", {tostring(err), "Das Laufwerk wurde nicht formatiert."})
    return
  end

  showMessage("Installation abgeschlossen", {
    "MGMT-Dateien wurden nach /mgmt kopiert.",
    "Start unter OpenOS: lua /mgmt/mgmt.lua",
    "Ein eigenstaendiger BIOS-Boot ist noch nicht enthalten."
  }, "Beliebige Taste: Beenden")
end

local ok, err = pcall(run)
if not ok then
  ui.message("MGMT INSTALLER - FEHLER", tostring(err))
  event.pull("key_down")
end
