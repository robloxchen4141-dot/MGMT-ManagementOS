-- MGMT ManagementOS - system entry point
-- Prototype 0.1-dev. Run from OpenOS: lua /mgmt/mgmt.lua

local component = require("component")
local computer = require("computer")
local event = require("event")

local function loadModule(path)
  local chunk, err = loadfile("/mgmt/" .. path)
  if not chunk then return nil, err end
  local ok, result = pcall(chunk)
  if not ok then return nil, result end
  return result
end

local ui, uiErr = loadModule("core/ui.lua")
if not ui then
  io.stderr:write("MGMT: UI konnte nicht geladen werden: " .. tostring(uiErr) .. "\n")
  return
end

local hardware, hwErr = loadModule("core/hardware.lua")
if not hardware then
  ui.message("MGMT - Startfehler", tostring(hwErr))
  return
end

local report = hardware.scan(component, computer)
ui.clear()
ui.header("MGMT MANAGEMENTOS", "Systemuebersicht")
ui.text(3, 5, "MGMT 0.1-dev wird gestartet.")
ui.text(3, 7, "Erkannte Komponenten: " .. tostring(report.total))
ui.text(3, 8, "GPU: " .. (report.gpu and "verfuegbar" or "nicht erkannt"))
ui.text(3, 9, "Bildschirm: " .. (report.screen and "verfuegbar" or "nicht erkannt"))
ui.text(3, 10, "Arbeitsspeicher: " .. tostring(math.floor(computer.totalMemory() / 1024)) .. " KB")
ui.text(3, 12, "Der Desktop befindet sich noch in Entwicklung.")
ui.text(3, 14, "Taste druecken zum Beenden.")
ui.refresh()
event.pull("key_down")
