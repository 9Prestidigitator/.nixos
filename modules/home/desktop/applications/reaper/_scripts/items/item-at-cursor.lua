local function openItem(position, command, midiOnly)
  local track = activeTrack()
  if not track then return end
  for i = r.CountTrackMediaItems(track) - 1, 0, -1 do
    local item = r.GetTrackMediaItem(track, i)
    local start = r.GetMediaItemInfo_Value(item, "D_POSITION")
    if start <= position and position < start + r.GetMediaItemInfo_Value(item, "D_LENGTH") then
      local take = r.GetActiveTake(item)
      if not midiOnly or (take and r.TakeIsMIDI(take)) then
        r.SelectAllMediaItems(0, false)
        r.SetMediaItemSelected(item, true)
        r.UpdateArrange()
        r.Main_OnCommand(command, 0)
        return
      end
    end
  end
end
