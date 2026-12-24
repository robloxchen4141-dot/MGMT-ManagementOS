-- MGMT OpenSecurity adapter (read-only discovery)
-- This module only identifies components and lists exposed method names.
-- It never calls device methods or changes doors, alarms, cards, or other devices.
local M = {}

local categories = {
  {"alarm", "Alarm"},
  {"biometric", "Biometrie-Leser"},
  {"card", "Karten-Komponente"},
  {"door", "Tuer-Komponente"},
  {"keypad", "Tastenfeld"},
  {"mag", "Magnetkarten-Leser"},
  {"rfid", "RFID-Leser"},
  {"security", "Sicherheits-Terminal"},
  {"datablock", "Datenblock"},
  {"entity", "Entity-Detektor"}
}

local function classify(kind)
  local name = string.lower(tostring(kind or ""))
  for i = 1, #categories do
    if string.find(name, categories[i][1], 1, true) then
      return categories[i][2]
    end
  end
  return nil
end

function M.scan(component)
  local result = { detected = 0, devices = {}, errors = {} }
  for address, kind in component.list() do
    local label = classify(kind)
    if label then
      local item = {
        address = address,
        componentType = kind,
        label = label,
        methods = {}
      }

      if type(component.methods) == "function" then
        local ok, methods = pcall(component.methods, address)
        if ok and type(methods) == "table" then
          for methodName in pairs(methods) do
            item.methods[#item.methods + 1] = tostring(methodName)
          end
          table.sort(item.methods)
        elseif not ok then
          item.methodsError = tostring(methods)
        end
      else
        item.methodsError = "Methoden-Inspektion nicht verfuegbar"
      end

      result.detected = result.detected + 1
      result.devices[#result.devices + 1] = item
    end
  end

  table.sort(result.devices, function(a, b)
    if a.label == b.label then return a.address < b.address end
    return a.label < b.label
  end)
  return result
end

return M
