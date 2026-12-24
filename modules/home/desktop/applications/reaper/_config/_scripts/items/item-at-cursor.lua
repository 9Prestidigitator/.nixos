local function itemAtCursor(position, midiOnly, track)
  track = track or activeTrack()
  if not track then return end
  for i = r.CountTrackMediaItems(track) - 1, 0, -1 do
    local item = r.GetTrackMediaItem(track, i)
    local start = r.GetMediaItemInfo_Value(item, "D_POSITION")
    if start <= position and position < start + r.GetMediaItemInfo_Value(item, "D_LENGTH") then
      local take = r.GetActiveTake(item)
      if not midiOnly or (take and r.TakeIsMIDI(take)) then
        return item
      end
    end
  end
end

local function openItem(position, command, midiOnly)
  local found = false
  for _, track in ipairs(selectedVisibleTracks()) do
    local item = itemAtCursor(position, midiOnly, track)
    if item then
      if not found then r.SelectAllMediaItems(0, false) end
      r.SetMediaItemSelected(item, true)
      found = true
    end
  end
  if not found then return end
  r.UpdateArrange()
  r.Main_OnCommand(command, 0)
end
