-- MGMT OpenSecurity adapter 1.0 - passive discovery only.
local M={}
local labels={
  alarm="Alarm",cardwriter="Karten-Writer",rfid="RFID",magreader="Magnetkarten-Leser",
  biometric="Biometrie-Leser",door="Tuersteuerung",keypad="Tastenfeld",
  security="Sicherheits-Terminal",entity="Entity-Detektor",datablock="Datenblock"
}
function M.scan(component)
  local out={detected=0,devices={}}
  for address,kind in component.list() do
    local s=string.lower(tostring(kind))
    local label
    for needle,name in pairs(labels) do
      if string.find(s,needle,1,true) then label=name; break end
    end
    if label then
      local item={address=address,kind=tostring(kind),label=label,methods={}}
      if type(component.methods)=="function" then
        local ok,methods=pcall(component.methods,address)
        if ok and type(methods)=="table" then
          for methodName in pairs(methods) do item.methods[#item.methods+1]=tostring(methodName) end
          table.sort(item.methods)
        end
      end
      out.detected=out.detected+1
      out.devices[#out.devices+1]=item
    end
  end
  table.sort(out.devices,function(a,b) return a.label<b.label end)
  return out
end
return M
