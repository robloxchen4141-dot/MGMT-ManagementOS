-- ServertineOS 0.4 - standalone OpenSecurity control panel
-- Designed for OpenComputers / OpenOS. Uses only public component methods.
-- Exposes card writing and alarm controls; no weapon/turret controls.

local component = require("component")
local event = require("event")
local computer = require("computer")

local function getFolder()
  local src = debug.getinfo(1, "S").source or ""
  if src:sub(1, 1) == "@" then
    local folder = src:sub(2):match("^(.*)/[^/]+$")
    if folder then return folder end
  end
  return "/mgmt"
end

local ROOT = getFolder()
local gpu = nil
local screenAddress = nil
local W, H = 80, 25
local useGraphics = false

local C = {
  bg = 0x101827, panel = 0x17263B, blue = 0x55C8FF,
  white = 0xF1F5FC, muted = 0x9DB4D0, green = 0x65D6A3,
  orange = 0xFFB454, red = 0xFF7777
}

local function initDisplay()
  if not component.isAvailable("gpu") then return false end
  gpu = component.gpu
  for address in component.list("screen") do
    screenAddress = address
    break
  end
  if screenAddress then
    local ok = pcall(gpu.bind, screenAddress, false)
    if not ok then gpu = nil; return false end
  end
  local ok, w, h = pcall(gpu.getResolution)
  if ok and w and h then W, H = w, h end
  useGraphics = true
  return true
end

local function write(x, y, value, color, background)
  value = tostring(value or "")
  if y < 1 or y > H then return end
  if not useGraphics or not gpu then
    if y == 1 then print(value) end
    return
  end
  x = math.max(1, math.floor(x))
  if x > W then return end
  pcall(function()
    if background then gpu.setBackground(background) end
    if color then gpu.setForeground(color) end
    gpu.set(x, y, value:sub(1, W - x + 1))
    gpu.setBackground(C.bg)
    gpu.setForeground(C.white)
  end)
end

local function clear()
  if useGraphics and gpu then
    pcall(function()
      gpu.setBackground(C.bg)
      gpu.setForeground(C.white)
      gpu.fill(1, 1, W, H, " ")
    end)
  else
    print("\n\n========== SER VERTINE OS ==========")
  end
end

local function header(subtitle)
  if useGraphics and gpu then
    pcall(function()
      gpu.setBackground(C.panel)
      gpu.setForeground(C.blue)
      gpu.fill(1, 1, W, 3, " ")
      gpu.set(2, 1, "SER VERTINE OS")
      gpu.setForeground(C.white)
      gpu.set(2, 2, tostring(subtitle):sub(1, math.max(1, W - 3)))
      gpu.setBackground(C.bg)
      gpu.setForeground(C.white)
    end)
  else
    print("SER VERTINE OS - " .. tostring(subtitle))
    print("-----------------------------------")
  end
end

local function safeMethod(proxy, methodName, ...)
  if not proxy then return false, "Geraet nicht verfuegbar" end
  local okGet, fn = pcall(function() return proxy[methodName] end)
  if not okGet or type(fn) ~= "function" then
    return false, "Methode " .. methodName .. " nicht vorhanden"
  end
  return pcall(fn, ...)
end

local function scan(kindPart)
  local found = {}
  local ok, iterator = pcall(component.list)
  if not ok or type(iterator) ~= "function" then return found end
  for address, kind in iterator do
    local kindText = string.lower(tostring(kind))
    if string.find(kindText, kindPart, 1, true) then
      local got, proxy = pcall(component.proxy, address)
      if got and proxy then
        found[#found + 1] = { address = address, kind = tostring(kind), proxy = proxy }
      end
    end
  end
  return found
end

local writers, alarms = {}, {}
local function refresh()
  writers = scan("cardwriter")
  alarms = scan("alarm")
end

local page = "home"
local message = "System bereit."
local field = 1
local cardData = ""
local cardName = ""
local cardLocked = false
local selectedAlarm = 1
local soundList = {}
local soundIndex = 1
local confirmPending = false

local function loadSounds()
  soundList = {}
  local device = alarms[selectedAlarm]
  if device then
    local ok, result = safeMethod(device.proxy, "listSounds")
    if ok and type(result) == "table" then
      for _, sound in pairs(result) do
        soundList[#soundList + 1] = tostring(sound)
      end
      table.sort(soundList)
    elseif not ok then
      message = "Soundliste: " .. tostring(result)
    end
  end
  if #soundList == 0 then soundList = { "klaxon1" } end
  soundIndex = math.max(1, math.min(soundIndex, #soundList))
end

local function drawHome()
  clear()
  header("OpenSecurity - Sicherheitsverwaltung")
  write(3, 5, "Waehle eine Funktion:", C.blue)
  write(4, 8, "[1] RFID / Magnetkarten-Writer", C.white)
  write(4, 11, "[2] Alarmanlage", C.white)
  write(4, 14, "[R] Geraete neu suchen", C.white)
  write(4, 17, "[Q] Zurueck zum MGMT-Desktop", C.white)
  write(3, H - 4, "Card Writer: " .. #writers .. " | Alarm: " .. #alarms, C.muted)
  write(3, H - 2, message, C.muted)
end

local function drawWriter()
  clear()
  header("Card Writer")
  write(3, 5, "Gefundene Writer: " .. #writers, C.blue)
  write(3, 7, (field == 1 and "> " or "  ") .. "Kartendaten: " .. cardData, field == 1 and C.blue or C.white)
  write(3, 9, (field == 2 and "> " or "  ") .. "Anzeigename: " .. cardName, field == 2 and C.blue or C.white)
  write(3, 11, "[L] Schreibschutz: " .. (cardLocked and "AN" or "AUS"), C.white)
  write(3, 14, "[W] KARTE SCHREIBEN", C.green)
  write(3, 17, "[B] ZURUECK", C.blue)
  write(3, H - 3, "Feld antippen oder TAB wechseln; Tastatur zum Eingeben.", C.muted)
  write(3, H - 2, message, C.muted)
end

local function drawAlarm()
  clear()
  header("Alarmverwaltung")
  write(3, 5, "Gefundene Alarmgeraete: " .. #alarms, C.blue)
  if #alarms > 0 then
    write(3, 7, "Geraet: " .. selectedAlarm .. " / " .. #alarms, C.white)
    write(3, 9, "Typ: " .. alarms[selectedAlarm].kind, C.muted)
    write(3, 11, "Signal: " .. tostring(soundList[soundIndex] or "Standard"), C.white)
    write(3, 13, "[N] Naechstes Signal", C.blue)
    write(3, 15, "[A] Alarm aktivieren (zweimal bestaetigen)", C.orange)
    write(3, 17, "[S] Alarm stoppen", C.green)
    if #alarms > 1 then write(3, 19, "[D] Naechstes Alarmgeraet", C.blue) end
  else
    write(3, 9, "Kein OpenSecurity-Alarm gefunden.", C.orange)
  end
  write(3, H - 3, "[B] ZURUECK", C.blue)
  write(3, H - 2, message, C.muted)
end

local function draw()
  if page == "writer" then drawWriter()
  elseif page == "alarm" then drawAlarm()
  else drawHome() end
end

local function writeCard()
  if #writers == 0 then message = "Kein Card Writer gefunden."; return end
  if cardData == "" or cardName == "" then
    message = "Kartendaten und Anzeigename benoetigt."
    return
  end
  local kind = string.lower(writers[1].kind)
  local maxLength = string.find(kind, "rfid", 1, true) and 64 or 128
  if #cardData > maxLength then
    message = "Zu lang: maximal " .. maxLength .. " Zeichen."
    return
  end
  local ok, result = safeMethod(writers[1].proxy, "write", cardData, cardName, cardLocked)
  if ok and result ~= false then
    message = "Schreibfunktion aufgerufen. Karte in den Writer legen."
  else
    message = "Fehler beim Schreiben: " .. tostring(result)
  end
end

local function activateAlarm()
  local device = alarms[selectedAlarm]
  if not device then message = "Kein Alarmgeraet ausgewaehlt."; return end
  local sound = soundList[soundIndex]
  if sound then
    local ok, err = safeMethod(device.proxy, "setAlarm", sound)
    if not ok then message = "Signal konnte nicht gesetzt werden: " .. tostring(err); return end
  end
  local ok, err = safeMethod(device.proxy, "activate")
  if ok then message = "Alarm-Aktivierung gesendet."
  else message = "Aktivierung fehlgeschlagen: " .. tostring(err) end
end

local function stopAlarm()
  local device = alarms[selectedAlarm]
  if not device then message = "Kein Alarmgeraet ausgewaehlt."; return end
  local ok, err = safeMethod(device.proxy, "deactivate")
  if ok then message = "Alarm-Stopp gesendet."
  else message = "Stop fehlgeschlagen: " .. tostring(err) end
end

local function goHome()
  page = "home"
  confirmPending = false
end

local function touchAt(x, y)
  if page == "home" then
    if y >= 7 and y <= 9 then page = "writer"; message = "Kartendaten eingeben."
    elseif y >= 10 and y <= 12 then page = "alarm"; refresh(); loadSounds()
    elseif y >= 13 and y <= 15 then refresh(); message = "Geraetesuche abgeschlossen."
    elseif y >= H - 5 then return false end
  elseif page == "writer" then
    if y >= 6 and y <= 8 then field = 1
    elseif y >= 8 and y <= 10 then field = 2
    elseif y >= 11 and y <= 12 then cardLocked = not cardLocked
    elseif y >= 13 and y <= 15 then writeCard()
    elseif y >= 16 and y <= 18 then goHome() end
  elseif page == "alarm" then
    if y >= 12 and y <= 14 then soundIndex = soundIndex % #soundList + 1
    elseif y >= 14 and y <= 16 then
      if confirmPending then activateAlarm(); confirmPending = false
      else confirmPending = true; message = "Zum Bestaetigen erneut antippen." end
    elseif y >= 16 and y <= 18 then stopAlarm()
    elseif y >= H - 5 then goHome()
    elseif y >= 6 and y <= 8 and #alarms > 1 then
      selectedAlarm = selectedAlarm % #alarms + 1
      loadSounds()
    end
  end
  return true
end

local function keyInput(char, code)
  if code == 1 then
    if page == "home" then return false end
    goHome()
    return true
  end
  if page == "home" then
    if char == 49 then page = "writer"
    elseif char == 50 then page = "alarm"; refresh(); loadSounds()
    elseif char == 114 or char == 82 then refresh(); message = "Geraetesuche abgeschlossen."
    elseif char == 113 or char == 81 then return false end
  elseif page == "writer" then
    if char == 98 or char == 66 then goHome()
    elseif char == 108 or char == 76 then cardLocked = not cardLocked
    elseif char == 119 or char == 87 then writeCard()
    elseif code == 15 then field = field % 2 + 1
    elseif code == 14 then
      if field == 1 then cardData = cardData:sub(1, -2)
      else cardName = cardName:sub(1, -2) end
    elseif char and char >= 32 and char <= 126 then
      if field == 1 then cardData = cardData .. string.char(char)
      else cardName = cardName .. string.char(char) end
    end
  elseif page == "alarm" then
    if char == 98 or char == 66 then goHome()
    elseif char == 110 or char == 78 then soundIndex = soundIndex % #soundList + 1
    elseif char == 100 or char == 68 then
      if #alarms > 1 then selectedAlarm = selectedAlarm % #alarms + 1; loadSounds() end
    elseif char == 97 or char == 65 then
      if confirmPending then activateAlarm(); confirmPending = false
      else confirmPending = true; message = "Taste A erneut druecken zum Bestaetigen." end
    elseif char == 115 or char == 83 then stopAlarm(); confirmPending = false end
  end
  return true
end

-- Start with a visible screen even if optional modules are missing.
local displayOk = initDisplay()
refresh()
if #alarms > 0 then loadSounds() end
if not displayOk then
  print("ServertineOS: Kein GPU/Screen erkannt. Tastaturmodus wird verwendet.")
end

local running = true
while running do
  local okDraw, drawErr = pcall(draw)
  if not okDraw then
    print("ServertineOS Anzeige-Fehler: " .. tostring(drawErr))
    print("Q = Beenden")
  end
  local name, address, a, b = event.pull()
  if name == "touch" then
    running = touchAt(tonumber(a) or 1, tonumber(b) or 1)
  elseif name == "key_down" then
    running = keyInput(a, b)
  end
end

if useGraphics and gpu then
  pcall(function()
    gpu.setBackground(C.bg)
    gpu.setForeground(C.white)
    gpu.fill(1, 1, W, H, " ")
  end)
end
print("ServertineOS beendet.")
