-- MGMT 2.0 hardware inventory
local M={}
function M.scan(component)
  local out={}
  for address,kind in component.list() do out[#out+1]={address=address,type=tostring(kind)} end
  table.sort(out,function(a,b) return a.type<b.type end)
  return out
end
return M
