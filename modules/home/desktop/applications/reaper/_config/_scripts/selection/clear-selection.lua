local start, finish = r.GetSet_LoopTimeRange(false, false, 0, 0, false)
local selected = r.CountSelectedTracks2(0, true)
if finish > start then
  r.Main_OnCommand(r.NamedCommandLookup("_XENAK_REMOVETIMESEL"), 0)
elseif selected > 1 then
  r.SetTrackSelected(r.GetMasterTrack(0), false)
  focusTrack(activeTrack() or visibleParent(r.GetSelectedTrack(0, 0)))
elseif selected == 1 then
  r.Main_OnCommand(40297, 0) -- Unselect all tracks
  r.SetTrackSelected(r.GetMasterTrack(0), false)
end
