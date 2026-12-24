-- MGMT 1.0 main entry point. Start with: lua /mnt/<disk>/mgmt/mgmt.lua
local source=debug.getinfo(1,"S").source or ""
local ROOT=(source:sub(1,1)=="@" and source:sub(2):match("^(.*)/[^/]+$")) or "/mgmt"
local file=ROOT.."/desktop.lua"
local chunk,err=loadfile(file)
if not chunk then error("MGMT Desktop fehlt: "..tostring(err)) end
return chunk()
