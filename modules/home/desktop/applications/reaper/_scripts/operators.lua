local function timeSelection(a, b)
  r.GetSet_LoopTimeRange(true, false, a, b, false)
end

local function yank(target)
  -- REAPER's area-copy action clips the clipboard contents without splitting the source.
  local saved = {}
  for i = 0, r.CountSelectedMediaItems(0) - 1 do saved[#saved + 1] = r.GetSelectedMediaItem(0, i) end
  local a, b = r.GetSet_LoopTimeRange(false, false, 0, 0, false)
  local area = not target.whole or target.around
  r.SelectAllMediaItems(0, false)
  for _, clip in ipairs(target.items) do r.SetMediaItemSelected(clip.item, true) end
  if area then timeSelection(target.a, target.b) end
  r.Main_OnCommand(area and 40060 or 40698, 0)
  if area then timeSelection(a, b) end
  r.SelectAllMediaItems(0, false)
  for _, item in ipairs(saved) do r.SetMediaItemSelected(item, true) end
end

local function edit(operator, target)
  r.SelectAllMediaItems(0, false)
  for _, clip in ipairs(target.items) do
    local item = clip.item
    if not target.whole and clip.b > target.b + epsilon then
      local tail = assert(r.SplitMediaItem(item, target.b), "Could not split the right edge")
      r.SetMediaItemSelected(tail, false)
    end
    if not target.whole and clip.a < target.a - epsilon then
      local middle = assert(r.SplitMediaItem(item, target.a), "Could not split the left edge")
      r.SetMediaItemSelected(item, false)
      item = middle
    end
    if operator == "selection" then
      r.SetMediaItemSelected(item, true)
    else
      assert(r.DeleteTrackMediaItem(r.GetMediaItemTrack(item), item), "Could not remove item")
    end
  end
  if operator == "change" or (operator == "selection" and target.around) then
    timeSelection(target.a, target.b)
  end
  if operator == "change" then r.SetEditCurPos(target.a, true, false) end
end

-- dd counts tracks. dj and dk count steps and include both endpoints.
local function cutTracks(motion, count)
  local track = r.GetLastTouchedTrack()
  if not track or not r.IsTrackSelected(track) or track == r.GetMasterTrack(0) then
    track = r.GetSelectedTrack(0, 0)
  end
  if not track then return end
  local current = r.GetMediaTrackInfo_Value(track, "IP_TRACKNUMBER") - 1
  local first = motion == "cutUp" and math.max(0, current - count) or current
  local steps = motion == "cutTrack" and count - 1 or count
  local last = motion == "cutUp" and current or math.min(current + steps, r.CountTracks(0) - 1)
  if motion ~= "cutTrack" and first == last then return end

  r.Undo_BeginBlock2(0)
  r.SetOnlyTrackSelected(track)
  for i = first, last do r.SetTrackSelected(r.GetTrack(0, i), true) end
  r.Main_OnCommand(40210, 0) -- Copy tracks before removing them.
  r.Main_OnCommand(40005, 0)
  local remaining = r.CountTracks(0)
  if remaining > 0 then
    r.SetOnlyTrackSelected(r.GetTrack(0, math.min(first, remaining - 1)))
    r.Main_OnCommand(40914, 0)
    r.Main_OnCommand(40913, 0)
  end
  r.Undo_EndBlock2(0, "Cut tracks", -1)
end

local descriptions = {selection = "Select", yank = "Yank", delete = "Delete", change = "Change"}
local function operate(operator, entry, count)
  assert(descriptions[operator], "Unknown editing operator")
  if operator == "delete" and entry.motion:match("^cut") then
    return cutTracks(entry.motion, count)
  end
  r.PreventUIRefresh(1)
  local editing = false
  local ok, err = pcall(function()
    local target = resolve(entry, count)
    if not target then return end
    if operator == "yank" then return yank(target) end
    r.Undo_BeginBlock2(0)
    editing = true
    edit(operator, target)
  end)
  if editing then r.Undo_EndBlock2(0, descriptions[operator] .. " " .. entry.label, -1) end
  r.PreventUIRefresh(-1)
  r.UpdateArrange()
  if not ok then r.ShowMessageBox(err, "REAPER editing", 0) end
end

-- The track and timeline anchors are independent. Crossing either one reverses
-- the selection direction without resetting the other axis.
local function beginVisual()
  local a, b = r.GetSet_LoopTimeRange(false, false, 0, 0, false)
  local cursor = r.GetCursorPosition()
  local anchor, edge = cursor, cursor
  if b > a then
    if math.abs(cursor - a) < epsilon then anchor, edge = b, a
    else anchor, edge = a, b end
  end

  local trackAnchor, trackEdge
  local function extendTracks(delta)
    local total = r.CountTracks(0)
    if total == 0 then return end
    if not trackAnchor then
      local n = r.CountSelectedTracks(0)
      local first = n > 0 and r.GetSelectedTrack(0, 0) or r.GetTrack(0, 0)
      local last = n > 0 and r.GetSelectedTrack(0, n - 1) or first
      local up = delta < 0
      trackAnchor = r.GetMediaTrackInfo_Value(up and last or first, "IP_TRACKNUMBER") - 1
      trackEdge = r.GetMediaTrackInfo_Value(up and first or last, "IP_TRACKNUMBER") - 1
    end
    trackEdge = math.max(0, math.min(total - 1, trackEdge + delta))
    r.PreventUIRefresh(1)
    r.SetOnlyTrackSelected(r.GetTrack(0, trackEdge))
    r.Main_OnCommand(40914, 0) -- Make the moving edge the last touched track.
    r.Main_OnCommand(40913, 0)
    for i = math.min(trackAnchor, trackEdge), math.max(trackAnchor, trackEdge) do
      r.SetTrackSelected(r.GetTrack(0, i), true)
    end
    r.PreventUIRefresh(-1)
    r.UpdateArrange()
  end

  local visual = {project = r.EnumProjects(-1)}
  function visual.side()
    if edge == anchor then return "Anchor" end
    return edge < anchor and "Start" or "End"
  end

  function visual.move(entry, count, object)
    local motion = entry.motion
    if motion == "trackDown" then return extendTracks(count) end
    if motion == "trackUp" then return extendTracks(-count) end
    if motion == "swap" or motion == "startEdge" or motion == "endEdge" then
      if motion == "swap" or (motion == "startEdge" and edge > anchor)
          or (motion == "endEdge" and edge < anchor) then
        anchor, edge = edge, anchor
      end
    elseif object then
      -- Musical units can define a time selection even on an empty track.
      if not entry.around and (motion == "grid" or motion == "beat" or motion == "measure" or motion == "region") then
        local left, right = boundaries({}, motion, edge, count)
        if not right then return end
        anchor, edge = left, right
      else
        local target = resolve(entry, count, edge)
        if not target then return end
        anchor, edge = target.a, target.b
      end
    else
      local _, destination = boundaries(steps[motion] and {} or snapshot(entry), motion, edge, count)
      if not destination then return end
      edge = destination
    end
    if math.abs(edge - anchor) < epsilon then edge = anchor end
    timeSelection(math.min(anchor, edge), math.max(anchor, edge))
    r.SetEditCurPos(edge, true, false)
    r.UpdateArrange()
  end
  return visual
end

return operate, beginVisual
