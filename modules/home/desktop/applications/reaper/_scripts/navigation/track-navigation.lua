-- Track numbers are absolute. A compact folder represents its entire subtree.
local function visibleParent(track)
  local parent = track and r.GetParentTrack(track)
  while parent do
    if r.GetMediaTrackInfo_Value(parent, "I_FOLDERCOMPACT") > 0 then track = parent end
    parent = r.GetParentTrack(parent)
  end
  return track
end

local function visibleTrack(track)
  return track and r.IsTrackVisible(track, false) and visibleParent(track) == track
end

local function activeTrack()
  local track = r.GetLastTouchedTrack()
  if track and track ~= r.GetMasterTrack(0) and r.IsTrackSelected(track) and visibleTrack(track) then
    return track
  end
  for i = 0, r.CountSelectedTracks(0) - 1 do
    track = r.GetSelectedTrack(0, i)
    if visibleTrack(track) then return track end
  end
end

local function trackIndex(track)
  return r.GetMediaTrackInfo_Value(track, "IP_TRACKNUMBER") - 1
end

local function numberedTrack(index)
  local last = r.CountTracks(0) - 1
  index = math.min(index, last)
  for i = index, 0, -1 do
    local track = visibleParent(r.GetTrack(0, i))
    if r.IsTrackVisible(track, false) then return track end
  end
  for i = index + 1, last do
    local track = r.GetTrack(0, i)
    if visibleTrack(track) then return track end
  end
end

local function trackDestination(current, motion, count, counted)
  local last = r.CountTracks(0) - 1
  if motion == "trackFirst" or motion == "trackLast" or motion == "jumpTrack" then
    local target = numberedTrack(motion ~= "trackFirst" and not counted and last or count - 1)
    return target and trackIndex(target) or current
  end
  local step = (motion == "trackUp" or motion == "skipUp") and -1 or 1
  if motion == "skipUp" or motion == "skipDown" then count = count + 1 end
  if count == 0 then return current end
  for i = current + step, step == 1 and last or 0, step do
    if visibleTrack(r.GetTrack(0, i)) then
      current, count = i, count - 1
      if count == 0 then break end
    end
  end
  return current
end

local function focusTrack(track, extend)
  if not track then return end
  local keep = {}
  if extend then
    for i = 0, r.CountSelectedTracks(0) - 1 do
      local selected = r.GetSelectedTrack(0, i)
      if visibleTrack(selected) then keep[#keep + 1] = selected end
    end
  end
  r.PreventUIRefresh(1)
  r.SetOnlyTrackSelected(track)
  r.Main_OnCommand(40914, 0)
  r.Main_OnCommand(40913, 0)
  for _, selected in ipairs(keep) do r.SetTrackSelected(selected, true) end
  r.PreventUIRefresh(-1)
  r.UpdateArrange()
end
