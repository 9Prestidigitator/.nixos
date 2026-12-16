-- Subdivide the actual neighboring grid lines in musical time, including swing.
local function adjacent(position, command, count, fine)
  local cursor = r.GetCursorPosition()
  local result = position
  r.SetEditCurPos(position, false, false)
  for _ = 1, count do
    r.Main_OnCommand(command, 0)
    local target = r.GetCursorPosition()
    if math.abs(target - result) < epsilon then break end
    if fine then
      local left = command == 40646
      r.Main_OnCommand(left and 40647 or 40646, 0)
      local other = r.GetCursorPosition()
      local middle = r.TimeMap2_QNToTime(0, (r.TimeMap2_timeToQN(0, target) + r.TimeMap2_timeToQN(0, other)) / 2)
      if (left and middle < result - epsilon) or (not left and middle > result + epsilon) then
        target = middle
      end
      r.SetEditCurPos(target, false, false)
    end
    result = target
  end
  r.SetEditCurPos(cursor, false, false)
  return result
end
