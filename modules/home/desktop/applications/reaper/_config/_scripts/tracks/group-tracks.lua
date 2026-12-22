local r = reaper
local count = r.CountSelectedTracks(0)
if count == 0 then return end

local first = r.GetMediaTrackInfo_Value(r.GetSelectedTrack(0, 0), "IP_TRACKNUMBER") - 1
local red, green, blue = 0, 0, 0
for i = 0, count - 1 do
  local track = r.GetSelectedTrack(0, i)
  local color = r.GetTrackColor(track)
  if color == 0 then
    local odd = r.GetMediaTrackInfo_Value(track, "IP_TRACKNUMBER") % 2 == 1
    color = r.GetThemeColor(odd and "col_tr1_bg" or "col_tr2_bg", 0)
  end
  local cr, cg, cb = r.ColorFromNative(color)
  red, green, blue = red + cr, green + cg, blue + cb
end

local function average(sum) return math.floor(sum / count + 0.5) end
local color = r.ColorToNative(average(red), average(green), average(blue))

r.Undo_BeginBlock2(0)
r.PreventUIRefresh(1)
r.InsertTrackAtIndex(first, false)
local parent = r.GetTrack(0, first)
-- REAPER moves selected subtrees in order and maintains existing folder closures.
if r.ReorderSelectedTracks(first + 1, 1) then
  r.SetTrackColor(parent, color | 0x1000000)
  r.SetMediaTrackInfo_Value(parent, "I_HEIGHTOVERRIDE", 1) -- Clamped to the theme minimum.
  r.SetMediaTrackInfo_Value(parent, "B_HEIGHTLOCK", 1)
else
  r.DeleteTrack(parent)
end
r.PreventUIRefresh(-1)
r.TrackList_AdjustWindows(false)
r.UpdateArrange()
r.Undo_EndBlock2(0, "Group selected tracks", -1)
