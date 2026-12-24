-- MGMT ManagementOS graphical desktop
-- Touch-screen app launcher. On OpenComputers, screen taps arrive as "touch" events.
local component = require("component")
local computer = require("computer")
local event = require("event")
local uiChunk, err = loadfile("/mgmt/core/ui.lua")
if not uiChunk then error(err) end
local ui = uiChunk()
ui.init()
local width, height = ui.size()

local apps = {
  {x=5,  id="security", icon="S", title="ServertineOS", sub="Security"},
  {x=24, id="hardware", icon="H", title="Hardware", sub="Monitor"},
  {x=43, id="compat", icon="C", title="Compatibility", sub="Center"}
}

local function drawTile(a)
  ui.text(a.x, 8, "+--------------+", 0x35506D)
  ui.appIcon(a.x + 4, 9, a.icon)
  ui.text(a.x + 1, 13, a.title, 0xEAF2FF)
  ui.text(a.x + 1, 14, a.sub, 0x9DB4D0)
  ui.text(a.x, 15, "+--------------+", 0x35506D)
end

local function drawDesktop()
  ui.clear()
  ui.header("MGMT MANAGEMENTOS", "Desktop 0.6-dev | App Center")
  ui.text(3, 5, "Willkommen bei MGMT", 0x55C8FF)
  ui.text(3, 6, "App-Symbole antippen, um Programme zu starten.")
  for _, a in ipairs(apps) do drawTile(a) end
  ui.text(3, height - 3, "System: MGMT | RAM: " ..
    tostring(math.floor(computer.totalMemory() / 1024)) .. " KB", 0x9DB4D0)
  ui.text(3, height - 2, "Touch: App oeffnen | Q: Desktop beenden", 0x9DB4D0)
  ui.refresh()
end

local function waitBack()
  while true do
    local name, _, _, y = event.pull()
    if name == "touch" and y >= height - 3 then return end
    if name == "key_down" then
      local _, _, char = event.pull(0)
      if char == 113 or char == 81 then return end
    end
  end
end

local function runApp(path, title)
  local app, loadError = loadfile(path)
  if not app then ui.message(title, "App konnte nicht geladen werden: " .. tostring(loadError)); waitBack(); return end
  local ok, runError = pcall(app)
  if not ok then ui.message(title .. " - FEHLER", tostring(runError)); waitBack() end
end

local function showList(title, subtitle, lines)
  while true do
    ui.clear(); ui.header(title, subtitle)
    for i = 1, math.min(#lines, height - 8) do ui.text(3, 4 + i, lines[i]) end
    ui.text(3, height - 2, "[ Zurueck ] - antippen", 0x55C8FF)
    local name, _, _, y = event.pull()
    if name == "touch" and y >= height - 3 then return end
    if name == "key_down" then
      local _, _, char = event.pull(0)
      if char == 113 or char == 81 then return end
    end
  end
end

local function showHardware()
  local lines = {}
  for address, kind in component.list() do
    lines[#lines + 1] = tostring(kind) .. "  " .. tostring(address):sub(1, 8)
  end
  showList("MGMT", "Hardware Monitor", lines)
end

local function showCompatibility()
  local lines = {}
  local chunk = loadfile("/mgmt/core/compat.lua")
  if chunk then
    local ok, compat = pcall(chunk)
    if ok and compat and compat.scan then
      local scanOk, data = pcall(compat.scan, component)
      if scanOk and data and data.integrations then
        for _, item in ipairs(data.integrations) do
          lines[#lines + 1] = tostring(item.name) .. ": " .. tostring(item.status)
        end
      end
    end
  end
  showList("MGMT", "Compatibility Center", lines)
end

while true do
  drawDesktop()
  local name, _, x, y = event.pull()
  if name == "touch" then
    for _, a in ipairs(apps) do
      if x >= a.x and x <= a.x + 15 and y >= 8 and y <= 15 then
        if a.id == "security" then runApp("/mgmt/servertineos.lua", "ServertineOS")
        elseif a.id == "hardware" then showHardware()
        elseif a.id == "compat" then showCompatibility() end
        break
      end
    end
  elseif name == "key_down" then
    local _, _, char = event.pull(0)
    if char == 113 or char == 81 then break end
  end
end
