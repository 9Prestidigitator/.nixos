local r = reaper
local id = r.NamedCommandLookup(command)
if id == 0 then return end

if wholeProject then
  local length = r.GetProjectLength(0)
  if length > 0 then r.GetSet_ArrangeView2(0, true, 0, 0, 0, length * 1.02) end
end

-- SWS can write height overrides even on locked tracks.
local selected, locked = {}, {}
r.PreventUIRefresh(1)
for i = 0, r.CountTracks(0) - 1 do
  local track = r.GetTrack(0, i)
  if r.GetMediaTrackInfo_Value(track, "B_HEIGHTLOCK") ~= 0 then
    locked[track] = r.GetMediaTrackInfo_Value(track, "I_HEIGHTOVERRIDE")
  end
  if wholeProject then
    selected[track] = r.IsTrackSelected(track)
    r.SetTrackSelected(track, r.IsTrackVisible(track, false))
  end
end
r.Main_OnCommand(id, 0)
for track, state in pairs(selected) do r.SetTrackSelected(track, state) end
for track, height in pairs(locked) do
  r.SetMediaTrackInfo_Value(track, "I_HEIGHTOVERRIDE", height)
  r.SetMediaTrackInfo_Value(track, "B_HEIGHTLOCK", 1)
end
r.TrackList_AdjustWindows(false)
r.PreventUIRefresh(-1)
r.UpdateArrange()
