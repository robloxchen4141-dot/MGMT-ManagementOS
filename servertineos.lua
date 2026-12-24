-- ServertineOS - MGMT security management app
-- Initial release: safe device discovery and API inspection.
-- Device-control commands will be enabled per verified OpenSecurity component API.
local component = require("component")
local event = require("event")
local uiChunk, uiError = loadfile("/mgmt/core/ui.lua")
if not uiChunk then error(uiError) end
local ui = uiChunk()
ui.init()

local adapterChunk, adapterError = loadfile("/mgmt/core/adapters/opensecurity.lua")
if not adapterChunk then error(adapterError) end
local adapter = adapterChunk()

local selected = 1
local function scan()
  local ok, result = pcall(adapter.scan, component)
  if ok and type(result) == "table" then return result end
  return {detected = 0, devices = {}, errors = {tostring(result)}}
end

local function drawList(data)
  ui.clear()
  ui.header("SER VERTINE OS", "Security Management")
  ui.text(3, 5, "OpenSecurity-Geraete: " .. tostring(data.detected), 0x55C8FF)
  if data.detected == 0 then
    ui.text(3, 8, "Keine unterstuetzten Geraete erkannt.")
  else
    for i = 1, math.min(data.detected, 10) do
      local d = data.devices[i]
      local marker = i == selected and "> " or "  "
      ui.text(3, 7 + i, marker .. tostring(i) .. ". " .. tostring(d.label) ..
        " [" .. tostring(d.componentType) .. "]",
        i == selected and 0x55C8FF or 0xEAF2FF)
    end
  end
  ui.text(3, 20, "[ENTER] Geraetedetails")
  ui.text(3, 21, "[R] Erneut suchen")
  ui.text(3, 22, "[Q] Zurueck zu MGMT")
  ui.footer("Hinweis: Erkennung aktiv; Steuerbefehle folgen nach API-Pruefung.")
end

local function details(device)
  ui.clear()
  ui.header("SER VERTINE OS", "Geraetedetails")
  ui.text(3, 5, "Typ: " .. tostring(device.componentType))
  ui.text(3, 6, "Kategorie: " .. tostring(device.label))
  ui.text(3, 8, "Adresse: " .. tostring(device.address))
  ui.text(3, 10, "Verfuegbare API-Methoden:")
  local methods = device.methods or {}
  if #methods == 0 then
    ui.text(3, 12, device.methodsError or "Keine Methoden gemeldet.")
  else
    for i = 1, math.min(#methods, 9) do
      ui.text(5, 11 + i, tostring(methods[i]))
    end
    if #methods > 9 then ui.text(5, 21, "... und " .. tostring(#methods - 9) .. " weitere") end
  end
  ui.text(3, 23, "Steuerung wird fuer diesen Geraetetyp separat freigegeben.")
  ui.footer("Beliebige Taste: Zurueck")
  event.pull("key_down")
end

while true do
  local data = scan()
  selected = math.max(1, math.min(selected, math.max(1, data.detected)))
  drawList(data)
  local _, _, char, code = event.pull("key_down")
  if char == 113 or char == 81 or code == 16 then break
  elseif char == 114 or char == 82 then selected = 1
  elseif code == 200 then selected = math.max(1, selected - 1)
  elseif code == 208 then selected = math.min(math.max(1, data.detected), selected + 1)
  elseif code == 28 and data.detected > 0 then details(data.devices[selected]) end
end
ui.clear()
