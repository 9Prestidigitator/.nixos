local r = reaper
local function message(text) r.ShowMessageBox(text, "Stem separation", 0) end
local project = r.EnumProjects(-1)
if r.GetPlayState() & 4 ~= 0 then return message("Stop recording first.") end
local item = r.GetSelectedMediaItem(project, 0)
local take = item and r.GetActiveTake(item)
if r.CountSelectedMediaItems(project) ~= 1 or not take or r.TakeIsMIDI(take) then
  return message("Select one audio item.")
end

local position = r.GetMediaItemInfo_Value(item, "D_POSITION")
local length = r.GetMediaItemInfo_Value(item, "D_LENGTH")
local parent = r.GetMediaItemTrack(item)
local _, trackName = r.GetTrackName(parent)
local options = {"vocals", "drums", "bass", "guitar", "piano", "other"}
local stems, enabled = {}, {}
for _, stem in ipairs(options) do enabled[stem] = true end
local playStems = false
local dir

local function unchanged()
  return r.EnumProjects(-1) == project and r.ValidatePtr2(project, item, "MediaItem*")
    and r.GetMediaItemTrack(item) == parent and r.GetActiveTake(item) == take
    and r.GetMediaItemInfo_Value(item, "D_POSITION") == position
    and r.GetMediaItemInfo_Value(item, "D_LENGTH") == length and r.GetPlayState() & 4 == 0
end

local function label(stem) return stem:gsub("^%l", string.upper) end

local function valid(path)
  local source = r.PCM_Source_CreateFromFile(path)
  if not source then return false end
  local duration = r.GetMediaSourceLength(source)
  r.PCM_Source_Destroy(source)
  return math.abs(duration - length) < 0.002
end
-- Render the edited item without the track or master FX, then restore the project preset.
local function render()
  local numbers = {SETTINGS=32, BOUNDSFLAG=1, CHANNELS=2, SRATE=44100, TAILFLAG=0, ADDTOPROJ=0, NORMALIZE=0}
  local strings = {FILE=dir, PATTERN="mix", FORMAT="ZXZhdxgAAQ==", FORMAT2=""}
  local function swap()
    for key, value in pairs(numbers) do
      local field = "RENDER_" .. key
      numbers[key] = r.GetSetProjectInfo(project, field, 0, false)
      r.GetSetProjectInfo(project, field, value, true)
    end
    for key, value in pairs(strings) do
      local field = "RENDER_" .. key
      local _, old = r.GetSetProjectInfo_String(project, field, "", false)
      strings[key] = old
      r.GetSetProjectInfo_String(project, field, value, true)
    end
  end
  swap()
  local ok, err = pcall(r.Main_OnCommand, 42230, 0)
  swap()
  if not ok then message(err) return false end

  return valid(dir .. "/mix.wav")
end

local function import()
  local index = r.GetMediaTrackInfo_Value(parent, "IP_TRACKNUMBER")
  local depth = r.GetMediaTrackInfo_Value(parent, "I_FOLDERDEPTH")
  -- A new folder must also close any ancestors previously closed by the source.
  -- Existing folders keep their children after the new stems.
  for i, stem in ipairs(stems) do
    r.InsertTrackAtIndex(index, false)
    local track = r.GetTrack(project, index)
    index = index + 1
    r.GetSetMediaTrackInfo_String(track, "P_NAME", label(stem), true)
    r.SetMediaTrackInfo_Value(track, "B_MUTE", playStems and 0 or 1)
    r.SetMediaTrackInfo_Value(track, "I_FOLDERDEPTH", i == #stems and depth - 1 or 0)
    local clip = r.AddMediaItemToTrack(track)
    local source = assert(r.PCM_Source_CreateFromFile(dir .. "/" .. stem .. ".wav"))
    assert(r.SetMediaItemTake_Source(r.AddTakeToMediaItem(clip), source))
    r.SetMediaItemInfo_Value(clip, "D_POSITION", position)
    r.SetMediaItemInfo_Value(clip, "D_LENGTH", length)
  end
  r.SetMediaTrackInfo_Value(parent, "I_FOLDERDEPTH", 1)
  if playStems then r.SetMediaItemInfo_Value(item, "B_MUTE", 1) end
end

local started, nextCheck
local function poll()
  local now = r.time_precise()
  if now < nextCheck then return r.defer(poll) end
  nextCheck = now + 0.5
  local status = io.open(dir .. "/status")
  if not status then
    if now - started > 30 and not r.file_exists(dir .. "/separation.log") then
      return message("Could not start Demucs in " .. dir)
    end
    return r.defer(poll)
  end
  local result = status:read("*l")
  status:close()
  if not result then return r.defer(poll) end
  if result ~= "done" then return message("Separation failed. See " .. dir .. "/separation.log") end
  for _, stem in ipairs(stems) do
    if not valid(dir .. "/" .. stem .. ".wav") then return message("Incomplete stems in " .. dir) end
  end
  if not unchanged() then
    return message("Project or item changed. Import stems manually from " .. dir)
  end
  r.Undo_BeginBlock2(project)
  r.PreventUIRefresh(1)
  local success, reason = pcall(import)
  r.PreventUIRefresh(-1)
  r.Undo_EndBlock2(project, "Import separated stems", -1)
  r.TrackList_AdjustWindows(false)
  r.UpdateArrange()
  if not success then message("Undo the partial import. " .. reason .. "\n" .. dir) end
end

local function start()
  if not unchanged() or r.CountSelectedMediaItems(project) ~= 1 or not r.IsMediaItemSelected(item) then
    return message("Item or selection changed. Select the item and try again.")
  end
  for _, stem in ipairs(options) do
    if enabled[stem] then stems[#stems + 1] = stem end
  end
  -- REAPER supplies its default recording directory for unsaved projects.
  local name = r.GetTakeName(take):gsub("%.[^.]+$", ""):gsub('[%c/"]', "_"):sub(1, 100)
  dir = r.GetProjectPathEx(project) .. "/Stems/" .. name .. " " .. r.genGuid()
  if dir:find('[%c"]') then return message("Unsupported project path. Check for quotes or line breaks.") end
  r.RecursiveCreateDirectory(dir, 0)

  if not render() then return message("Item render cancelled or incomplete.") end
  started, nextCheck = r.time_precise(), 0
  r.ExecProcess(worker .. ' "' .. dir .. '"', -1)
  r.defer(poll)
end

local ctx = r.ImGui_CreateContext("Stem separation")
local function menu()
  local visible, open = r.ImGui_Begin(ctx, "Stem separation", true, r.ImGui_WindowFlags_AlwaysAutoResize())
  local run = false
  if visible then
    r.ImGui_Text(ctx, "Import under " .. trackName)
    local count = 0
    for i, stem in ipairs(options) do
      if i % 2 == 0 then r.ImGui_SameLine(ctx, 135) end
      local _, checked = r.ImGui_Checkbox(ctx, label(stem), enabled[stem])
      enabled[stem] = checked
      if checked then count = count + 1 end
    end
    r.ImGui_Separator(ctx)
    local _, checked = r.ImGui_Checkbox(ctx, "Play stems and mute the source item", playStems)
    playStems = checked
    r.ImGui_TextDisabled(ctx, "Demucs renders all six stems to disk.")
    r.ImGui_BeginDisabled(ctx, count == 0)
    run = r.ImGui_Button(ctx, "Separate")
    r.ImGui_EndDisabled(ctx)
    r.ImGui_SameLine(ctx)
    if r.ImGui_Button(ctx, "Cancel") or r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_Escape()) then open = false end
    r.ImGui_End(ctx)
  end
  if run then r.defer(start) elseif open then r.defer(menu) end
end
r.defer(menu)
