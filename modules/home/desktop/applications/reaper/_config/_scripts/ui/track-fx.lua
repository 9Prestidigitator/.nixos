local formats = {VST=true, VST3=true, CLAP=true, JS=true, LV2=true, AU=true, DX=true}

local function fxLabel(name)
  local format, rest = name:match("^([%w]+):%s*(.+)$")
  if format and formats[(format:gsub("i$", ""))] then return rest, format end
  return name, nil
end

local function fxCandidates(items, kind)
  if kind == "move" and r.CountSelectedTracks(0) ~= 1 then
    return "Select exactly one track to move FX."
  end
  -- Match the nth instance of each plugin, even when chains differ in order.
  local groups = {}
  local tracks = selectedVisibleTracks()
  for _, track in ipairs(tracks) do
    local seen = {}
    for index = 0, r.TrackFX_GetCount(track) - 1 do
      local _, name = r.TrackFX_GetFXName(track, index, "")
      local ok, id = r.TrackFX_GetNamedConfigParm(track, index, "fx_ident")
      if not ok or id == "" then id = name end
      seen[id] = (seen[id] or 0) + 1
      local n = seen[id]
      groups[id] = groups[id] or {}
      local item = groups[id][n]
      local status = ""
      if r.TrackFX_GetOffline(track, index) then status = " [offline]"
      elseif not r.TrackFX_GetEnabled(track, index) then status = " [bypassed]" end
      if not item then
        item = {fxID = id, instance = n, label = fxLabel(name) .. (n > 1 and " #" .. n or ""), status = status, targets = {}}
        groups[id][n] = item
        items[#items + 1] = item
      elseif item.status ~= status then
        item.status = " [mixed]"
      end
      table.insert(item.targets, {track = track, index = index, guid = r.TrackFX_GetFXGUID(track, index)})
    end
  end
  if #tracks > 1 then
    for _, item in ipairs(items) do
      local n = #item.targets
      item.status = n .. (n == 1 and " track" or " tracks") .. item.status
    end
  end
end

local function validFX(target)
  return r.ValidatePtr2(0, target.track, "MediaTrack*") and r.IsTrackSelected(target.track) and visibleTrack(target.track)
    and r.TrackFX_GetFXGUID(target.track, target.index) == target.guid
end

local function applyFX(item, kind)
  for _, target in ipairs(item.targets) do
    if not validFX(target) then
      return r.ShowMessageBox("The FX chain or selection changed. Choose the plugin again.", title, 0)
    end
  end
  if kind ~= "fx" then r.Undo_BeginBlock2(0) end
  for _, target in ipairs(item.targets) do
    local track, index = target.track, target.index
    if kind == "bypass" then
      r.TrackFX_SetEnabled(track, index, not r.TrackFX_GetEnabled(track, index))
    elseif kind == "offline" then
      r.TrackFX_SetOffline(track, index, not r.TrackFX_GetOffline(track, index))
    elseif kind == "delete" then
      r.TrackFX_Delete(track, index)
    elseif r.TrackFX_GetFloatingWindow(track, index) then
      r.TrackFX_Show(track, index, 2)
    elseif r.TrackFX_GetChainVisible(track) == index then
      r.TrackFX_Show(track, index, 0)
    else
      r.TrackFX_Show(track, index, 3)
    end
  end
  if kind ~= "fx" then r.Undo_EndBlock2(0, title .. ": " .. item.label, -1) end
end

local function addFX(entry)
  local tracks = selectedVisibleTracks()
  if #tracks == 0 then return r.ShowMessageBox("Select a track first.", title, 0) end
  local failed = 0
  r.Undo_BeginBlock2(0)
  for _, track in ipairs(tracks) do
    if r.TrackFX_AddByName(track, entry.fx, false, -1) < 0 then failed = failed + 1 end
  end
  r.Undo_EndBlock2(0, "Add " .. entry.label, -1)
  if failed > 0 then r.ShowMessageBox("Could not add " .. entry.fx .. " on " .. failed .. " track(s).", title, 0) end
end
