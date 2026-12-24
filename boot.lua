-- MGMT 2.0 OpenOS chainloader
local src=debug.getinfo(1,"S").source or ""
local root=src:sub(1,1)=="@" and src:sub(2):match("^(.*)/[^/]+$") or "/mgmt"
local file,err=loadfile(root.."/mgmt.lua")
if not file then error("MGMT Startdatei fehlt: "..tostring(err)) end
return file()
