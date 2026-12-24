-- Native split falls back to every track if no items are selected.
local position = (r.GetPlayState() & 1) ~= 0 and r.GetPlayPosition() or r.GetCursorPosition()
local targets = {}
local function include(item)
  local start = r.GetMediaItemInfo_Value(item, "D_POSITION")
  if start < position and position < start + r.GetMediaItemInfo_Value(item, "D_LENGTH")
      and r.GetMediaItemInfo_Value(item, "C_LOCK") & 1 == 0 then
    targets[#targets + 1] = item
  end
end

local selected = r.CountSelectedMediaItems(0)
if selected > 0 then
  local restrict = r.CountSelectedTracks(0) > 0
  for i = 0, selected - 1 do
    local item = r.GetSelectedMediaItem(0, i)
    local track = r.GetMediaItemTrack(item)
    if visibleTrack(track) and (not restrict or r.IsTrackSelected(track)) then include(item) end
  end
else
  for _, track in ipairs(selectedVisibleTracks()) do
    for i = 0, r.CountTrackMediaItems(track) - 1 do include(r.GetTrackMediaItem(track, i)) end
  end
end
if #targets == 0 then return end

r.Undo_BeginBlock2(0)
for _, item in ipairs(targets) do r.SplitMediaItem(item, position) end
r.UpdateArrange()
r.Undo_EndBlock2(0, "Split items at playhead", 4)
