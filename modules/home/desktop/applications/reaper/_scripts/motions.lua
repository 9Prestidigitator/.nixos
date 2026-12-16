-- The editor files are combined into a single Lua module by actions.nix.
local r = reaper
local epsilon = 1e-8

local function trackDestination(current, motion, count, counted)
  local last = r.CountTracks(0) - 1
  if motion == "trackUp" then return math.max(0, current - count) end
  if motion == "trackDown" then return math.min(last, current + count) end
  if motion == "trackLast" and not counted then return last end
  return math.min(last, count - 1)
end

local function activeTrack()
  local track = r.GetLastTouchedTrack()
  if not track or not r.IsTrackSelected(track) or track == r.GetMasterTrack(0) then
    track = r.GetSelectedTrack(0, 0)
  end
  return track
end

local timelineUnit = {grid = true, beat = true, measure = true, region = true, range = true, loop = true}

local function adjacent(position, command, count)
  local cursor = r.GetCursorPosition()
  local result = position
  r.SetEditCurPos(position, false, false)
  for _ = 1, count do
    r.Main_OnCommand(command, 0)
    local nextPos = r.GetCursorPosition()
    if math.abs(nextPos - result) < epsilon then break end
    result = nextPos
  end
  r.SetEditCurPos(cursor, false, false)
  return result
end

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

local steps = {left = 40646, right = 40647, prevMeasure = 40840, nextMeasure = 40839}
local function boundaries(tracks, motion, cursor, count)
  if steps[motion] then return cursor, adjacent(cursor, steps[motion], count) end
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
    local right = adjacent(cursor, steps.right, 1)
    return adjacent(right, steps.left, 1), adjacent(right, steps.right, count - 1)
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
