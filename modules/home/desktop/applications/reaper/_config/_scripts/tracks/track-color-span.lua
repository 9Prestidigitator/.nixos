local r = reaper
local count = r.CountSelectedTracks(0)
if count < 2 then return end

local top = r.GetSelectedTrack(0, 0)
local bottom = r.GetSelectedTrack(0, count - 1)
local first = math.floor(r.GetMediaTrackInfo_Value(top, "IP_TRACKNUMBER")) - 1
local last = math.floor(r.GetMediaTrackInfo_Value(bottom, "IP_TRACKNUMBER")) - 1
if last - first < 2 then return end

local function rgb(track)
  local color = r.GetTrackColor(track)
  if color == 0 then
    local odd = r.GetMediaTrackInfo_Value(track, "IP_TRACKNUMBER") % 2 == 1
    color = r.GetThemeColor(odd and "col_tr1_bg" or "col_tr2_bg", 0)
  end
  return {r.ColorFromNative(color)}
end

local a, b = rgb(top), rgb(bottom)
r.Undo_BeginBlock2(0)
r.PreventUIRefresh(1)
for index = first + 1, last - 1 do
  local t = (index - first) / (last - first)
  local function blend(channel)
    return math.floor(a[channel] + (b[channel] - a[channel]) * t + 0.5)
  end
  local color = r.ColorToNative(blend(1), blend(2), blend(3))
  r.SetTrackColor(r.GetTrack(0, index), color | 0x1000000)
end
r.PreventUIRefresh(-1)
r.UpdateArrange()
r.Undo_EndBlock2(0, "Gradient between selected track colors", 1)
