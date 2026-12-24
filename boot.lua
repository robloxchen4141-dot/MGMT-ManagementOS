-- MGMT OpenOS chainloader entry.
-- This is NOT an EEPROM BIOS bootloader; run from OpenOS.
local base = "/mgmt"
local path = base .. "/desktop.lua"
local chunk, err = loadfile(path)
if not chunk then
  io.stderr:write("MGMT Boot: Desktop nicht gefunden: " .. tostring(err) .. "\n")
  return
end
local ok, runError = pcall(chunk)
if not ok then
  io.stderr:write("MGMT Boot: " .. tostring(runError) .. "\n")
end
