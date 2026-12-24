-- ServertineOS - mouse/touch-driven OpenSecurity dashboard
-- This version inspects devices and methods only; it does not issue unverified control calls.
local component = require("component")
local event = require("event")
local uiChunk, uiError = loadfile("/mgmt/core/ui.lua")
if not uiChunk then error(uiError) end
local ui = uiChunk()
ui.init()
local width, height = ui.size()
local selected = 1
local page = "list"
local current = nil
local data = {detected = 0, devices = {}, errors = {}}

local function scan()
  local chunk, err = loadfile("/mgmt/core/adapters/opensecurity.lua")
  if not chunk then return {detected = 0, devices = {}, errors = {tostring(err)}} end
  local ok, adapter = pcall(chunk)
  if not ok then return {detected = 0, devices = {}, errors = {tostring(adapter)}} end
  local scanOk, result = pcall(adapter.scan, component)
  if scanOk and type(result) == "table" then return result end
  return {detected = 0, devices = {}, errors = {tostring(result)}}
end

local function drawList()
  ui.clear()
  ui.header("SER VERTINE OS", "Security Control Center")
  ui.text(3, 5, "OpenSecurity-Geraete: " .. tostring(data.detected), 0x55C8FF)
  ui.text(3, 6, "Geraet anklicken, um Details und API zu sehen.")
  if data.detected == 0 then
    ui.text(3, 9, "Keine unterstuetzten OpenSecurity-Geraete erkannt.")
  else
    for i = 1, math.min(data.detected, math.max(1, height - 12)) do
      local d = data.devices[i]
      local y = 8 + (i - 1) * 2
      ui.text(4, y, "+----------------------------------------------+", 0x35506D)
      ui.text(4, y + 1, (i == selected and "> " or "  ") .. tostring(d.label) ..
        "  [" .. tostring(d.componentType) .. "]", i == selected and 0x55C8FF or 0xEAF2FF)
    end
  end
  ui.text(3, height - 3, "[Erneut suchen]", 0x55C8FF)
  ui.text(24, height - 3, "[Zurueck zum Desktop]", 0x55C8FF)
  ui.text(3, height - 2, "Geraet anklicken | ESC: Desktop", 0x9DB4D0)
end

local function drawDetails(device)
  ui.clear()
  ui.header("SER VERTINE OS", "Geraete-Inspektor")
  ui.text(3, 5, "Kategorie: " .. tostring(device.label), 0x55C8FF)
  ui.text(3, 6, "Komponententyp: " .. tostring(device.componentType))
  ui.text(3, 7, "Adresse: " .. tostring(device.address))
  ui.text(3, 9, "Verfuegbare Methoden:")
  local methods = device.methods or {}
  if #methods == 0 then
    ui.text(5, 11, device.methodsError or "Keine Methoden gemeldet.")
  else
    for i = 1, math.min(#methods, math.max(1, height - 14)) do
      ui.text(5, 10 + i, tostring(methods[i]))
    end
  end
  ui.text(3, height - 3, "[Zurueck zur Geraeteliste]", 0x55C8FF)
  ui.text(3, height - 2, "Steuerung wird je Geraetetyp nach API-Pruefung freigeschaltet.", 0x9DB4D0)
end

while true do
  if page == "list" then drawList() else drawDetails(current) end
  local name, address, x, y, button = event.pull()
  if name == "touch" then
    if page == "details" then
      if y >= height - 4 then page = "list" end
    else
      if y >= height - 4 and x <= 20 then
        data = scan()
        selected = 1
      elseif y >= height - 4 and x > 20 then
        break
      else
        local index = math.floor((y - 8) / 2) + 1
        if index >= 1 and index <= data.detected and y >= 8 then
          selected = index
          current = data.devices[index]
          page = "details"
        end
      end
    end
  elseif name == "key_down" then
    local char = select(3, name, address, x, y, button)
    local code = select(4, name, address, x, y, button)
    if code == 1 then
      if page == "details" then page = "list" else break end
    end
  end
end
ui.clear()
