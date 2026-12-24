-- MGMT compatibility discovery layer
-- Detects OpenComputers components only. Mod integrations require verified APIs.
local M = {}

local known = {
  internet = "Internet",
  filesystem = "Dateisystem",
  gpu = "Grafikkarte",
  screen = "Bildschirm",
  keyboard = "Tastatur",
  redstone = "Redstone",
  modem = "Modem",
  reactor = "Reaktor-Komponente (falls vom Mod bereitgestellt)",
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
  result.integrations = {
    { name = "OpenComputers", status = "Basis-API erkannt" },
    { name = "OpenSecurity", status = "Adapter benoetigt API-Test im Modpack" },
    { name = "Applied Energistics 2", status = "Adapter noch nicht implementiert" },
    { name = "Mekanism", status = "Adapter noch nicht implementiert" },
    { name = "Create", status = "Adapter noch nicht implementiert" },
    { name = "Draconic Evolution", status = "Adapter noch nicht implementiert" }
  }
  return result
end

return M
