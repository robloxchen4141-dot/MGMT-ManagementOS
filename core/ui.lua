-- MGMT UI library 1.0
-- OpenComputers Rebooted / OpenOS. Safe fallback when no GPU is present.
local M = {}
local component = require("component")
local gpu, W, H = nil, 80, 25
local BG, PANEL, FG, MUTED, BLUE = 0x101827, 0x182A42, 0xF1F5FC, 0x9DB4D0, 0x55C8FF

function M.init()
  if not component.isAvailable("gpu") then return false, "GPU nicht gefunden" end
  gpu = component.gpu
  local screen
  for address in component.list("screen") do screen = address; break end
  if screen then
    local ok, err = pcall(gpu.bind, screen, false)
    if not ok then gpu = nil; return false, tostring(err) end
  end
  local ok, w, h = pcall(gpu.getResolution)
  if ok and w and h then W, H = w, h end
  return true
end
function M.size() return W, H end
function M.graphics() return gpu ~= nil end
function M.clear()
  if not gpu then return end
  pcall(function() gpu.setBackground(BG); gpu.setForeground(FG); gpu.fill(1,1,W,H," ") end)
end
function M.text(x,y,value,color,bg)
  value=tostring(value or "")
  if not gpu then if y==1 then print(value) end; return end
  if y<1 or y>H then return end
  x=math.max(1,math.floor(x))
  if x>W then return end
  pcall(function()
    gpu.setBackground(bg or BG); gpu.setForeground(color or FG)
    gpu.set(x,y,value:sub(1,W-x+1))
    gpu.setBackground(BG); gpu.setForeground(FG)
  end)
end
function M.header(title,subtitle)
  if not gpu then print("\n=== "..tostring(title).." | "..tostring(subtitle).." ==="); return end
  pcall(function()
    gpu.setBackground(PANEL); gpu.setForeground(BLUE); gpu.fill(1,1,W,3," ")
    gpu.set(2,1,tostring(title):sub(1,W-2))
    gpu.setForeground(FG); gpu.set(2,2,tostring(subtitle):sub(1,W-2))
    gpu.setBackground(BG); gpu.setForeground(FG)
  end)
end
function M.button(x,y,width,label,selected)
  local bg=selected and 0x15506D or PANEL
  M.text(x,y,"["..tostring(label).."]",selected and BLUE or FG,bg)
end
function M.footer(value) M.text(2,H,tostring(value or ""),MUTED) end
function M.message(title,message)
  M.clear(); M.header(title,"MGMT"); M.text(3,6,message,FG); M.footer("Taste druecken")
end
function M.reset()
  if gpu then pcall(function() gpu.setBackground(0x000000); gpu.setForeground(0xFFFFFF) end) end
end
return M
