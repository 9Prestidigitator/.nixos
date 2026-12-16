local timelineUnit = {grid = true, beat = true, measure = true, region = true, range = true, loop = true}

-- Find the nth distinct edge, including coincident edges on multiple tracks only once.
local function itemEdge(tracks, motion, cursor, count)
  local edges = {}
  for _, track in ipairs(tracks) do
    local finish
    for _, clip in ipairs(track) do
      if motion ~= "nextGroup" or not finish or clip.a > finish + epsilon then
        local edge = (motion == "ending" or motion == "last") and clip.b or clip.a
        edges[#edges + 1] = edge
      end
      finish = math.max(finish or clip.b, clip.b)
    end
  end
  table.sort(edges)
  if motion == "first" then return edges[1] end
  if motion == "last" then return edges[#edges] end
  local backwards = motion == "previous"
  local target
  for i = 1, #edges do
    local edge = edges[backwards and #edges + 1 - i or i]
    local origin = target or cursor
    if (backwards and edge < origin - epsilon) or (not backwards and edge > origin + epsilon) then
      target, count = edge, count - 1
      if count == 0 then break end
    end
  end
  return target
end

local steps = {fineLeft = true, fineRight = true, left = true, right = true, prevMeasure = 40840, nextMeasure = 40839}
local function boundaries(tracks, motion, cursor, count)
  if steps[motion] == true then
    local left = motion == "left" or motion == "fineLeft"
    return cursor, gridStep(cursor, left, count, motion == "fineLeft" or motion == "fineRight")
  elseif steps[motion] then
    -- REAPER's measure actions explicitly move the edit cursor without seeking.
    local saved = r.GetCursorPosition()
    r.SetEditCurPos(cursor, false, false)
    for _ = 1, count do r.Main_OnCommand(steps[motion], 0) end
    local target = r.GetCursorPosition()
    r.SetEditCurPos(saved, false, false)
    return cursor, target
  end
  if motion == "loop" or motion == "range" or motion == "rangeStart" or motion == "rangeEnd" then
    local a, b = r.GetSet_LoopTimeRange(false, motion == "loop", 0, 0, false)
    if b <= a then return end
    if motion == "loop" or motion == "range" then return a, b end
    return cursor, motion == "rangeStart" and a or b
  end
  if motion == "measure" then
    local _, index = r.TimeMap2_timeToBeats(0, cursor)
    return r.TimeMap_GetMeasureInfo(0, index), r.TimeMap_GetMeasureInfo(0, index + count)
  end
  if motion == "beat" then
    local _, _, _, beat = r.TimeMap2_timeToBeats(0, cursor)
    local first = math.floor(beat + epsilon)
    return r.TimeMap2_beatsToTime(0, first), r.TimeMap2_beatsToTime(0, first + count)
  end
  if motion == "grid" then
    local right = gridStep(cursor, false, 1)
    return gridStep(right, true, 1), gridStep(right, false, count - 1)
  end
  if motion == "region" then
    local _, index = r.GetLastMarkerAndCurRegion(0, cursor)
    if index < 0 then return end
    local _, _, a, b = r.EnumProjectMarkers3(0, index)
    local total = r.CountProjectMarkers(0)
    while count > 1 and index + 1 < total do
      index = index + 1
      local _, region, _, last = r.EnumProjectMarkers3(0, index)
      if region then b, count = math.max(b, last), count - 1 end
    end
    return a, b
  end
  return cursor, itemEdge(tracks, motion, cursor, count)
end
