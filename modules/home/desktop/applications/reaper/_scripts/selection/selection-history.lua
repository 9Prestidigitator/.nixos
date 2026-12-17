-- Keep the two most recent distinct selections per project tab, in memory only.
local histories, currentProject = {}, nil

local function remember(history, kind, value)
  local last = history[kind]
  if value and (not last or last.key ~= value.key) then
    history[kind] = {key = value.key, value = value, previous = last and last.value}
  elseif value then
    last.value = value -- The active edge can change without changing the set.
  end
end

local function rangeSelection(loop, last)
  local a, b = r.GetSet_LoopTimeRange(false, loop, 0, 0, false)
  if b <= a then return end
  if last and last.value.a == a and last.value.b == b then return last.value end
  return {key = string.pack("dd", a, b), a = a, b = b}
end

local function itemGUID(item)
  local _, id = r.GetSetMediaItemInfo_String(item, "GUID", "", false)
  return id
end

local function itemSelection(last, count, revision)
  if count == 0 then return end
  -- A project edit often leaves the selection intact. Compare handles before
  -- allocating thousands of GUID strings. Never dereference cached handles.
  local previous = last and last.value
  if previous and #previous.items == count then
    if previous.revision == revision then return previous end
    local same = true
    for i = 1, count do
      if previous.items[i] ~= r.GetSelectedMediaItem(0, i - 1) then same = false; break end
    end
    if same then
      previous.revision = revision
      return previous
    end
  end
  local items, ids = {}, {}
  for i = 1, count do
    items[i] = r.GetSelectedMediaItem(0, i - 1)
    ids[i] = itemGUID(items[i])
  end
  table.sort(ids)
  return {key = table.concat(ids), ids = ids, items = items, revision = revision}
end

local function restoreItems(saved)
  local wanted, items = {}, {}
  for _, id in ipairs(saved.ids) do wanted[id] = true end
  for i = 0, r.CountMediaItems(0) - 1 do
    local item = r.GetMediaItem(0, i)
    if wanted[itemGUID(item)] and visibleTrack(r.GetMediaItemTrack(item)) then
      items[#items + 1] = item
    end
  end
  if #items == 0 then return end
  r.SelectAllMediaItems(0, false)
  for _, item in ipairs(items) do r.SetMediaItemSelected(item, true) end
  r.UpdateArrange()
end

local function trackSelection(last)
  local count = r.CountSelectedTracks(0)
  if count < 2 then return end
  local active = activeTrack()
  local previous = last and last.value
  if previous and #previous.rows == count and previous.cursor == active then
    local same = true
    for i = 1, count do
      if previous.rows[i] ~= r.GetSelectedTrack(0, i - 1) then same = false; break end
    end
    if same then return previous end
  end

  -- Keep GUIDs for recall across track reordering, pointers only for the fast path.
  local rows, ids = {}, {}
  for i = 1, count do
    rows[i] = r.GetSelectedTrack(0, i - 1)
    ids[i] = r.GetTrackGUID(rows[i])
  end
  table.sort(ids)
  return {key = table.concat(ids), rows = rows, ids = ids, cursor = active, active = active and r.GetTrackGUID(active)}
end

local function restoreTracks(saved)
  local wanted, tracks, active = {}, {}
  for _, id in ipairs(saved.ids) do wanted[id] = true end
  for i = 0, r.CountTracks(0) - 1 do
    local track = r.GetTrack(0, i)
    local id = r.GetTrackGUID(track)
    if wanted[id] and visibleTrack(track) then
      tracks[#tracks + 1] = track
      if id == saved.active then active = track end
    end
  end
  if #tracks < 2 then return end
  focusTrack(active or tracks[1])
  for _, track in ipairs(tracks) do r.SetTrackSelected(track, true) end
  r.UpdateArrange()
end

local nextHistory, restoreKey = 0
local function watchSelections(now, inactive)
  local project = r.EnumProjects(-1)
  if not project then return end
  if project ~= currentProject then
    for tab in pairs(histories) do
      if not r.ValidatePtr(tab, "ReaProject*") then histories[tab] = nil end
    end
    currentProject = project
    restoreKey = "restore:" .. tostring(project)
    nextHistory = 0
    histories[project] = histories[project] or {}
  end
  local request = r.GetExtState("which-key", restoreKey)
  local history = histories[project]
  local revision = r.GetProjectStateChangeCount(0)
  local count = r.CountSelectedMediaItems(0)
  -- Catch quick selection changes without rescanning a large selection on
  -- every edit. Explicit recall always runs on the next update.
  if request == "" and now < nextHistory and history.inactive == inactive then
    if inactive or (count == history.count and (revision == history.revision or count > 128)) then return end
  end
  -- A drag or visual-mode command should count as one selection.
  if r.HasExtState("which-key", "visual") or (r.JS_Mouse_GetState and r.JS_Mouse_GetState(3) ~= 0) then return end

  history.inactive, history.revision, history.count = inactive, revision, count
  nextHistory = now + (inactive and 0.5 or 0.1)
  local time, loop = rangeSelection(false, history.time), rangeSelection(true, history.loop)
  remember(history, "time", time)
  remember(history, "loop", loop)
  local items = itemSelection(history.items, count, revision)
  remember(history, "items", items)
  local tracks = trackSelection(history.tracks)
  remember(history, "tracks", tracks)
  if request == "" then return end
  r.DeleteExtState("which-key", restoreKey, false)
  nextHistory = 0
  local last = history[request]
  if not last then return end
  local current = ({time = time, loop = loop, items = items, tracks = tracks})[request]
  local saved = last.value
  if current then saved = last.previous end
  if not saved then return end
  if request == "items" then return restoreItems(saved) end
  if request == "tracks" then return restoreTracks(saved) end

  -- Preserve the other range even if linking was manually enabled.
  local link = r.SNM_GetIntConfigVar("locklooptotime", 0)
  if link ~= 0 then r.SNM_SetIntConfigVar("locklooptotime", 0) end
  r.GetSet_LoopTimeRange(true, request == "loop", saved.a, saved.b, false)
  if link ~= 0 then r.SNM_SetIntConfigVar("locklooptotime", link) end
  r.UpdateTimeline()
end
