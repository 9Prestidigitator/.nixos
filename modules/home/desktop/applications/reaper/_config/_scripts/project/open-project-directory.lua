local _, file = reaper.EnumProjects(-1)
local directory = file:match("^(.*[/\\])")
if not directory then
  reaper.ShowMessageBox("Save the project first.", "Open project directory", 0)
elseif not reaper.CF_ShellExecute(directory) then
  reaper.ShowMessageBox("Could not open " .. directory, "Open project directory", 0)
end
