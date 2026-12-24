-- MGMT 2.0 compatibility overview. Adapters are reported only when present.
local M={}
function M.scan(component)
  local devices={}
  for address,kind in component.list() do devices[#devices+1]={address=address,type=tostring(kind)} end
  local integrations={
    {name="OpenComputers",status="Verfuegbar"},
    {name="OpenSecurity",status="Geraete werden gesucht"},
    {name="Applied Energistics 2",status="Adapter noch nicht implementiert"},
    {name="Mekanism",status="Adapter noch nicht implementiert"},
    {name="Create",status="Adapter noch nicht implementiert"},
    {name="Draconic Evolution",status="Adapter noch nicht implementiert"}
  }
  local count=0
  for _,d in ipairs(devices) do
    local t=d.type:lower()
    if t:find("os_",1,true) or t:find("security",1,true) or t:find("cardwriter",1,true) or t:find("alarm",1,true) then count=count+1 end
  end
  integrations[2].status=count>0 and (count.." OpenSecurity-Komponenten erkannt") or "Keine Komponenten erkannt"
  return {total=#devices,integrations=integrations,devices=devices}
end
return M
