-- MGMT compatibility manager 1.0
local M={}
function M.scan(component)
  local result={total=0,counts={},integrations={}}
  for _,kind in component.list() do
    result.total=result.total+1
    result.counts[kind]=(result.counts[kind] or 0)+1
  end
  local folder=(debug.getinfo(1,"S").source or ""):sub(2):match("^(.*)/[^/]+$") or "/mgmt/core"
  local adapterPath=folder.."/adapters/opensecurity.lua"
  local adapterChunk=loadfile(adapterPath)
  local osResult
  if adapterChunk then
    local ok,adapter=pcall(adapterChunk)
    if ok and type(adapter)=="table" and type(adapter.scan)=="function" then
      local scanOk,data=pcall(adapter.scan,component)
      if scanOk then osResult=data end
    end
  end
  local osStatus="Adapter nicht geladen"
  if osResult then osStatus=tostring(osResult.detected).." Geraet(e) erkannt" end
  result.openSecurity=osResult
  result.integrations={
    {name="OpenComputers",status="Basis-Komponenten erkannt"},
    {name="OpenSecurity",status=osStatus},
    {name="Applied Energistics 2",status="Adapter geplant"},
    {name="Mekanism",status="Adapter geplant"},
    {name="Create",status="Adapter geplant"},
    {name="Draconic Evolution",status="Adapter geplant"}
  }
  return result
end
return M
