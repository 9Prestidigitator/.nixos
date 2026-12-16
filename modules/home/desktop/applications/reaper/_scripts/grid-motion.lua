local left = direction == "left"
local fine = mode == "fine" or mode == "expand_fine"
local selecting = mode == "expand" or mode == "expand_fine"
local pos = r.GetCursorPosition()
local a, b = r.GetSet_LoopTimeRange(false, false, 0, 0, false)
local target = gridStep(pos, left, 1, fine)
if math.abs(target - pos) < epsilon then return end

if selecting then
  -- Keep the opposite edge anchored when reversing direction.
  local anchor = pos
  if math.abs(pos - a) < epsilon then anchor = b
  elseif math.abs(pos - b) < epsilon then anchor = a end
  r.GetSet_LoopTimeRange(true, false, math.min(anchor, target), math.max(anchor, target), false)
end
r.SetEditCurPos(target, true, false)
