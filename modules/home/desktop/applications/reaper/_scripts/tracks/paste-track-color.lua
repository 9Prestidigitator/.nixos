local color = tonumber(r.GetExtState("which-key", "track-color"))
if not color then return end

local changed = false
for i = 0, r.CountSelectedTracks(0) - 1 do
  local track = r.GetSelectedTrack(0, i)
  if visibleTrack(track) and r.GetTrackColor(track) ~= color then
    if not changed then r.Undo_BeginBlock2(0) end
    changed = true
    r.SetMediaTrackInfo_Value(track, "I_CUSTOMCOLOR", color)
  end
end
if changed then
  r.UpdateArrange()
  r.Undo_EndBlock2(0, "Paste track color", 1)
end
