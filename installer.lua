-- MGMT graphical installer
-- Development build: hardware and disk inspection only.
-- It does NOT format, partition, mount, or write to any drive.
-- Run from OpenOS: lua /mgmt/installer.lua

local component = require("component")
local computer = require("computer")
local event = require("event")

local function loadUI()
  local chunk, err = loadfile("/mgmt/core/ui.lua")
  if not chunk then error(err) end
  return chunk()
end

local ui = loadUI()
local ok, initError = ui.init()
local _, screenHeight = ui.size()

local function key()
  local _, _, char, code = event.pull("key_down")
  return char, code
end

local function waitForKey()
  key()
end

local function drawFrame(title, subtitle)
  ui.clear()
  ui.header(title, subtitle)
end

local function scanHardware()
  local report = {count = 0, gpu = false, screen = false, filesystem = 0, other = {}}
  for _, kind in component.list() do
    report.count = report.count + 1
    if kind == "gpu" then report.gpu = true end
    if kind == "screen" then report.screen = true end
    if kind == "filesystem" then report.filesystem = report.filesystem + 1 end
  end
  report.totalMemory = computer.totalMemory()
  report.freeMemory = computer.freeMemory()
  return report
end

local function scanDisks()
  local disks = {}
  for address in component.list("filesystem") do
    local proxy = component.proxy(address)
    local item = {
      address = address,
      label = "Unbenannt",
      total = nil,
      used = nil,
      readOnly = nil
    }
    pcall(function() item.label = proxy.getLabel() or item.label end)
    pcall(function() item.total = proxy.spaceTotal() end)
    pcall(function() item.used = proxy.spaceUsed() end)
    pcall(function() item.readOnly = proxy.isReadOnly() end)
    disks[#disks + 1] = item
  end
  table.sort(disks, function(a, b)
    return tostring(a.label) < tostring(b.label)
  end)
  return disks
end

local function formatKB(value)
  if not value then return "unbekannt" end
  return tostring(math.floor(value / 1024)) .. " KB"
end

local function showWelcome()
  drawFrame("MGMT INSTALLER", "Willkommen")
  ui.text(3, 6, "Willkommen beim MGMT ManagementOS Setup.", 0xFFFFFF)
  ui.text(3, 8, "Dieser Assistent fuehrt dich durch die Vorbereitung.")
  ui.text(3, 10, "In dieser Version sind Hardware- und Laufwerkstests aktiv.")
  ui.text(3, 12, "Es werden KEINE Daten auf Laufwerken veraendert.", 0x55E6A5)
  ui.text(3, 15, "Druecke ENTER, um zu beginnen.")
  ui.footer("MGMT 0.1-dev | OpenComputers")
  waitForKey()
end

local function showHardware()
  local report = scanHardware()
  drawFrame("MGMT INSTALLER", "1 / 3 - Hardware-Pruefung")
  ui.text(3, 6, "Erkannte Komponenten: " .. tostring(report.count))
  ui.text(3, 8, "Grafikkarte: " .. (report.gpu and "OK" or "NICHT GEFUNDEN"))
  ui.text(3, 9, "Bildschirm: " .. (report.screen and "OK" or "NICHT GEFUNDEN"))
  ui.text(3, 10, "Dateisysteme: " .. tostring(report.filesystem))
  ui.text(3, 12, "RAM gesamt: " .. formatKB(report.totalMemory))
  ui.text(3, 13, "RAM frei: " .. formatKB(report.freeMemory))
  if not initError then
    ui.text(3, 16, "Grafische Oberflaeche initialisiert.", 0x55E6A5)
  else
    ui.text(3, 16, "UI-Hinweis: " .. tostring(initError), 0xFFCC66)
  end
  ui.footer("ENTER: Weiter")
  waitForKey()
end

local function showDisks()
  local disks = scanDisks()
  local selected = 1
  while true do
    drawFrame("MGMT INSTALLER", "2 / 3 - Installationslaufwerk ansehen")
    ui.text(3, 5, "Pfeiltasten hoch/runter: Laufwerk markieren")
    ui.text(3, 6, "ENTER: Details anzeigen | ESC: Weiter")
    if #disks == 0 then
      ui.text(3, 9, "Keine Dateisystem-Laufwerke erkannt.", 0xFFCC66)
    else
      local visible = math.min(#disks, math.max(1, screenHeight - 12))
      local first = math.max(1, math.min(selected - visible + 1, #disks - visible + 1))
      for i = first, first + visible - 1 do
        local d = disks[i]
        local marker = (i == selected) and "> " or "  "
        local label = tostring(d.label)
        ui.text(3, 8 + (i - first), marker .. label .. " | " .. formatKB(d.total),
          i == selected and 0x55C8FF or 0xEAF2FF)
      end
      ui.text(3, screenHeight - 4, "Auswahl: " .. tostring(selected) .. " / " .. tostring(#disks))
    end
    ui.text(3, screenHeight - 2, "Nur Anzeige - keine Schreibvorgaenge.", 0x55E6A5)
    ui.footer("UP/DOWN: Auswahl | ENTER: Details | ESC: Zurueck")
    local _, code = key()
    if code == 200 and #disks > 0 then
      selected = math.max(1, selected - 1)
    elseif code == 208 and #disks > 0 then
      selected = math.min(#disks, selected + 1)
    elseif code == 28 and #disks > 0 then
      local d = disks[selected]
      drawFrame("MGMT INSTALLER", "Laufwerksdetails")
      ui.text(3, 6, "Name: " .. tostring(d.label))
      ui.text(3, 8, "Adresse: " .. tostring(d.address))
      ui.text(3, 10, "Kapazitaet: " .. formatKB(d.total))
      ui.text(3, 11, "Belegt: " .. formatKB(d.used))
      ui.text(3, 12, "Schreibschutz: " .. (d.readOnly == nil and "unbekannt" or (d.readOnly and "Ja" or "Nein")))
      ui.text(3, 16, "Es wurden keine Daten veraendert.", 0x55E6A5)
      ui.footer("Beliebige Taste: Zurueck")
      waitForKey()
    elseif code == 1 then
      return
    end
  end
end

local function showFinish()
  drawFrame("MGMT INSTALLER", "3 / 3 - Pruefung abgeschlossen")
  ui.text(3, 7, "Die Systempruefung wurde abgeschlossen.")
  ui.text(3, 9, "Hardware und Laufwerke wurden nur gelesen.")
  ui.text(3, 11, "Es wurde nichts formatiert oder installiert.", 0x55E6A5)
  ui.text(3, 14, "Der naechste Entwicklungsschritt ist die")
  ui.text(3, 15, "sichere Auswahl und Vorbereitung eines Ziel-Laufwerks.")
  ui.footer("Beliebige Taste: Installer beenden")
  waitForKey()
end

local success, err = pcall(function()
  showWelcome()
  showHardware()
  showDisks()
  showFinish()
end)

if not success then
  ui.message("MGMT INSTALLER - FEHLER", tostring(err))
  event.pull("key_down")
end
