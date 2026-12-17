local r = reaper
if r.CountSelectedMediaItems(0) > 0 then
  r.Main_OnCommand(40289, 0)
  return
end
local a, b = r.GetSet_LoopTimeRange(false, true, 0, 0, false)
if b <= a then return end

-- The native link action re-syncs the ranges when re-enabled.
local link = r.SNM_GetIntConfigVar("locklooptotime", -1)
if link < 0 then return end
if link ~= 0 then r.SNM_SetIntConfigVar("locklooptotime", 0) end
r.GetSet_LoopTimeRange(true, true, 0, 0, false)
if link ~= 0 then r.SNM_SetIntConfigVar("locklooptotime", link) end
r.UpdateTimeline()
