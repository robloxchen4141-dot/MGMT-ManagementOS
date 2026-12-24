-- MGMT OpenOS launcher. This is not an EEPROM BIOS.
local source=debug.getinfo(1,"S").source or ""
local ROOT=(source:sub(1,1)=="@" and source:sub(2):match("^(.*)/[^/]+$")) or "/mgmt"
local chunk,err=loadfile(ROOT.."/mgmt.lua")
if not chunk then error("MGMT Startdatei fehlt: "..tostring(err)) end
return chunk()
