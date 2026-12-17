local tracks = {}
for i = 0, r.CountSelectedTracks(0) - 1 do
  local track = r.GetSelectedTrack(0, i)
  if visibleTrack(track) then tracks[#tracks + 1] = track end
end
if #tracks == 0 then return end

local start, finish = r.GetSet_LoopTimeRange(false, false, 0, 0, false)
local sourceTrack
r.Undo_BeginBlock2(0)
r.PreventUIRefresh(1)
r.SelectAllMediaItems(0, false)
if finish <= start then
  -- Let REAPER choose the default length at the current tempo and meter.
  if #tracks < r.CountSelectedTracks(0) then
    r.SetOnlyTrackSelected(activeTrack())
    r.Main_OnCommand(40914, 0)
    for _, track in ipairs(tracks) do r.SetTrackSelected(track, true) end
  end
  r.Main_OnCommand(40214, 0)
  local item = r.GetSelectedMediaItem(0, 0)
  if item then
    sourceTrack = r.GetMediaItemTrack(item)
    start = r.GetMediaItemInfo_Value(item, "D_POSITION")
    finish = start + r.GetMediaItemInfo_Value(item, "D_LENGTH")
  end
end
if finish > start then
  for _, track in ipairs(tracks) do
    if track ~= sourceTrack then
      local item = r.CreateNewMIDIItemInProj(track, start, finish, false)
      if item then r.SetMediaItemSelected(item, true) end
    end
  end
  r.SetEditCurPos(finish, false, false)
end
r.PreventUIRefresh(-1)
r.UpdateArrange()
r.Undo_EndBlock2(0, "Insert MIDI items on selected tracks", -1)
