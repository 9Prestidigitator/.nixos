local function fitTracks(tracks)
  local id = r.NamedCommandLookup("_SWS_VZOOMFIT")
  if id == 0 then return end
  local wanted, selected, locked = {}, {}, {}
  for _, track in ipairs(tracks) do
    if r.IsTrackVisible(track, false) then wanted[track] = true end
  end
  if not next(wanted) then return end

  -- SWS uses track selection as input and can override locked heights.
  r.PreventUIRefresh(1)
  for i = 0, r.CountTracks(0) - 1 do
    local track = r.GetTrack(0, i)
    if r.GetMediaTrackInfo_Value(track, "B_HEIGHTLOCK") ~= 0 then
      locked[track] = r.GetMediaTrackInfo_Value(track, "I_HEIGHTOVERRIDE")
    end
    selected[track] = r.IsTrackSelected(track)
    r.SetTrackSelected(track, wanted[track] or false)
  end
  r.Main_OnCommand(id, 0)
  for track, state in pairs(selected) do r.SetTrackSelected(track, state) end
  for track, height in pairs(locked) do
    r.SetMediaTrackInfo_Value(track, "I_HEIGHTOVERRIDE", height)
    r.SetMediaTrackInfo_Value(track, "B_HEIGHTLOCK", 1)
  end
  r.TrackList_AdjustWindows(false)
  r.PreventUIRefresh(-1)
  r.UpdateArrange()
end

local function fitTime(a, b)
  if not a or not b or b <= a then return end
  local margin = (b - a) * 0.02
  r.GetSet_ArrangeView2(0, true, 0, 0, math.max(0, a - margin), b + margin)
end

local function fitView(entry, count, counted)
  local motion = entry.motion
  if motion == "project" then
    fitTime(0, r.GetProjectLength(0))
    return fitTracks(objectTracks(entry))
  elseif motion == "selectedTracks" then
    return fitTracks(objectTracks(entry))
  elseif motion == "trackUp" or motion == "trackDown" or motion == "trackFirst" or motion == "trackLast" then
    local track = activeTrack()
    if not track then return end
    local here = r.GetMediaTrackInfo_Value(track, "IP_TRACKNUMBER") - 1
    local there = trackDestination(here, motion, count, counted)
    local tracks = {}
    for i = math.min(here, there), math.max(here, there) do tracks[#tracks + 1] = r.GetTrack(0, i) end
    return fitTracks(tracks)
  elseif motion == "selectedItems" then
    local a, b = math.huge, -math.huge
    for i = 0, r.CountSelectedMediaItems(0) - 1 do
      local item = r.GetSelectedMediaItem(0, i)
      local start = r.GetMediaItemInfo_Value(item, "D_POSITION")
      a = math.min(a, start)
      b = math.max(b, start + r.GetMediaItemInfo_Value(item, "D_LENGTH"))
    end
    return fitTime(a, b)
  end

  if not entry.around and timelineUnit[motion] then
    return fitTime(boundaries({}, motion, r.GetCursorPosition(), count))
  end
  local target = resolve(entry, count, nil, true)
  if not target then return end
  fitTime(target.a, target.b)
  if motion == "track" or motion == "folder" then fitTracks(target.tracks) end
end
