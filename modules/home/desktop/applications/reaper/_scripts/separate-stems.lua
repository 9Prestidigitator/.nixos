local r = reaper
local function message(text) r.ShowMessageBox(text, "Stem separation", 0) end
local project, file = r.EnumProjects(-1)
if file == "" then return message("Save the project first.") end
if r.GetPlayState() & 4 ~= 0 then return message("Stop recording first.") end
local item = r.GetSelectedMediaItem(project, 0)
local take = item and r.GetActiveTake(item)
if r.CountSelectedMediaItems(project) ~= 1 or not take or r.TakeIsMIDI(take) then
  return message("Select one audio item.")
end

local position = r.GetMediaItemInfo_Value(item, "D_POSITION")
local length = r.GetMediaItemInfo_Value(item, "D_LENGTH")
local name = r.GetTakeName(take):gsub("%.[^.]+$", ""):gsub('[%c/"]', "_"):sub(1, 100)
local dir = r.GetProjectPathEx(project) .. "/Stems/" .. name .. " " .. r.genGuid()
if dir:find('[%c"]') then return message("Unsupported project path. Check for quotes or line breaks.") end
r.RecursiveCreateDirectory(dir, 0)

-- Render the edited item without the track or master FX, then restore the project preset.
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
if not ok then return message(err) end

local function valid(path)
  local source = r.PCM_Source_CreateFromFile(path)
  if not source then return false end
  local duration = r.GetMediaSourceLength(source)
  r.PCM_Source_Destroy(source)
  return math.abs(duration - length) < 0.002
end
if not valid(dir .. "/mix.wav") then return message("Item render cancelled or incomplete.") end

local stems = {"vocals", "drums", "bass", "guitar", "piano", "other"}
local function appendTrack(label)
  local index = r.CountTracks(project)
  r.InsertTrackAtIndex(index, false)
  local track = r.GetTrack(project, index)
  r.GetSetMediaTrackInfo_String(track, "P_NAME", label, true)
  return track
end

local function import()
  local folder = appendTrack(name .. " stems")
  r.SetMediaTrackInfo_Value(folder, "B_MUTE", 1)
  r.SetMediaTrackInfo_Value(folder, "I_FOLDERDEPTH", 1)
  for i, stem in ipairs(stems) do
    local track = appendTrack(stem)
    if i == #stems then r.SetMediaTrackInfo_Value(track, "I_FOLDERDEPTH", -1) end
    local clip = r.AddMediaItemToTrack(track)
    local source = assert(r.PCM_Source_CreateFromFile(dir .. "/" .. stem .. ".wav"))
    assert(r.SetMediaItemTake_Source(r.AddTakeToMediaItem(clip), source))
    r.SetMediaItemInfo_Value(clip, "D_POSITION", position)
    r.SetMediaItemInfo_Value(clip, "D_LENGTH", length)
  end
end

local started, nextCheck = r.time_precise(), 0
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
  if r.EnumProjects(-1) ~= project or not r.ValidatePtr2(project, item, "MediaItem*")
      or r.GetActiveTake(item) ~= take or r.GetMediaItemInfo_Value(item, "D_POSITION") ~= position
      or r.GetMediaItemInfo_Value(item, "D_LENGTH") ~= length or r.GetPlayState() & 4 ~= 0 then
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

r.ExecProcess(worker .. ' "' .. dir .. '"', -1)
r.defer(poll)
