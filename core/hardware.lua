-- MGMT hardware inventory 1.0
local M={}
function M.scan(component,computer)
  local r={total=0,components={},counts={},gpu=false,screen=false,filesystem=0}
  for address,kind in component.list() do
    r.total=r.total+1
    r.counts[kind]=(r.counts[kind] or 0)+1
    r.components[#r.components+1]={address=address,kind=kind}
    if kind=="gpu" then r.gpu=true elseif kind=="screen" then r.screen=true elseif kind=="filesystem" then r.filesystem=r.filesystem+1 end
  end
  table.sort(r.components,function(a,b) return tostring(a.kind)<tostring(b.kind) end)
  local ok,total,free=pcall(function() return computer.totalMemory(),computer.freeMemory() end)
  if ok then r.memoryTotal=total; r.memoryFree=free end
  return r
end
return M
