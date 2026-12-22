local function itemAtCursor(position, midiOnly)
  local track = activeTrack()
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
  local item = itemAtCursor(position, midiOnly)
  if not item then return end
  r.SelectAllMediaItems(0, false)
  r.SetMediaItemSelected(item, true)
  r.UpdateArrange()
  r.Main_OnCommand(command, 0)
end
