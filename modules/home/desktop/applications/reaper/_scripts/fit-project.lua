local r = reaper
local length = r.GetProjectLength(0)
if length > 0 then
  r.GetSet_ArrangeView2(0, true, 0, 0, 0, length * 1.02)
end
local fit = r.NamedCommandLookup("_SWS_VZOOMFIT")
if fit == 0 or r.CountTracks(0) == 0 then return end

-- SWS fits the selection. Temporarily include all visible arrange tracks.
local selected = {}
r.PreventUIRefresh(1)
for i = 0, r.CountTracks(0) - 1 do
  local track = r.GetTrack(0, i)
  selected[track] = r.IsTrackSelected(track)
  r.SetTrackSelected(track, r.IsTrackVisible(track, false))
end
r.Main_OnCommand(fit, 0)
for track, state in pairs(selected) do r.SetTrackSelected(track, state) end
r.PreventUIRefresh(-1)
r.UpdateArrange()
