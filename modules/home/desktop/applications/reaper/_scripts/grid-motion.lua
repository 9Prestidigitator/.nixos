local left = direction == "left"
local fine = mode == "fine" or mode == "expand_fine"
local selecting = mode ~= "fine"
local cursor = r.GetCursorPosition()
local pos = (r.GetPlayState() & 1) ~= 0 and r.GetPlayPosition() or cursor
local a, b = r.GetSet_LoopTimeRange(false, false, 0, 0, false)
local target = adjacent(pos, left and 40646 or 40647, 1, fine)
if math.abs(target - pos) < epsilon then return end

if selecting then
  -- Keep the opposite edge anchored when reversing direction.
  local anchor = pos
  if math.abs(pos - a) < epsilon then anchor = b
  elseif math.abs(pos - b) < epsilon then anchor = a end
  r.GetSet_LoopTimeRange(true, false, math.min(anchor, target), math.max(anchor, target), false)
end
r.SetEditCurPos(target, true, true)
