-- Query grid lines without moving the transport or auditioning intermediate steps.
local function gridStep(position, left, count, fine)
  local nextLine = left and r.BR_GetPrevGridDivision or r.BR_GetNextGridDivision
  local opposite = left and r.BR_GetNextGridDivision or r.BR_GetPrevGridDivision
  for _ = 1, count do
    local target = nextLine(position)
    if math.abs(target - position) < epsilon then break end
    if fine then
      local other = opposite(target)
      local middle = r.TimeMap2_QNToTime(0, (r.TimeMap2_timeToQN(0, target) + r.TimeMap2_timeToQN(0, other)) / 2)
      if (left and middle < position - epsilon) or (not left and middle > position + epsilon) then
        target = middle
      end
    end
    position = target
  end
  return position
end
