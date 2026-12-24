-- MGMT graphical installer prototype
-- Safe by design: this version does not format or modify any disk.
-- Run from OpenOS: lua /mgmt/installer.lua

local component = require("component")
local computer = require("computer")
local event = require("event")

local chunk, loadError = loadfile("/mgmt/core/ui.lua")
if not chunk then error(loadError) end
local ui = chunk()

local function pause()
  ui.text(3, 22, "Taste druecken, um fortzufahren ...")
  ui.refresh()
  event.pull("key_down")
end

local function listHardware()
  local count, gpuFound, screenFound = 0, false, false
  for _, kind in component.list() do
    count = count + 1
    if kind == "gpu" then gpuFound = true end
    if kind == "screen" then screenFound = true end
  end
  return count, gpuFound, screenFound
end

local function showWelcome()
  ui.clear()
  ui.header("MGMT INSTALLER", "Willkommen")
  ui.text(3, 6, "Willkommen bei MGMT ManagementOS.")
  ui.text(3, 8, "Dieser Assistent prueft Hardware und Laufwerke.")
  ui.text(3, 10, "Diese Entwicklerversion veraendert keine Festplatten.")
  pause()
end

local function showHardware()
  local count, gpuFound, screenFound = listHardware()
  ui.clear()
  ui.header("MGMT INSTALLER", "Hardware-Pruefung")
  ui.text(3, 6, "Komponenten erkannt: " .. tostring(count))
  ui.text(3, 8, "GPU: " .. (gpuFound and "OK" or "nicht gefunden"))
  ui.text(3, 9, "Bildschirm: " .. (screenFound and "OK" or "nicht gefunden"))
  ui.text(3, 10, "RAM gesamt: " .. tostring(math.floor(computer.totalMemory() / 1024)) .. " KB")
  ui.text(3, 11, "RAM frei: " .. tostring(math.floor(computer.freeMemory() / 1024)) .. " KB")
  pause()
end

local function showDisks()
  ui.clear()
  ui.header("MGMT INSTALLER", "Laufwerke")
  local y, found = 6, false
  for address in component.list("filesystem") do
    found = true
    local proxy = component.proxy(address)
    local label, capacity = "Unbenannt", "unbekannt"
    pcall(function()
      label = proxy.getLabel() or label
      capacity = tostring(math.floor(proxy.spaceTotal() / 1024)) .. " KB"
    end)
    ui.text(3, y, label .. " | " .. capacity)
    y = y + 1
    if y > 18 then break end
  end
  if not found then ui.text(3, 7, "Keine Dateisystem-Laufwerke gefunden.") end
  ui.text(3, 20, "Noch keine Auswahl oder Schreibvorgaenge moeglich.")
  pause()
end

local ok, err = pcall(function()
  showWelcome()
  showHardware()
  showDisks()
  ui.clear()
  ui.header("MGMT INSTALLER", "Pruefung abgeschlossen")
  ui.text(3, 7, "Die Hardware-Pruefung ist abgeschlossen.")
  ui.text(3, 9, "Die eigentliche Installation folgt spaeter.")
  ui.text(3, 11, "Es wurden keine Daten veraendert.")
  ui.text(3, 22, "Taste druecken zum Beenden.")
  ui.refresh()
  event.pull("key_down")
end)

if not ok then io.stderr:write("MGMT Installer Fehler: " .. tostring(err) .. "\n") end
