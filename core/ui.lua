-- MGMT graphical UI helpers
-- OpenComputers 1.9.x compatible; no disk writes.

local component = require("component")
local M = {}
local gpu = nil
local width, height = 80, 25

function M.init()
  if not component.isAvailable("gpu") then
    gpu = nil
    return false, "GPU nicht gefunden"
  end

  gpu = component.gpu
  local screenAddress
  for address in component.list("screen") do
    screenAddress = address
    break
  end

  if screenAddress then
    local ok, err = pcall(gpu.bind, screenAddress, false)
    if not ok then return false, tostring(err) end
  end

  local ok, w, h = pcall(gpu.getResolution)
  if ok and w and h then
    width, height = w, h
  end
  return true
end

function M.size()
  return width, height
end

function M.clear()
  if not gpu then return end
  gpu.setBackground(0x101827)
  gpu.setForeground(0xEAF2FF)
  gpu.fill(1, 1, width, height, " ")
end

function M.text(x, y, value, foreground, background)
  value = tostring(value or "")
  if not gpu then
    if y == 1 then print(value) end
    return
  end
  if y < 1 or y > height then return end
  if background then gpu.setBackground(background) end
  if foreground then gpu.setForeground(foreground) end
  if x < 1 then
    value = value:sub(2 - x)
    x = 1
  end
  if x <= width then
    value = value:sub(1, width - x + 1)
    gpu.set(x, y, value)
  end
  gpu.setBackground(0x101827)
  gpu.setForeground(0xEAF2FF)
end

function M.header(title, subtitle)
  if not gpu then
    print(title .. " - " .. subtitle)
    return
  end
  gpu.setBackground(0x15243A)
  gpu.setForeground(0x55C8FF)
  gpu.fill(1, 1, width, 3, " ")
  gpu.set(2, 1, tostring(title):sub(1, width - 2))
  gpu.setForeground(0xFFFFFF)
  gpu.set(2, 2, tostring(subtitle):sub(1, width - 2))
  gpu.setBackground(0x101827)
  gpu.setForeground(0xEAF2FF)
end

function M.footer(value)
  M.text(2, height, value, 0x9DB4D0)
end

function M.line(y, char, color)
  if not gpu or y < 1 or y > height then return end
  gpu.setForeground(color or 0x35506D)
  gpu.set(y and 1 or 1, y, string.rep(char or "-", width))
  gpu.setForeground(0xEAF2FF)
end

function M.refresh() end

function M.message(title, message)
  M.clear()
  M.header(title, "MGMT")
  M.text(3, 5, message)
  M.refresh()
end

return M
