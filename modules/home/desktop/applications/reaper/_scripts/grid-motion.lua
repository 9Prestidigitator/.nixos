local r = reaper
local left = direction == "left"
local cursor = r.GetCursorPosition()

-- Ask REAPER for actual grid boundaries, including swing and triplets.
-- Moving the edit cursor temporarily must not seek during playback.
local function adjacent(position, backwards)
  r.SetEditCurPos(position, false, false)
  r.Main_OnCommand(backwards and 40646 or 40647, 0)
  local result = r.GetCursorPosition()
  r.SetEditCurPos(cursor, false, false)
  return result
end

if mode == "expand" then
  local a, b = r.GetSet_LoopTimeRange(false, false, 0, 0, false)
  if a == b then
    a = (r.GetPlayState() & 1) ~= 0 and r.GetPlayPosition() or cursor
    b = a
  end
  if left then a = adjacent(a, true) else b = adjacent(b, false) end
  r.GetSet_LoopTimeRange(true, false, a, b, false)
else
  local edge = adjacent(cursor, left)
  if edge == cursor then return end
  local other = adjacent(edge, not left)
  local mid = r.TimeMap2_QNToTime(0, (r.TimeMap2_timeToQN(0, edge) + r.TimeMap2_timeToQN(0, other)) / 2)
  local ahead = left and mid < cursor - 1e-8 or not left and mid > cursor + 1e-8
  r.SetEditCurPos(ahead and mid or edge, true, true)
end
