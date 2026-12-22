local function trackClips(track)
  local clips = {}
  for i = 0, r.CountTrackMediaItems(track) - 1 do
    local item = r.GetTrackMediaItem(track, i)
    local a = r.GetMediaItemInfo_Value(item, "D_POSITION")
    clips[#clips + 1] = {item = item, a = a, b = a + r.GetMediaItemInfo_Value(item, "D_LENGTH")}
  end
  return clips
end

local function itemGroups(clips, grouped)
  -- Group on each track independently. An overlap extends a run just like a shared edge.
  local groups = {}
  for i, clip in ipairs(clips) do
    local group = groups[#groups]
    if not grouped or not group or clip.a > group.b + epsilon then
      group = {a = clip.a, b = clip.b, first = i}
      groups[#groups + 1] = group
    end
    group.b, group.last = math.max(group.b, clip.b), i
  end
  return groups
end

-- Find the nth distinct edge, including coincident edges on multiple tracks only once.
local function itemEdge(tracks, motion, cursor, count)
  local edges = {}
  local grouped = motion == "nextGroup" or motion == "previousGroup" or motion == "endingGroup"
  local ending = motion == "ending" or motion == "endingGroup" or motion == "previous_end" or motion == "last"
  for _, clips in ipairs(tracks) do
    for _, clip in ipairs(grouped and itemGroups(clips, true) or clips) do
      edges[#edges + 1] = ending and clip.b or clip.a
    end
  end
  table.sort(edges)
  if motion == "first" then return edges[1] end
  if motion == "last" then return edges[#edges] end
  local backwards = motion == "previous" or motion == "previousGroup" or motion == "previous_end"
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
