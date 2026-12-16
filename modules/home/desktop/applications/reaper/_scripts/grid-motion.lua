local r = reaper
local left = direction == "left"
local fine = mode == "fine" or mode == "expand_fine"
local selecting = mode ~= "fine"
local cursor = r.GetCursorPosition()
local pos = (r.GetPlayState() & 1) ~= 0 and r.GetPlayPosition() or cursor
local a, b = r.GetSet_LoopTimeRange(false, false, 0, 0, false)
local epsilon = 1e-8

-- Use REAPER's grid actions so swing, triplets and changing tempos are respected.
local function adjacent(position, backwards)
  r.SetEditCurPos(position, false, false)
  r.Main_OnCommand(backwards and 40646 or 40647, 0)
  local result = r.GetCursorPosition()
  r.SetEditCurPos(cursor, false, false)
  return result
end

local target = adjacent(pos, left)
if math.abs(target - pos) < epsilon then return end
if fine then
  local other = adjacent(target, not left)
  local middle = r.TimeMap2_QNToTime(0, (r.TimeMap2_timeToQN(0, target) + r.TimeMap2_timeToQN(0, other)) / 2)
  if (left and middle < pos - epsilon) or (not left and middle > pos + epsilon) then
    target = middle
  end
end

if selecting then
  -- Keep the opposite edge anchored when reversing direction.
  local anchor = pos
  if math.abs(pos - a) < epsilon then anchor = b
  elseif math.abs(pos - b) < epsilon then anchor = a end
  r.GetSet_LoopTimeRange(true, false, math.min(anchor, target), math.max(anchor, target), false)
end
r.SetEditCurPos(target, true, true)
