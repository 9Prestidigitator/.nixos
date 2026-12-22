if not activeTrack() then return end
r.Undo_BeginBlock2(0)
r.SelectAllMediaItems(0, false)
for i = 0, r.CountSelectedTracks(0) - 1 do
  local track = r.GetSelectedTrack(0, i)
  if visibleTrack(track) then
    for j = 0, r.CountTrackMediaItems(track) - 1 do
      r.SetMediaItemSelected(r.GetTrackMediaItem(track, j), true)
    end
  end
end
r.UpdateArrange()
r.Undo_EndBlock2(0, "Select track items", 4)
