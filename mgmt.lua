-- MGMT 2.0 entry point
local src=debug.getinfo(1,"S").source or ""
local root=src:sub(1,1)=="@" and src:sub(2):match("^(.*)/[^/]+$") or "/mgmt"
local file,err=loadfile(root.."/desktop.lua")
if not file then error("MGMT Desktop kann nicht geladen werden: "..tostring(err)) end
return file()
