local r = reaper
local track = r.GetLastTouchedTrack()
if not track or not r.IsTrackSelected(track) then track = r.GetSelectedTrack(0, 0) end
if not track then return end

local cursor = r.GetCursorPosition()
local previous = motion == "previous" or motion == "previous_end"
local target
for i = 0, r.CountTrackMediaItems(track) - 1 do
  local item = r.GetTrackMediaItem(track, i)
  local edge = r.GetMediaItemInfo_Value(item, "D_POSITION")
  if motion == "ending" or motion == "previous_end" then edge = edge + r.GetMediaItemInfo_Value(item, "D_LENGTH") end

  -- Strict comparisons let repeated presses advance even at a shared edge.
  if previous and edge < cursor - 1e-8 then
    target = math.max(target or edge, edge)
  elseif not previous and edge > cursor + 1e-8 then
    target = math.min(target or edge, edge)
  end
end
if target then r.SetEditCurPos(target, true, true) end
