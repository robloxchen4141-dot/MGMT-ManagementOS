-- MGMT ManagementOS desktop prototype
local component = require("component")
local computer = require("computer")
local event = require("event")
local uiChunk, err = loadfile("/mgmt/core/ui.lua")
if not uiChunk then error(err) end
local ui = uiChunk()
ui.init()

local compatChunk = loadfile("/mgmt/core/compat.lua")
local compat
if compatChunk then
  local ok, value = pcall(compatChunk)
  if ok then compat = value end
end

local function draw()
  ui.clear()
  ui.header("MGMT MANAGEMENTOS", "Desktop 0.4-dev")
  ui.text(3, 5, "System", 0x55C8FF)
  ui.text(3, 7, "ManagementOS - Uebersicht")
  ui.text(3, 9, "RAM: " .. tostring(math.floor(computer.totalMemory() / 1024)) .. " KB")
  ui.text(3, 10, "CPU: " .. tostring(computer.getArchitecture and computer.getArchitecture() or "OpenComputers"))
  ui.text(3, 13, "[1] Hardware")
  ui.text(3, 14, "[2] Kompatibilitaet")
  ui.text(3, 15, "[3] ServertineOS - Sicherheitsverwaltung")
  ui.text(3, 16, "[Q] Beenden")
  ui.footer("Taste waehlen")
end

local function showHardware()
  local data = compat and compat.scan(component) or {total = 0, entries = {}}
  ui.clear()
  ui.header("MGMT", "Hardware")
  ui.text(3, 5, "Komponenten erkannt: " .. tostring(data.total))
  for i = 1, math.min(#data.entries, 10) do
    local item = data.entries[i]
    ui.text(3, 6 + i, item.label .. " [" .. item.kind .. "]")
  end
  ui.footer("Beliebige Taste: Zurueck")
  event.pull("key_down")
end

local function launchServertine()
  local app, err = loadfile("/mgmt/servertineos.lua")
  if not app then
    ui.message("SER VERTINE OS", "App konnte nicht geladen werden: " .. tostring(err))
    event.pull("key_down")
    return
  end
  local ok, runError = pcall(app)
  if not ok then
    ui.message("SER VERTINE OS - FEHLER", tostring(runError))
    event.pull("key_down")
  end
end

local function showCompatibility()
  local data = compat and compat.scan(component) or {integrations = {}}
  ui.clear()
  ui.header("MGMT", "Mod-Kompatibilitaet")
  for i = 1, #data.integrations do
    local item = data.integrations[i]
    ui.text(3, 5 + i, item.name .. ": " .. item.status)
  end

  local os = data.openSecurity
  if os and os.detected > 0 then
    ui.text(3, 13, "OpenSecurity-Geraete:")
    for i = 1, math.min(os.detected, 3) do
      local device = os.devices[i]
      ui.text(3, 14 + i, device.label .. " [" .. device.componentType .. "]")
    end
  end
  ui.footer("Beliebige Taste: Zurueck")
  event.pull("key_down")
end

while true do
  draw()
  local _, _, char, code = event.pull("key_down")
  if char == 49 or code == 2 then
    showHardware()
  elseif char == 50 or code == 3 then
    showCompatibility()
  elseif char == 113 or char == 81 or code == 16 then
    break
  end
end
ui.clear()
