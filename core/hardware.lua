-- MGMT hardware discovery
local M = {}

function M.scan(component, computer)
  local report = {total = 0, components = {}, gpu = nil, screen = nil, filesystem = {}}
  for address, kind in component.list() do
    report.total = report.total + 1
    report.components[#report.components + 1] = {address = address, type = kind}
    if kind == "gpu" and not report.gpu then
      report.gpu = address
    elseif kind == "screen" and not report.screen then
      report.screen = address
    elseif kind == "filesystem" then
      report.filesystem[#report.filesystem + 1] = address
    end
  end
  report.memory = {total = computer.totalMemory(), free = computer.freeMemory()}
  return report
end

return M
