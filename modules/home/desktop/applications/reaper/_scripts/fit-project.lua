-- Measure after REAPER has laid out the tracks. SWS scrolls using the old heights.
local function positionTracks(wanted, align)
  if not r.JS_Window_GetScrollInfo then return end
  local view = r.JS_Window_FindChildByID(r.GetMainHwnd(), 1000)
  if not view then return end
  local ok, scroll, height = r.JS_Window_GetScrollInfo(view, "v")
  if not ok or height <= 0 then return end

  local top, bottom = math.huge, -math.huge
  for track in pairs(wanted) do
    local y = r.GetMediaTrackInfo_Value(track, "I_TCPY")
    local h = r.GetMediaTrackInfo_Value(track, "I_WNDH")
    if h > 0 then
      top, bottom = math.min(top, y), math.max(bottom, y + h)
    end
  end
  if bottom <= top then return end
  local offset = top + (bottom - top - height) * align
  if bottom - top > height then
    -- When minimum or locked heights prevent a fit, keep the active row visible.
    local track = activeTrack()
    offset = top
    if track and wanted[track] then
      local y = r.GetMediaTrackInfo_Value(track, "I_TCPY")
      local h = r.GetMediaTrackInfo_Value(track, "I_TCPH")
      offset = math.max(top, math.min(bottom - height, y + (h - height) / 2))
    end
  end
  r.JS_Window_SetScrollPos(view, "v", math.max(0, math.floor(scroll + offset + 0.5)))
end

local function fitTracks(tracks)
  local id = r.NamedCommandLookup("_SWS_VZOOMFIT")
  if id == 0 then return end
  local wanted, selected, locked = {}, {}, {}
  for _, track in ipairs(tracks) do
    if visibleTrack(track) then wanted[track] = true end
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
  positionTracks(wanted, 0.5)
  r.UpdateArrange()
end

local function fitTime(a, b)
  if not a or not b or b <= a then return end
  local margin = (b - a) * 0.02
  r.GetSet_ArrangeView2(0, true, 0, 0, math.max(0, a - margin), b + margin)
end

-- Vim-style positioning preserves both the visible duration and track heights.
local function positionView(motion)
  if motion == "center" or motion == "alignTop" or motion == "alignBottom" then
    local track = activeTrack()
    if track then
      local align = motion == "alignTop" and 0 or motion == "alignBottom" and 1 or 0.5
      positionTracks({[track] = true}, align)
    end
    if motion ~= "center" then return end
  end
  local left, right = r.GetSet_ArrangeView2(0, false, 0, 0)
  local width = right - left
  local align = motion == "alignLeft" and 0.02 or motion == "alignRight" and 0.98 or 0.5
  local start = math.max(0, r.GetCursorPosition() - width * align)
  r.GetSet_ArrangeView2(0, true, 0, 0, start, start + width)
end

local function fitView(entry, count, counted)
  local motion = entry.motion
  if motion == "center" or motion:match("^align") then
    return positionView(motion)
  elseif motion == "project" then
    fitTime(0, r.GetProjectLength(0))
    return fitTracks(objectTracks(entry))
  elseif motion == "selectedTracks" then
    return fitTracks(objectTracks(entry))
  elseif motion == "trackUp" or motion == "trackDown" or motion == "trackFirst" or motion == "trackLast" then
    local track = activeTrack()
    if not track then return end
    local here = trackIndex(track)
    local there = trackDestination(here, motion, count, counted)
    local tracks = {}
    for i = math.min(here, there), math.max(here, there) do tracks[#tracks + 1] = r.GetTrack(0, i) end
    return fitTracks(tracks)
  elseif motion == "selectedItems" then
    local a, b, tracks = math.huge, -math.huge, {}
    for i = 0, r.CountSelectedMediaItems(0) - 1 do
      local item = r.GetSelectedMediaItem(0, i)
      tracks[#tracks + 1] = r.GetMediaItemTrack(item)
      local start = r.GetMediaItemInfo_Value(item, "D_POSITION")
      a = math.min(a, start)
      b = math.max(b, start + r.GetMediaItemInfo_Value(item, "D_LENGTH"))
    end
    fitTime(a, b)
    return fitTracks(tracks)
  end

  if not entry.around and timelineUnit[motion] then
    return fitTime(boundaries({}, motion, r.GetCursorPosition(), count))
  end
  local target = resolve(entry, count, nil, true)
  if not target then return end
  fitTime(target.a, target.b)
  if motion == "track" or motion == "folder" then fitTracks(target.tracks) end
end
