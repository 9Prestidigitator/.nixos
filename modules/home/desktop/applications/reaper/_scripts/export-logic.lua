-- Print full-length track stems in one pass, then package them locally.
local r = reaper
local title = "Export Logic Pro project"
local project, file = r.EnumProjects(-1, "")
local length = r.GetProjectLength(project)
local function notify(text) r.ShowMessageBox(text, title, 0) end
if file == "" then return notify("Save the project before exporting.") end
if r.GetPlayState() & 4 ~= 0 then return notify("Stop recording before exporting.") end
if length <= 0 then return notify("The project is empty.") end

local folder, name = file:match("^(.*)/([^/]+)$")
local dest = folder .. "/Logic/" .. name:gsub("%.[^.]+$", "") .. os.date(" %Y-%m-%d %H-%M-%S.logicx")
local work = folder .. "/Logic/.render-" .. r.genGuid()
local tracks, selected = {}, {}
for i = 0, r.CountTracks(project) - 1 do
  local track = r.GetTrack(project, i)
  selected[track] = r.IsTrackSelected(track)
  if r.CountTrackMediaItems(track) > 0 then
    local _, label = r.GetTrackName(track)
    tracks[#tracks + 1] = {track=track, number=i+1, label=label}
  end
end
if #tracks == 0 then return notify("No tracks with media items.") end
if r.ShowMessageBox(("Export %d rendered stereo tracks to\n%s?\n\nFX and instruments are printed to audio. Routing and editable plugins won't transfer."):format(#tracks, dest), title, 4) ~= 6 then return end

local function writeManifest()
  r.RecursiveCreateDirectory(work, 0)
  local out = assert(io.open(work .. "/project.tsv", "w"))
  local function clean(s) return (s:gsub("[\t\r\n]", " ")) end
  local function tick(time) return math.floor(r.TimeMap2_timeToQN(project, time) * 960 + 0.5) end
  out:write(dest, "\n", tostring(length), "\n")
  for _, t in ipairs(tracks) do
    out:write("track\t", t.number, "\t", clean(t.label), "\n")
  end
  local function tempo(time)
    local num, den, bpm = r.TimeMap_GetTimeSigAtTime(project, time)
    out:write("tempo\t", tick(time), "\t", bpm, "\t", num, "\t", den, "\n")
  end
  tempo(0)
  for i = 0, r.CountTempoTimeSigMarkers(project) - 1 do
    local _, time = r.GetTempoTimeSigMarker(project, i)
    if time > 0 then tempo(time) end
  end
  local _, markers, regions = r.CountProjectMarkers(project)
  for i = 0, markers + regions - 1 do
    local _, _, time, _, label = r.EnumProjectMarkers3(project, i)
    if time >= 0 then out:write("marker\t", tick(time), "\t", clean(label), "\n") end
  end
  assert(out:close())
end

local function render()
  local rate = r.GetSetProjectInfo(project, "PROJECT_SRATE", 0, false)
  -- REAPER uses both low bits for selected-track stems without the master.
  local numbers = {SETTINGS=3, BOUNDSFLAG=0, STARTPOS=0, ENDPOS=length, CHANNELS=2,
    SRATE=rate == 44100 and 44100 or 48000, NORMALIZE=0, TAILFLAG=0, ADDTOPROJ=0, DITHER=0}
  local strings = {FILE=work, PATTERN="stem-$tracknumber", FORMAT="ZXZhdxgAAQ==", FORMAT2=""}
  local oldNumbers, oldStrings = {}, {}
  local ok, err = pcall(function()
    for key in pairs(numbers) do
      oldNumbers[key] = r.GetSetProjectInfo(project, "RENDER_" .. key, 0, false)
    end
    for key in pairs(strings) do
      oldStrings[key] = select(2, r.GetSetProjectInfo_String(project, "RENDER_" .. key, "", false))
    end
    for track in pairs(selected) do r.SetTrackSelected(track, false) end
    for _, t in ipairs(tracks) do r.SetTrackSelected(t.track, true) end
    for key, value in pairs(numbers) do r.GetSetProjectInfo(project, "RENDER_" .. key, value, true) end
    for key, value in pairs(strings) do r.GetSetProjectInfo_String(project, "RENDER_" .. key, value, true) end
    r.Main_OnCommand(42230, 0)
  end)
  for key, value in pairs(oldNumbers) do r.GetSetProjectInfo(project, "RENDER_" .. key, value, true) end
  for key, value in pairs(oldStrings) do r.GetSetProjectInfo_String(project, "RENDER_" .. key, value, true) end
  for track, state in pairs(selected) do r.SetTrackSelected(track, state) end
  if not ok then error(err, 0) end
end

local function export()
  assert(not work:find('["\r\n]') and not dest:find("[\r\n]"), "Unsupported project path.")
  writeManifest()
  render()
  local result = r.ExecProcess(writer .. ' "' .. work .. '"', 0)
  local code, message = result:match("^(-?%d+)\n(.*)")
  assert(code == "0", message or result)
  notify("Created " .. dest)
end

local ok, err = pcall(export)
if not ok then notify(tostring(err) .. "\nExport workspace: " .. work) end
