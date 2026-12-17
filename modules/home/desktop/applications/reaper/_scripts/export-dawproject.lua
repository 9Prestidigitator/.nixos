local r = reaper
local project, path = r.EnumProjects(-1, "")
local function message(text) r.ShowMessageBox(text, "Export DAWproject", 0) end
if r.GetPlayState() & 4 ~= 0 then return message("Stop recording before exporting.") end
if path == "" then return message("Save the project before exporting.") end
if r.IsProjectDirty(project) ~= 0 then
  if r.ShowMessageBox("Save changes before exporting?", "Export DAWproject", 1) ~= 1 then return end
  r.Main_SaveProject(project, false)
  if r.IsProjectDirty(project) ~= 0 then return message("Could not save changes.") end
end

local folder, name = path:match("^(.*)/([^/]+)$")
if not folder or path:find('[%c"]') then return message("Unsupported project path.") end
local dest = folder .. "/DAWproject/" .. name:gsub("%.[^.]+$", "") .. os.date(" %Y-%m-%d %H-%M-%S.dawproject")
local status = os.tmpname()
local command = string.format('%s "%s" "%s" "%s" %s', writer, path, dest, status, mode)
r.ExecProcess(command, -1)

-- Keep the arrange view responsive while the converter embeds project media.
local started, nextCheck = r.time_precise(), 0
local function poll()
  local now = r.time_precise()
  if now < nextCheck then return r.defer(poll) end
  nextCheck = now + 0.25
  local file = io.open(status)
  local result = file and file:read("*l")
  if file then file:close() end
  if not result then
    if now - started < 30 or r.file_exists(status .. ".log") then return r.defer(poll) end
    os.remove(status)
    return message("Could not start ProjectConverter.")
  end
  local log = io.open(status .. ".log")
  local details = log and log:read("*a") or ""
  if log then log:close() end
  os.remove(status)
  os.remove(status .. ".log")
  if result ~= "0" then return message("Export failed.\n" .. details:sub(1, 1500)) end
  if mode ~= "bitwig" or details ~= "" then
    message("Created " .. dest .. (details ~= "" and "\n\nConverter warnings\n" .. details:sub(1, 1500) or ""))
  end
end
r.defer(poll)
