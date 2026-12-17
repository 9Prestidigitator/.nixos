-- One arrange-view overlay follows the active track across actions and project tabs.
local function createOverlay()
  if not r.JS_Composite then return end
  local view = r.JS_Window_FindChildByID(r.GetMainHwnd(), 1000)
  if not view then return end
  local marker = r.JS_LICE_CreateBitmap(true, 1, 1)
  if not marker then return end
  r.JS_LICE_Clear(marker, 0xff9fc5bc)
  r.atexit(function()
    if r.JS_Window_IsWindow(view) then r.JS_Composite_Unlink(view, marker, true) end
    r.JS_LICE_DestroyBitmap(marker)
  end)

  local y, height = 0, 0
  return function()
    if not r.JS_Window_IsWindow(view) then return end
    local show = r.CountSelectedTracks(0) > 1 or r.HasExtState("which-key", "visual")
    local track = show and activeTrack()
    local top = track and r.GetMediaTrackInfo_Value(track, "I_TCPY") or 0
    local h = track and r.GetMediaTrackInfo_Value(track, "I_TCPH") or 0
    if top ~= y or h ~= height then
      y, height = top, h
      if h > 0 then
        r.JS_Composite(view, 0, top, 5, h, marker, 0, 0, 1, 1, true)
      else
        r.JS_Composite_Unlink(view, marker, true)
      end
    end
  end
end

local function start()
  local draw = createOverlay()
  local nextDraw, hadFocus = 0, false
  local function update()
    local now = r.time_precise()
    -- Some backends never report keyboard focus. Keep normal rates there.
    local focused = r.JS_Window_GetFocus and r.JS_Window_GetFocus()
    if focused then hadFocus = true end
    local inactive = hadFocus and not focused
    watchSelections(now, inactive)
    if not inactive or now >= nextDraw then
      if draw then draw() end
      drawTrackNumbers(now)
      nextDraw = now + 0.5
    end
    r.defer(update)
  end
  update()
end

r.defer(start)
