local current = activeTrack()
if not current then return end

local field = mode == "solo" and "I_SOLO" or "B_MUTE"
local set = mode == "solo" and r.SetTrackUISolo or r.SetTrackUIMute
local function enabled(track)
  return r.GetMediaTrackInfo_Value(track, field) ~= 0
end

-- Ignore track groups and multi-selection so only explicit targets change.
r.Undo_BeginBlock2(0)
local clearOthers = false
if exclusive then
  for i = 0, r.CountTracks(0) - 1 do
    local track = r.GetTrack(0, i)
    if track ~= current and enabled(track) then
      set(track, 0, 3)
      clearOthers = true
    end
  end
end
if not clearOthers or not enabled(current) then set(current, -1, 3) end
r.Undo_EndBlock2(0, "Toggle " .. (exclusive and "exclusive " or "") .. mode, 1)
