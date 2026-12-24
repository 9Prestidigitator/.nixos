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

local function hasTrackContent(track)
  if r.CountTrackMediaItems(track) > 0 or r.TrackFX_GetCount(track) > 0 or r.TrackFX_GetRecCount(track) > 0 then
    return true
  end
  for i = 0, r.CountTrackEnvelopes(track) - 1 do
    local envelope = r.GetTrackEnvelope(track, i)
    if r.CountEnvelopePoints(envelope) > 0 or r.CountAutomationItems(envelope) > 0 then return true end
  end
  return false
end

-- Native copy/remove implicitly includes every descendant of a folder. Detach
-- partial folders so only the requested rows reach the clipboard.
local function detachPartialFolders(targets)
  local changes = {}
  local function set(track, field, value)
    changes[#changes + 1] = {track, field, r.GetMediaTrackInfo_Value(track, field)}
    r.SetMediaTrackInfo_Value(track, field, value)
  end
  local included = {}
  for _, track in ipairs(targets) do included[track] = true end
  for i = #targets, 1, -1 do
    local parent = targets[i]
    if r.GetMediaTrackInfo_Value(parent, "I_FOLDERDEPTH") == 1 then
      local depth, partial, closing = 1, false, nil
      for j = trackIndex(parent) + 1, r.CountTracks(0) - 1 do
        local child = r.GetTrack(0, j)
        if not included[child] then partial = true end
        depth = depth + r.GetMediaTrackInfo_Value(child, "I_FOLDERDEPTH")
        if depth <= 0 then closing = child; break end
      end
      if partial then
        if closing then
          local delta = r.GetMediaTrackInfo_Value(closing, "I_FOLDERDEPTH")
          set(closing, "I_FOLDERDEPTH", delta + 1)
        end
        set(parent, "I_FOLDERDEPTH", 0)
        set(parent, "I_FOLDERCOMPACT", 0)
      end
    end
  end
  return function()
    for i = #changes, 1, -1 do
      r.SetMediaTrackInfo_Value(table.unpack(changes[i]))
    end
  end
end

local function copyTracks(targets)
  if #targets == 0 then return end
  local selected = {}
  for i = 0, r.CountSelectedTracks(0) - 1 do
    selected[#selected + 1] = r.GetSelectedTrack(0, i)
  end
  r.PreventUIRefresh(1)
  local restore = detachPartialFolders(targets)
  for _, track in ipairs(selected) do r.SetTrackSelected(track, false) end
  for _, track in ipairs(targets) do r.SetTrackSelected(track, true) end
  r.Main_OnCommand(40210, 0)
  for _, track in ipairs(targets) do r.SetTrackSelected(track, false) end
  for _, track in ipairs(selected) do r.SetTrackSelected(track, true) end
  restore()
  r.PreventUIRefresh(-1)
  r.UpdateArrange()
end

-- An explicit count or direction defines a range from the track cursor.
-- Otherwise dd and yy use the exact selection, preserving gaps.
local function trackTargets(motion, count, counted)
  if motion == "currentTrack" and not counted then return selectedVisibleTracks() end
  local track = activeTrack()
  if not track then return {} end
  local current = trackIndex(track)
  local destination = motion == "currentTrack"
    and trackDestination(current, "trackDown", count - 1)
    or trackDestination(current, motion, count, counted)
  if destination == current and (motion == "trackUp" or motion == "trackDown") then return {} end
  local targets = {}
  for i = math.min(current, destination), math.max(current, destination) do
    local candidate = r.GetTrack(0, i)
    if visibleTrack(candidate) then targets[#targets + 1] = candidate end
  end
  return targets
end

local function trackOperation(operator, targets)
  if #targets == 0 then return end
  if operator == "yank" then return copyTracks(targets) end
  local first = trackIndex(targets[1])
  local occupied = 0
  for _, track in ipairs(targets) do
    if hasTrackContent(track) then occupied = occupied + 1 end
  end
  if occupied > 0 then
    local message = #targets == 1
      and ("Cut track %d? It has media, FX or automation."):format(first + 1)
      or ("Cut %d tracks?\n\n%d have media, FX or automation."):format(#targets, occupied)
    if r.ShowMessageBox(message, "Confirm track cut", 4) ~= 6 then return false end
  end

  r.Undo_BeginBlock2(0)
  detachPartialFolders(targets)
  r.SetOnlyTrackSelected(targets[1])
  for _, target in ipairs(targets) do r.SetTrackSelected(target, true) end
  r.Main_OnCommand(40210, 0) -- Copy tracks before removing them.
  r.Main_OnCommand(40005, 0)
  focusTrack(numberedTrack(first))
  r.Undo_EndBlock2(0, "Cut tracks", -1)
end

local descriptions = {selection = "Select", yank = "Yank", delete = "Delete", change = "Change"}
local function operate(operator, entry, count, counted)
  if operator == "view" then return fitView(entry, count, counted) end
  assert(descriptions[operator], "Unknown editing operator")
  local motion = entry.motion
  if entry.verticalOnly then
    -- A track-only selection must never edit a pre-existing time or loop range.
    if operator == "yank" or operator == "delete" then
      return trackOperation(operator, selectedVisibleTracks())
    end
    return
  end
  if (operator == "delete" or operator == "yank") and (motion == "currentTrack" or motion == "trackUp" or motion == "trackDown"
      or motion == "trackFirst" or motion == "trackLast") then
    return trackOperation(operator, trackTargets(motion, count, counted))
  end
  r.PreventUIRefresh(1)
  local editing = false
  local ok, err = pcall(function()
    local target = resolve(entry, count)
    if not target then return end
    if operator == "yank" then return yank(target) end
    r.Undo_BeginBlock2(0)
    editing = true
    if operator == "delete" or operator == "change" then yank(target) end
    edit(operator, target)
  end)
  if editing then r.Undo_EndBlock2(0, descriptions[operator] .. " " .. entry.label, -1) end
  r.PreventUIRefresh(-1)
  r.UpdateArrange()
  if not ok then r.ShowMessageBox(err, "REAPER editing", 0) end
end

-- The track and timeline anchors are independent. Crossing either one reverses
-- the selection direction without resetting the other axis.
local function beginVisual(mode)
  local loop = mode == "loop"
  local a, b = r.GetSet_LoopTimeRange(false, loop, 0, 0, false)
  local cursor = r.GetCursorPosition()
  local anchor, edge = cursor, cursor
  if b > a then
    if math.abs(cursor - a) < epsilon then anchor, edge = b, a
    else anchor, edge = a, b end
  end

  local trackAnchor, trackEdge
  local current = activeTrack()
  if current then
    trackEdge = trackIndex(current)
    trackAnchor = trackEdge
    for i = 0, r.CountSelectedTracks(0) - 1 do
      local track = r.GetSelectedTrack(0, i)
      if visibleTrack(track) then
        trackAnchor = trackIndex(track)
        if trackAnchor < trackEdge then break end
      end
    end
  end

  local function extendTracks(motion, count, counted)
    local start = numberedTrack(trackEdge or 0)
    if not start then return end
    trackEdge = trackIndex(start)
    trackAnchor = trackIndex(numberedTrack(trackAnchor or trackEdge))
    local keep = {}
    for i = 0, r.CountSelectedTracks(0) - 1 do
      keep[trackIndex(r.GetSelectedTrack(0, i))] = true
    end
    local previous = trackEdge
    if motion == "swapTracks" then
      trackAnchor, trackEdge = trackEdge, trackAnchor
    else
      trackEdge = trackDestination(trackEdge, motion, count, counted)
    end
    if motion ~= "swapTracks" and motion ~= "skipDown" and motion ~= "skipUp" and motion ~= "jumpTrack" then
      -- Only change the traversed segment. Leave earlier gaps intact.
      local step = trackEdge > previous and 1 or -1
      for i = previous, trackEdge - step, step do
        if (i - trackAnchor) * step < 0 then
          keep[i] = nil
        else
          keep[i] = true
        end
      end
    end
    keep[trackEdge] = true
    r.PreventUIRefresh(1)
    r.SetOnlyTrackSelected(r.GetTrack(0, trackEdge))
    r.Main_OnCommand(40914, 0) -- Make the moving edge the last touched track.
    r.Main_OnCommand(40913, 0)
    for i in pairs(keep) do
      local track = r.GetTrack(0, i)
      if visibleTrack(track) then r.SetTrackSelected(track, true) end
    end
    r.PreventUIRefresh(-1)
    r.UpdateArrange()
  end

  local visual = {
    project = r.EnumProjects(-1),
    target = {motion = mode, label = loop and "loop" or "time selection"},
  }
  function visual.side()
    local side = edge == anchor and "Anchor" or (edge < anchor and "Start" or "End")
    if not trackEdge then return side end
    return ("Tr %d  %s"):format(trackEdge + 1, side)
  end

  -- Keep the shared marker visible even on a single track in visual mode.
  r.SetExtState("which-key", "visual", "1", false)
  r.atexit(function() r.DeleteExtState("which-key", "visual", false) end)

  function visual.move(entry, count, object, counted)
    local motion = entry.motion
    if motion == "trackUp" or motion == "trackDown" or motion == "swapTracks"
        or motion == "trackFirst" or motion == "trackLast"
        or motion == "skipUp" or motion == "skipDown" or motion == "jumpTrack" then
      if not visual.target.horizontal then visual.target.verticalOnly = true end
      return extendTracks(motion, count, counted)
    end
    if motion == "swap" or motion == "startEdge" or motion == "endEdge" then
      if motion == "swap" or (motion == "startEdge" and edge > anchor)
          or (motion == "endEdge" and edge < anchor) then
        anchor, edge = edge, anchor
      end
    elseif object then
      -- Musical units can define a range even on an empty track.
      if not entry.around and timelineUnit[motion] then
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
    visual.target.horizontal, visual.target.verticalOnly = true, false
    if math.abs(edge - anchor) < epsilon then edge = anchor end
    r.GetSet_LoopTimeRange(true, loop, math.min(anchor, edge), math.max(anchor, edge), false)
    r.SetEditCurPos(edge, true, false)
    r.UpdateArrange()
  end
  return visual
end

return operate, beginVisual
