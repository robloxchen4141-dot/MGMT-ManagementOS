-- MGMT 2.0 minimal stable UI
local M={}
local component=require("component")
local gpu=nil
local W,H=80,25
local BG,PANEL,FG,BLUE,MUTED=0x101827,0x182A42,0xF1F5FC,0x55C8FF,0x9DB4D0
function M.init()
  gpu=nil
  if not component.isAvailable("gpu") then return false,"GPU nicht gefunden" end
  local ok,p=pcall(function() return component.gpu end)
  if not ok or not p then return false,"GPU nicht verfuegbar" end
  gpu=p
  local screen
  for a in component.list("screen") do screen=a; break end
  if screen then local b,e=pcall(gpu.bind,screen,false); if not b then gpu=nil; return false,tostring(e) end end
  local r,w,h=pcall(gpu.getResolution)
  if r and w and h then W,H=w,h end
  return true
end
function M.size() return W,H end
function M.graphics() return gpu~=nil end
function M.clear()
  if gpu then pcall(function() gpu.setBackground(BG); gpu.setForeground(FG); gpu.fill(1,1,W,H," ") end)
  else print("\n") end
end
function M.text(x,y,s,color,bg)
  s=tostring(s or ""); x=math.floor(tonumber(x) or 1); y=math.floor(tonumber(y) or 1)
  if y<1 or y>H or x>W then return false end
  if not gpu then if y==1 then print(s) end; return false end
  return pcall(function()
    gpu.setBackground(bg or BG); gpu.setForeground(color or FG)
    gpu.set(math.max(1,x),y,s:sub(1,math.max(0,W-math.max(1,x)+1)))
    gpu.setBackground(BG); gpu.setForeground(FG)
  end)
end
function M.header(title,sub)
  if not gpu then print("\n=== "..tostring(title).." - "..tostring(sub).." ==="); return end
  pcall(function()
    gpu.setBackground(PANEL); gpu.setForeground(BLUE); gpu.fill(1,1,W,3," ")
    gpu.set(2,1,tostring(title):sub(1,W-2)); gpu.setForeground(FG)
    gpu.set(2,2,tostring(sub or ""):sub(1,W-2))
    gpu.setBackground(BG); gpu.setForeground(FG)
  end)
end
function M.button(x,y,w,label,active) return M.text(x,y,"[ "..tostring(label).." ]",active and BLUE or FG,active and 0x15506D or PANEL) end
function M.footer(s) return M.text(2,H,tostring(s or ""),MUTED) end
function M.message(title,msg) M.clear(); M.header(title,"MGMT"); M.text(2,6,tostring(msg),FG); M.footer("Taste eine Taste") end
function M.reset() if gpu then pcall(function() gpu.setBackground(0); gpu.setForeground(0xFFFFFF) end) end end
return M
