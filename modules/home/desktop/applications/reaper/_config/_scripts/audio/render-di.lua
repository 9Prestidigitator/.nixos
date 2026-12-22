local r = reaper
local project, filename = r.EnumProjects(-1, "")
local title = "Render selected DIs"
local function notify(text) r.ShowMessageBox(text, title, 0) end
if filename == "" then return notify("Save your project before exporting DIs.") end
if r.GetPlayState() & 4 ~= 0 then return notify("Stop recording before exporting DIs.") end

local root = r.GetProjectPathEx(project) .. "/DI"
local startTime, endTime = r.GetSet_LoopTimeRange(false, false, 0, 0, false)
local jobs, existing = {}, {}

local function name(track)
  local _, text = r.GetTrackName(track)
  text = text:gsub('[%c/\\:*?"<>|]', "_"):gsub("^%s+", ""):gsub("[%.%s]+$", "")
  return text ~= "" and text or "Track " .. math.floor(r.GetMediaTrackInfo_Value(track, "IP_TRACKNUMBER"))
end

-- Copy only the item data and lane layout. No track FX, envelopes, receives,
-- faders or parent processing enter the scratch project. Strip take FX too.
local function dryTrack(track)
  local ok, chunk = r.GetTrackStateChunk(track, "", false)
  assert(ok, "Could not read track " .. name(track))
  local lines, depth, item, skip = {"<TRACK", "VOLPAN 1 0 1 -1 1", "MAINSEND 1 0"}, 0
  for line in chunk:gmatch("[^\r\n]+") do
    if line:sub(1, 1) == "<" then
      depth = depth + 1
      if depth == 2 and line:match("^<ITEM") then item = true end
      if item and not skip and line:match("^<TAKEFX") then skip = depth end
    end
    if (item and not skip) or (depth == 1 and (line:match("^FIXEDLANES ") or line:match("^LANE") or line:match("^FREEMODE "))) then
      lines[#lines + 1] = line
    end
    if line == ">" then
      if depth == 2 then item = false end
      if depth == skip then skip = nil end
      depth = depth - 1
    end
  end
  assert(depth == 0, "Incomplete track data for " .. name(track))
  return table.concat(lines, "\n") .. "\n>\n"
end

local function plan(track)
  local channels, last = 1, 0
  for i = 0, r.CountTrackMediaItems(track) - 1 do
    local item = r.GetTrackMediaItem(track, i)
    local take = r.GetActiveTake(item)
    if take and not r.TakeIsMIDI(take) then
      local source = r.GetMediaItemTake_Source(take)
      local mode = r.GetMediaItemTakeInfo_Value(take, "I_CHANMODE")
      if r.GetMediaSourceNumChannels(source) > 1 and (mode < 2 or mode >= 67) then channels = 2 end
      last = math.max(last, r.GetMediaItemInfo_Value(item, "D_POSITION") + r.GetMediaItemInfo_Value(item, "D_LENGTH"))
    end
  end
  if last <= 0 then return end
  local folder, parent = "", r.GetParentTrack(track)
  while parent do
    folder = "/" .. name(parent) .. folder
    parent = r.GetParentTrack(parent)
  end
  local dir = root .. folder
  local number = math.floor(r.GetMediaTrackInfo_Value(track, "IP_TRACKNUMBER"))
  local path = dir .. "/" .. number .. "-" .. name(track) .. "-DI.wav"
  if r.file_exists(path) then existing[#existing + 1] = path end
  local from, to = 0, last
  if endTime > startTime then from, to = startTime, endTime end
  jobs[#jobs + 1] = {dir=dir, path=path, from=from, to=to, channels=channels, chunk=dryTrack(track)}
end

local function render(job, tmp, rate)
  r.InsertTrackAtIndex(0, false)
  local track = r.GetTrack(tmp, 0)
  assert(r.SetTrackStateChunk(track, job.chunk, false), "Could not copy " .. job.path)
  assert(r.CountTrackMediaItems(track) > 0, "Missing media for " .. job.path)
  r.RecursiveCreateDirectory(job.dir, 0)
  local token = "DI-" .. r.genGuid():gsub("[{}]", "")
  local staging = job.dir .. "/" .. token .. ".wav"
  local settings = {
    SETTINGS=0, BOUNDSFLAG=0, STARTPOS=job.from, ENDPOS=job.to, CHANNELS=job.channels,
    TAILFLAG=0, NORMALIZE=0, ADDTOPROJ=0, DITHER=0, SRATE=rate,
  }
  for key, value in pairs(settings) do
    r.GetSetProjectInfo(tmp, "RENDER_" .. key, value, true)
  end
  for key, value in pairs({FILE=job.dir, PATTERN=token, FORMAT="evaw", FORMAT2=""}) do
    r.GetSetProjectInfo_String(tmp, "RENDER_" .. key, value, true)
  end
  r.Main_OnCommand(42230, 0) -- Render and close the render dialog.
  r.DeleteTrack(track)
  local source = r.PCM_Source_CreateFromFile(staging)
  assert(source, "Render cancelled or failed for " .. job.path)
  local valid = r.GetMediaSourceNumChannels(source) == job.channels and
    math.abs(r.GetMediaSourceLength(source) - (job.to - job.from)) < 2 / r.GetMediaSourceSampleRate(source)
  r.PCM_Source_Destroy(source)
  if not valid then
    os.remove(staging)
    error("Incomplete render for " .. job.path)
  end
  -- Replace only a completed WAV, atomically on the same filesystem.
  local renamed, reason = os.rename(staging, job.path)
  if not renamed then
    os.remove(staging)
    error(reason)
  end
end

-- Reset only our unsaved scratch tab. Saving it would put a dead path into
-- REAPER's recent projects and change the default project-save directory.
local function closeScratch(tmp)
  local active, path = r.EnumProjects(-1, "")
  if active ~= tmp or active == project or path ~= "" then return end
  local blank = os.tmpname()
  local file = assert(io.open(blank, "w"))
  assert(file:write('<REAPER_PROJECT 0.1 "7.0" 0\n>\n'))
  assert(file:close())
  r.Main_openProject("noprompt:template:" .. blank)
  os.remove(blank)
  if r.EnumProjects(-1) == tmp then r.Main_OnCommand(40860, 0) end
end

local function run()
  for i = 0, r.CountSelectedTracks(project) - 1 do plan(r.GetSelectedTrack(project, i)) end
  if #jobs == 0 then return notify("Select tracks containing audio items.") end
  if #existing > 0 and r.ShowMessageBox("Replace these existing DIs?\n\n" .. table.concat(existing, "\n"), title, 4) ~= 6 then return end

  local rate = r.GetSetProjectInfo(project, "PROJECT_SRATE", 0, false)
  if r.GetSetProjectInfo(project, "PROJECT_SRATE_USE", 0, false) == 0 then rate = 0 end
  local tempo = r.GetTrackEnvelopeByName(r.GetMasterTrack(project), "Tempo map")
  local _, map
  if tempo then _, map = r.GetEnvelopeStateChunk(tempo, "", false) end
  local bpm = r.Master_GetTempo()
  local previous = {}
  local index = 0
  while r.EnumProjects(index) do
    previous[r.EnumProjects(index)] = true
    index = index + 1
  end
  r.Main_OnCommand(41929, 0) -- Empty tab, ignoring the default project template.
  local tmp = r.EnumProjects(-1)
  assert(tmp and not previous[tmp] and r.CountTracks(tmp) == 0, "Could not create scratch tab.")
  local ok, err = pcall(function()
    r.SetCurrentBPM(tmp, bpm, false)
    local env = r.GetTrackEnvelopeByName(r.GetMasterTrack(tmp), "Tempo map")
    if env and map then r.SetEnvelopeStateChunk(env, map, false) end
    for _, job in ipairs(jobs) do
      render(job, tmp, rate)
    end
  end)
  local closed, reason = pcall(closeScratch, tmp)
  r.SelectProjectInstance(project)
  if not ok then error(err, 0) end
  if not closed then error(reason, 0) end
end

local ok, err = pcall(run)
if not ok then notify(err) end
