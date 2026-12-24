-- MGMT compatibility discovery layer
local M = {}

local known = {
  internet = "Internet",
  filesystem = "Dateisystem",
  gpu = "Grafikkarte",
  screen = "Bildschirm",
  keyboard = "Tastatur",
  redstone = "Redstone",
  modem = "Modem",
  reactor = "Reaktor-Komponente",
  transposer = "Transposer",
  energy = "Energie-Komponente"
}

function M.scan(component)
  local result = { total = 0, entries = {}, counts = {}, integrations = {} }
  for address, kind in component.list() do
    result.total = result.total + 1
    result.counts[kind] = (result.counts[kind] or 0) + 1
    result.entries[#result.entries + 1] = {
      address = address,
      kind = kind,
      label = known[kind] or "Unbekannte Komponente"
    }
  end

  table.sort(result.entries, function(a, b)
    if a.kind == b.kind then return a.address < b.address end
    return a.kind < b.kind
  end)

  local openSecurity
  local adapterChunk = loadfile("/mgmt/core/adapters/opensecurity.lua")
  if adapterChunk then
    local ok, adapter = pcall(adapterChunk)
    if ok and type(adapter) == "table" and type(adapter.scan) == "function" then
      local scanOk, scanResult = pcall(adapter.scan, component)
      if scanOk then openSecurity = scanResult end
    end
  end

  result.openSecurity = openSecurity
  local osStatus = "Adapter geladen; keine passenden Komponenten erkannt"
  if openSecurity then
    if openSecurity.detected > 0 then
      osStatus = tostring(openSecurity.detected) .. " OpenSecurity-Komponente(n) erkannt"
    else
      osStatus = "Adapter aktiv; keine OpenSecurity-Komponenten erkannt"
    end
  else
    osStatus = "Adapterdatei fehlt oder konnte nicht geladen werden"
  end

  result.integrations = {
    { name = "OpenComputers", status = "Basis-API erkannt" },
    { name = "OpenSecurity", status = osStatus },
    { name = "Applied Energistics 2", status = "Adapter noch nicht implementiert" },
    { name = "Mekanism", status = "Adapter noch nicht implementiert" },
    { name = "Create", status = "Adapter noch nicht implementiert" },
    { name = "Draconic Evolution", status = "Adapter noch nicht implementiert" }
  }
  return result
end

return M
