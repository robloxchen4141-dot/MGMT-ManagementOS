-- MGMT ManagementOS graphical desktop
-- Mouse/touch-first launcher for OpenComputers screens.
local component = require("component")
local computer = require("computer")
local event = require("event")
local uiChunk, err = loadfile("/mgmt/core/ui.lua")
if not uiChunk then error(err) end
local ui = uiChunk()
ui.init()
local width, height = ui.size()

local function button(x, y, w, label, active)
  ui.text(x, y, "[" .. label .. "]", active and 0x55C8FF or 0xEAF2FF)
end

local function drawDesktop()
  ui.clear()
  ui.header("MGMT MANAGEMENTOS", "Desktop 0.5-dev | App Center")
  ui.text(3, 5, "Willkommen bei MGMT", 0x55C8FF)
  ui.text(3, 6, "Apps mit Maus oder Touch anklicken.")
  -- App tiles
  ui.text(5, 9, "┌──────────────┐", 0x35506D)
  ui.text(5, 10, "│  [ S ]       │", 0x55C8FF)
  ui.text(5, 11, "│ ServertineOS │", 0xEAF2FF)
  ui.text(5, 12, "│ Security     │", 0x9DB4D0)
  ui.text(5, 13, "└──────────────┘", 0x35506D)
  ui.text(24, 9, "┌──────────────┐", 0x35506D)
  ui.text(24, 10, "│  [ H ]       │", 0x55C8FF)
  ui.text(24, 11, "│ Hardware     │", 0xEAF2FF)
  ui.text(24, 12, "│ Monitor      │", 0x9DB4D0)
  ui.text(24, 13, "└──────────────┘", 0x35506D)
  ui.text(43, 9, "┌──────────────┐", 0x35506D)
  ui.text(43, 10, "│  [ C ]       │", 0x55C8FF)
  ui.text(43, 11, "│ Compatibility │", 0xEAF2FF)
  ui.text(43, 12, "│ Center       │", 0x9DB4D0)
  ui.text(43, 13, "└──────────────┘", 0x35506D)
  ui.text(3, height - 3, "System: MGMT | RAM: " ..
    tostring(math.floor(computer.totalMemory() / 1024)) .. " KB", 0x9DB4D0)
  ui.text(3, height - 2, "Klicke ein App-Symbol. Q auf der Tastatur beendet den Desktop.", 0x9DB4D0)
  ui.refresh()
end

local function runApp(path, title)
  local app, loadError = loadfile(path)
  if not app then
    ui.message(title, "App konnte nicht geladen werden: " .. tostring(loadError))
    event.pull("touch")
    return
  end
  local ok, runError = pcall(app)
  if not ok then
    ui.message(title .. " - FEHLER", tostring(runError))
    event.pull("touch")
  end
end

local function showHardware()
  local data = {total = 0, entries = {}}
  local chunk = loadfile("/mgmt/core/compat.lua")
  if chunk then
    local ok, compat = pcall(chunk)
    if ok and compat and compat.scan then
      local scanOk, result = pcall(compat.scan, component)
      if scanOk then data = result end
    end
  end
  while true do
    ui.clear()
    ui.header("MGMT", "Hardware Monitor")
    ui.text(3, 5, "Komponenten erkannt: " .. tostring(data.total), 0x55C8FF)
    for i = 1, math.min(#data.entries, 12) do
      local item = data.entries[i]
      ui.text(3, 6 + i, tostring(item.label) .. " [" .. tostring(item.kind) .. "]")
    end
    ui.text(3, height - 2, "[Zurueck]", 0x55C8FF)
    local name, address, x, y = event.pull(0.5)
    if name == "touch" and y >= height - 3 then return end
    if name == "key_down" and (char == 113 or char == 81) then return end
  end
end

local function showCompatibility()
  local data = {integrations = {}}
  local chunk = loadfile("/mgmt/core/compat.lua")
  if chunk then
    local ok, compat = pcall(chunk)
    if ok and compat and compat.scan then
      local scanOk, result = pcall(compat.scan, component)
      if scanOk then data = result end
    end
  end
  while true do
    ui.clear()
    ui.header("MGMT", "Compatibility Center")
    for i = 1, math.min(#data.integrations, 12) do
      local item = data.integrations[i]
      ui.text(3, 5 + i, tostring(item.name) .. ": " .. tostring(item.status))
    end
    ui.text(3, height - 2, "[Zurueck]", 0x55C8FF)
    local name, address, x, y = event.pull(0.5)
    if name == "touch" and y >= height - 3 then return end
  end
end

while true do
  drawDesktop()
  local name, address, x, y, buttonCode = event.pull()
  if name == "touch" then
    if y >= 9 and y <= 13 and x >= 5 and x <= 20 then
      runApp("/mgmt/servertineos.lua", "ServertineOS")
    elseif y >= 9 and y <= 13 and x >= 24 and x <= 39 then
      showHardware()
    elseif y >= 9 and y <= 13 and x >= 43 and x <= 59 then
      showCompatibility()
    end
  elseif name == "key_down" then
    local char = select(3, event.pull) -- no-op; keyboard shortcuts intentionally minimal
  end
end
