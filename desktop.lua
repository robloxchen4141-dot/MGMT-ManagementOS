-- MGMT ManagementOS desktop - touch/mouse event launcher
local component=require("component")
local computer=require("computer")
local event=require("event")
local source=debug.getinfo(1,"S").source
local here=source:sub(1,1)=="@" and source:sub(2):match("^(.*)/[^/]+$") or "/mgmt"
here=here or "/mgmt"
local function path(p) return here.."/"..p end
local chunk,err=loadfile(path("core/ui.lua"))
if not chunk then error("MGMT UI fehlt: "..tostring(err)) end
local ui=chunk()
local ok,why=ui.init()
local w,h=ui.size()
local apps={
 {id="security",name="ServertineOS",short="SECURITY",glyph="S",color=0x087E8B},
 {id="hardware",name="Hardware",short="MONITOR",glyph="H",color=0x3157A4},
 {id="compat",name="Compatibility",short="CENTER",glyph="C",color=0x7046A8}
}
local function drawIcon(x,y,a)
 ui.text(x,y,"+--------------+",0x35506D)
 ui.appIcon(x+4,y+1,a.glyph)
 ui.text(x+1,y+5,a.name,0xFFFFFF)
 ui.text(x+1,y+6,a.short,0x9DB4D0)
 ui.text(x,y+7,"+--------------+",0x35506D)
end
local function draw()
 ui.clear()
 ui.header("MGMT MANAGEMENTOS","Desktop | App Launcher")
 ui.text(3,5,"Willkommen bei MGMT",0x55C8FF)
 ui.text(3,6,"App-Symbol antippen zum Oeffnen",0x9DB4D0)
 local start=math.max(2,math.floor((w-52)/2)+1)
 for i,a in ipairs(apps) do drawIcon(start+(i-1)*18,8,a) end
 ui.text(3,h-3,"RAM: "..math.floor(computer.totalMemory()/1024).." KB",0x9DB4D0)
 ui.text(3,h-2,"Touchscreen: antippen | Q: Beenden",0x9DB4D0)
 if not ok then ui.text(3,h-4,"Grafik: "..tostring(why),0xFFAA55) end
end
local function waitBack()
 while true do
  local name,addr,a,b=event.pull()
  if name=="touch" and b>=h-3 then return end
  if name=="key_down" and (a==113 or a==81 or b==16) then return end
 end
end
local function run(pathname,title)
 local f,e=loadfile(path(pathname))
 if not f then ui.message(title,"Datei fehlt: "..tostring(e)); waitBack(); return end
 local success,problem=pcall(f)
 if not success then ui.message(title,"Fehler: "..tostring(problem)); waitBack() end
end
local function listPage(title,subtitle,lines)
 while true do
  ui.clear(); ui.header(title,subtitle)
  if #lines==0 then ui.text(3,6,"Keine Daten verfuegbar.") end
  for i=1,math.min(#lines,h-8) do ui.text(3,4+i,lines[i]) end
  ui.text(3,h-2,"[ ZURUECK ] - antippen",0x55C8FF)
  local name,addr,a,b=event.pull()
  if name=="touch" and b>=h-3 then return end
  if name=="key_down" and (a==113 or a==81 or b==16) then return end
 end
end
local function hardware()
 local lines={}
 for address,kind in component.list() do lines[#lines+1]=tostring(kind).."  "..tostring(address):sub(1,8) end
 table.sort(lines)
 listPage("MGMT","Hardware Monitor",lines)
end
local function compatibility()
 local lines={}
 local f=loadfile(path("core/compat.lua"))
 if f then
  local good,mod=pcall(f)
  if good and mod and mod.scan then
   local scanned,data=pcall(mod.scan,component)
   if scanned and data and data.integrations then
    for _,v in ipairs(data.integrations) do lines[#lines+1]=tostring(v.name)..": "..tostring(v.status) end
   else lines[1]="Scanfehler: "..tostring(data) end
  else lines[1]="Kompatibilitaetsmodul konnte nicht geladen werden." end
 else lines[1]="Datei fehlt: core/compat.lua" end
 listPage("MGMT","Compatibility Center",lines)
end
while true do
 draw()
 local name,addr,x,y,button=event.pull()
 if name=="touch" or name=="drop" then
  local start=math.max(2,math.floor((w-52)/2)+1)
  for i,a in ipairs(apps) do
   local left=start+(i-1)*18
   if x>=left and x<=left+15 and y>=8 and y<=15 then
    if a.id=="security" then run("servertineos.lua","ServertineOS")
    elseif a.id=="hardware" then hardware()
    elseif a.id=="compat" then compatibility() end
   end
  end
 elseif name=="key_down" then
  if x==113 or x==81 then break end
 end
end
ui.clear()
