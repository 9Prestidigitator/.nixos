local tracks = selectedVisibleTracks()
if #tracks == 0 then return end

local field = mode == "solo" and "I_SOLO" or "B_MUTE"
local set = mode == "solo" and r.SetTrackUISolo or r.SetTrackUIMute
local function enabled(track)
  return r.GetMediaTrackInfo_Value(track, field) ~= 0
end

-- Mixed selections turn on together. Exclusive toggles turn off only when
-- the selection is already the entire enabled set.
local turnOn = false
for _, track in ipairs(tracks) do
  if not enabled(track) then turnOn = true; break end
end

r.Undo_BeginBlock2(0)
if exclusive then
  for i = 0, r.CountTracks(0) - 1 do
    local track = r.GetTrack(0, i)
    if not r.IsTrackSelected(track) and visibleTrack(track) and enabled(track) then
      set(track, 0, 3)
      turnOn = true
    end
  end
end
-- Ignore implicit grouping and selection ganging. Toggle only mismatched
-- tracks so REAPER uses the configured solo mode.
for _, track in ipairs(tracks) do
  if enabled(track) ~= turnOn then set(track, -1, 3) end
end
r.Undo_EndBlock2(0, "Toggle " .. (exclusive and "exclusive " or "") .. mode, 1)
