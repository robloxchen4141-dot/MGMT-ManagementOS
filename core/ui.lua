-- MGMT minimal GPU UI helpers
local component = require("component")
local M = {}
local gpu = component.isAvailable("gpu") and component.gpu or nil

local function dimensions()
  if not gpu then return 80, 25 end
  local ok, w, h = pcall(gpu.getResolution)
  if ok and w and h then return w, h end
  return 80, 25
end

function M.clear()
  if not gpu then return end
  local w, h = dimensions()
  gpu.setBackground(0x101827)
  gpu.setForeground(0xEAF2FF)
  gpu.fill(1, 1, w, h, " ")
end

function M.text(x, y, value)
  if not gpu then print(value); return end
  gpu.set(x, y, tostring(value))
end

function M.header(title, subtitle)
  if not gpu then print(title .. " - " .. subtitle); return end
  local w = dimensions()
  gpu.setBackground(0x15243A)
  gpu.setForeground(0x55C8FF)
  gpu.fill(1, 1, w, 3, " ")
  gpu.set(2, 1, title)
  gpu.setForeground(0xFFFFFF)
  gpu.set(2, 2, subtitle)
  gpu.setBackground(0x101827)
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
