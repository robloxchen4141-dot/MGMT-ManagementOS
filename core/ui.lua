-- MGMT UI library 1.1 - OpenComputers Rebooted / OpenOS
-- Backwards-compatible API used by desktop.lua and servertineos.lua.
local M = {}
local component = require("component")
local gpu, screenAddress = nil, nil
local W, H = 80, 25
local BG, PANEL, FG = 0x101827, 0x182A42, 0xF1F5FC
local MUTED, BLUE = 0x9DB4D0, 0x55C8FF

local function safe(fn, ...)
  if type(fn) ~= "function" then return false, "Methode nicht verfuegbar" end
  return pcall(fn, ...)
end

function M.init()
  gpu, screenAddress = nil, nil
  local ok, available = pcall(component.isAvailable, "gpu")
  if not ok or not available then return false, "GPU nicht gefunden" end
  local good, proxy = pcall(function() return component.gpu end)
  if not good or not proxy then return false, "GPU konnte nicht geladen werden" end
  gpu = proxy
  for address in component.list("screen") do screenAddress = address; break end
  if screenAddress then
    local bound, err = safe(gpu.bind, screenAddress, false)
    if not bound then gpu = nil; return false, "Bildschirmbindung fehlgeschlagen: "..tostring(err) end
  end
  local res, w, h = safe(gpu.getResolution)
  if res and type(w)=="number" and type(h)=="number" then W,H=w,h end
  return true
end

function M.size() return W,H end
function M.graphics() return gpu ~= nil end

function M.clear()
  if not gpu then return false end
  local ok = pcall(function()
    gpu.setBackground(BG); gpu.setForeground(FG)
    gpu.fill(1,1,W,H," ")
  end)
  return ok
end

function M.text(x,y,value,color,bg)
  value=tostring(value or "")
  x=math.floor(tonumber(x) or 1); y=math.floor(tonumber(y) or 1)
  if y<1 or y>H or x>W then return false end
  if x<1 then value=value:sub(2-x); x=1 end
  if not gpu then
    if y==1 then print(value) end
    return false
  end
  return pcall(function()
    gpu.setBackground(bg or BG)
    gpu.setForeground(color or FG)
    gpu.set(x,y,value:sub(1,math.max(0,W-x+1)))
    gpu.setBackground(BG); gpu.setForeground(FG)
  end)
end

function M.header(title,subtitle)
  if not gpu then
    print("\n=== "..tostring(title).." | "..tostring(subtitle).." ===")
    return false
  end
  return pcall(function()
    gpu.setBackground(PANEL); gpu.setForeground(BLUE)
    gpu.fill(1,1,W,3," ")
    gpu.set(2,1,tostring(title or "MGMT"):sub(1,math.max(1,W-2)))
    gpu.setForeground(FG)
    gpu.set(2,2,tostring(subtitle or ""):sub(1,math.max(1,W-2)))
    gpu.setBackground(BG); gpu.setForeground(FG)
  end)
end

function M.button(x,y,width,label,selected)
  local text="[ "..tostring(label or "OK").." ]"
  if width and width>0 then text=text:sub(1,width) end
  return M.text(x,y,text,selected and BLUE or FG,selected and 0x15506D or PANEL)
end

function M.footer(value)
  return M.text(2,H,tostring(value or ""),MUTED)
end

function M.message(title,message)
  M.clear()
  M.header(title,"MGMT")
  M.text(3,6,tostring(message or ""),FG)
  M.footer("Taste eine Taste")
end

function M.reset()
  if gpu then
    pcall(function()
      gpu.setBackground(0x000000); gpu.setForeground(0xFFFFFF)
    end)
  end
end

return M
