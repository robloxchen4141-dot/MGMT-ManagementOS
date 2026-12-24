-- MGMT 2.0 OpenSecurity read-only discovery adapter
local M={}
function M.scan(component)
  local found={}
  for address,kind in component.list() do
    local t=tostring(kind):lower()
    if t:find("os_",1,true) or t:find("security",1,true) or t:find("cardwriter",1,true) or t:find("alarm",1,true) then
      local methods={}
      local ok,list=pcall(component.methods,address)
      if ok and type(list)=="table" then for name in pairs(list) do methods[#methods+1]=tostring(name) end end
      table.sort(methods)
      found[#found+1]={address=address,type=tostring(kind),methods=methods}
    end
  end
  return found
end
return M
