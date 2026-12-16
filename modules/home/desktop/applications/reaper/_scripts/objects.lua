local function objectTracks(entry)
  local tracks, seen = {}, {}
  local function add(track)
    if seen[track] or not visibleTrack(track) then return end
    seen[track] = true
    tracks[#tracks + 1] = track
  end
  if entry.motion == "project" then
    for i = 0, r.CountTracks(0) - 1 do add(r.GetTrack(0, i)) end
    return tracks
  end
  for i = 0, r.CountSelectedTracks(0) - 1 do
    local track = r.GetSelectedTrack(0, i)
    local folder = entry.motion == "folder"
    if folder and r.GetMediaTrackInfo_Value(track, "I_FOLDERDEPTH") ~= 1 then
      track = r.GetParentTrack(track)
    end
    if track then
      if not folder or entry.around then add(track) end
      if folder or (entry.motion == "track" and entry.around) then
        local depth = r.GetTrackDepth(track)
        for j = r.GetMediaTrackInfo_Value(track, "IP_TRACKNUMBER"), r.CountTracks(0) - 1 do
          local child = r.GetTrack(0, j)
          if r.GetTrackDepth(child) <= depth then break end
          add(child)
        end
      end
    end
  end
  return tracks
end

local function snapshot(entry, tracks)
  local result = {}
  for _, track in ipairs(tracks or objectTracks(entry)) do
    local clips = {}
    for i = 0, r.CountTrackMediaItems(track) - 1 do
      local item = r.GetTrackMediaItem(track, i)
      local a = r.GetMediaItemInfo_Value(item, "D_POSITION")
      clips[#clips + 1] = {item = item, a = a, b = a + r.GetMediaItemInfo_Value(item, "D_LENGTH")}
    end
    result[#result + 1] = clips
  end
  return result
end

local function include(target, clip)
  if not target.view and r.GetMediaItemInfo_Value(clip.item, "C_LOCK") & 1 ~= 0 then return end
  target.items[#target.items + 1] = clip
  if target.whole then
    target.a = math.min(target.a or clip.a, clip.a)
    target.b = math.max(target.b or clip.b, clip.b)
  end
end

local function itemObject(target, clips, cursor, count, grouped)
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
  for i = #groups, 1, -1 do
    local group = groups[i]
    if group.a <= cursor + epsilon and cursor < group.b - epsilon then
      local last = math.min(i + count - 1, #groups)
      local before = #target.items
      for j = group.first, groups[last].last do include(target, clips[j]) end
      if target.around and groups[last + 1] and #target.items > before then
        target.b = math.max(target.b, groups[last + 1].a)
      end
      return
    end
  end
end

local function resolve(entry, count, position, view)
  local cursor, motion = position or r.GetCursorPosition(), entry.motion
  local scope = objectTracks(entry)
  local tracks = snapshot(entry, scope)
  local target = {items = {}, around = entry.around, whole = true, view = view, tracks = scope}
  local item = motion == "item" or motion == "group"
  local all = motion == "track" or motion == "folder" or motion == "project"
  if not item and not all and motion ~= "whole" then
    local a, b = boundaries(tracks, motion, cursor, count)
    if not b or math.abs(a - b) <= epsilon then return end
    target.a, target.b, target.whole = math.min(a, b), math.max(a, b), entry.around
  end
  local left, right = target.a, target.b
  for _, clips in ipairs(tracks) do
    if item then
      itemObject(target, clips, cursor, count, motion == "group")
    else
      for _, clip in ipairs(clips) do
        local hit = all
        if motion == "whole" then
          hit = clip.a <= cursor + epsilon and clip.b > cursor + epsilon
        elseif not all then
          hit = clip.a < right - epsilon and clip.b > left + epsilon
        end
        if hit then include(target, clip) end
      end
    end
  end
  if #target.items > 0 or (view and (all or target.a)) then return target end
end
