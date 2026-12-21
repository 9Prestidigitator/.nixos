if not r.JS_Window_GetScrollInfo then return end
local view = r.JS_Window_FindChildByID(r.GetMainHwnd(), 1000)
if not view then return end
local ok, scroll, height = r.JS_Window_GetScrollInfo(view, "v")
if not ok or height <= 0 then return end

local track = activeTrack()
local offset = direction * 32
if track then
  local top = r.GetMediaTrackInfo_Value(track, "I_TCPY")
  local h = r.GetMediaTrackInfo_Value(track, "I_TCPH")
  if h <= 0 then return end
  offset = direction * math.min(h, height / 2)
  -- Keep the row fully visible, or the viewport within an oversized row.
  local bottom = top + h - height
  offset = math.max(math.min(top, bottom), math.min(offset, math.max(top, bottom)))
end
r.JS_Window_SetScrollPos(view, "v", math.max(0, math.floor(scroll + offset + 0.5)))
