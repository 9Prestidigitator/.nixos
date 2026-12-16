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
  local track = activeTrack()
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
local function operate(operator, entry, count, counted)
  if operator == "view" then return fitView(entry, count, counted) end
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
local function beginVisual(mode)
  local loop = mode == "loop"
  local a, b = r.GetSet_LoopTimeRange(false, loop, 0, 0, false)
  local cursor = r.GetCursorPosition()
  local anchor, edge = cursor, cursor
  if b > a then
    if math.abs(cursor - a) < epsilon then anchor, edge = b, a
    else anchor, edge = a, b end
  end

  local function index(track)
    return r.GetMediaTrackInfo_Value(track, "IP_TRACKNUMBER") - 1
  end

  local trackAnchor, trackEdge
  local selected = r.CountSelectedTracks(0)
  if selected > 0 then
    local first = r.GetSelectedTrack(0, 0)
    local last = r.GetSelectedTrack(0, selected - 1)
    if r.GetLastTouchedTrack() == first then first, last = last, first end
    trackAnchor, trackEdge = index(first), index(last)
  end

  local function extendTracks(motion, count, counted)
    local total = r.CountTracks(0)
    if total == 0 then return end
    trackAnchor = math.min(trackAnchor or 0, total - 1)
    trackEdge = math.min(trackEdge or 0, total - 1)
    if motion == "swapTracks" then
      trackAnchor, trackEdge = trackEdge, trackAnchor
    else
      trackEdge = trackDestination(trackEdge, motion, count, counted)
    end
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

  local visual = {
    project = r.EnumProjects(-1),
    target = {motion = mode, label = loop and "loop" or "time selection"},
  }
  function visual.side()
    local side = edge == anchor and "Anchor" or (edge < anchor and "Start" or "End")
    if not trackEdge then return side end
    return ("Tr %d  %s"):format(trackEdge + 1, side)
  end

  -- Draw on the arrange view only while visual mode owns the keyboard.
  local view = r.JS_Composite and r.JS_Window_FindChildByID(r.GetMainHwnd(), 1000)
  if view then
    local marker = r.JS_LICE_CreateBitmap(true, 1, 1)
    if marker then
      r.JS_LICE_Clear(marker, 0xff9fc5bc)
      r.atexit(function()
        if r.JS_Window_IsWindow(view) then r.JS_Composite_Unlink(view, marker, true) end
        r.JS_LICE_DestroyBitmap(marker)
      end)
      local y, height
      function visual.draw()
        local track = trackEdge and r.GetTrack(0, trackEdge)
        local top = track and r.GetMediaTrackInfo_Value(track, "I_TCPY") or 0
        local h = track and r.GetMediaTrackInfo_Value(track, "I_TCPH") or 0
        if top == y and h == height then return end
        y, height = top, h
        if h > 0 then
          r.JS_Composite(view, 0, top, 5, h, marker, 0, 0, 1, 1, true)
        else
          r.JS_Composite_Unlink(view, marker, true)
        end
      end
    end
  end

  function visual.move(entry, count, object, counted)
    local motion = entry.motion
    if motion == "trackUp" or motion == "trackDown" or motion == "swapTracks"
        or motion == "trackFirst" or motion == "trackLast" then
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
    if math.abs(edge - anchor) < epsilon then edge = anchor end
    r.GetSet_LoopTimeRange(true, loop, math.min(anchor, edge), math.max(anchor, edge), false)
    r.SetEditCurPos(edge, true, false)
    r.UpdateArrange()
  end
  return visual
end

return operate, beginVisual
