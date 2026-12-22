-- WALTER exposes the index rectangle, but not a way to change its text.
-- Draw over the Reapertips number strip without changing track names or colors.
-- Use the action state as the single switch for the overlay and toolbar.
local numberAction = r.NamedCommandLookup("_RS_toggle_track_numbers")
if numberAction > 0 then
  r.SetToggleCommandState(0, numberAction, 1)
  r.RefreshToolbar2(0, numberAction)
end

local tcp, font, gdi
local osName = r.GetOS()
local numberFont = (osName:match("OSX") or osName:match("macOS")) and "Menlo" or "DejaVu Sans Mono"
local badges, rows = {}, {}
local project, revision, theme, nextCheck, rowCount
local rowIndex = {}
local function removeBadge(track)
  local bitmap = badges[track].bitmap
  if tcp and r.JS_Window_IsWindow(tcp) then r.JS_Composite_Unlink(tcp, bitmap, true) end
  r.JS_LICE_DestroyBitmap(bitmap)
  badges[track] = nil
end

local function clearNumbers()
  for track in pairs(badges) do removeBadge(track) end
end

r.atexit(function()
  clearNumbers()
  if font then r.JS_LICE_DestroyFont(font) end
  if gdi then r.JS_GDI_DeleteObject(gdi) end
end)

local function rect(track, element)
  local ok, value = r.GetSetMediaTrackInfo_String(track, "P_UI_RECT:tcp." .. element, "", false)
  if not ok then return end
  local x, y, w, h = value:match("^(%-?%d+) (%-?%d+) (%d+) (%-?%d+)$")
  if x and tonumber(w) > 0 then return tonumber(x), tonumber(y), tonumber(w), math.abs(tonumber(h)) end
end

-- Locate the panel by its client bounds, even when another window covers it.
local function findPanel(track)
  local x, y, width = rect(track, "size")
  if not x then return end
  local offset = r.GetMediaTrackInfo_Value(track, "I_TCPY")
  local _, children = r.JS_Window_ListAllChild(r.GetMainHwnd())
  for address in children:gmatch("[^,]+") do
    local win = r.JS_Window_HandleFromAddress(address)
    local ok, w = r.JS_Window_GetClientSize(win)
    if ok and math.abs(w - width) <= 1 then
      local left, top = r.JS_Window_ScreenToClient(win, x, y)
      if math.abs(left) <= 1 and math.abs(top - offset) <= 1 then return win end
    end
  end
end

local function drawBadge(track, x, y, width, label, current)
  local badge = badges[track]
  if badge and badge.label == label and badge.current == current and badge.width == width
      and badge.x == x and badge.y == y then return end
  if badge then removeBadge(track) end
  if not font then
    font = r.JS_LICE_CreateFont()
    gdi = r.JS_GDI_CreateFont(13, 0, 600, false, false, false, numberFont)
    r.JS_LICE_SetFontFromGDI(font, gdi, "")
  end
  local pixels = math.max(18, #label * 8 + 2)
  local bitmap = r.JS_LICE_CreateBitmap(true, pixels, 16)
  if not bitmap then return end
  r.JS_LICE_Clear(bitmap, current and 0xff9fc5bc or 0xff292d31)
  r.JS_LICE_SetFontColor(font, current and 0xff101719 or 0xffd0d5db)
  r.JS_LICE_DrawText(bitmap, font, label, #label, math.floor((pixels - #label * 8) / 2), 1, pixels, 16)
  r.JS_Composite(tcp, x, y, width, math.floor(width * 16 / 18), bitmap, 0, 0, pixels, 16, true)
  badges[track] = {bitmap = bitmap, label = label, current = current, x = x, y = y, width = width}
end

local function drawTrackNumbers(now)
  if not r.JS_Composite then return end
  if nextCheck and now < nextCheck then return end
  nextCheck = now + 0.05
  if numberAction > 0 and r.GetToggleCommandStateEx(0, numberAction) == 0 then
    if next(badges) then clearNumbers() end
    return
  end
  local tab, version = r.EnumProjects(-1), r.GetProjectStateChangeCount(0)
  local skin = r.GetLastColorThemeFile()
  local count = r.CountTracks(0)
  if project ~= tab or revision ~= version or theme ~= skin or count ~= rowCount then
    rowCount = count
    project, revision, theme = tab, version, skin
    -- Only update changed rows. Edits that leave the visible order intact
    -- can reuse both the row list and the cursor lookup.
    local n, changed = 0, false
    for i = 0, count - 1 do
      local track = r.GetTrack(0, i)
      if visibleTrack(track) then
        n = n + 1
        if rows[n] ~= track then rows[n], changed = track, true end
      end
    end
    if changed or n ~= #rows then
      for i = #rows, n + 1, -1 do rows[i] = nil end
      rowIndex = {}
      for i, track in ipairs(rows) do rowIndex[track] = i end
    end
  end
  local current = activeTrack()
  if not current or not skin:find("Reapertips", 1, true) then return clearNumbers() end
  local cursor = rowIndex[current]
  if not cursor then return clearNumbers() end
  if not tcp or not r.JS_Window_IsWindow(tcp) then
    clearNumbers()
    tcp = nil
    for _, track in ipairs(rows) do
      if r.GetMediaTrackInfo_Value(track, "I_TCPY") + r.GetMediaTrackInfo_Value(track, "I_TCPH") > 0 then
        tcp = findPanel(track)
        break
      end
    end
    if not tcp then return end
  end
  -- macOS screen Y increases upwards. Client coordinates increase downwards.
  local ok, _, panelHeight = r.JS_Window_GetClientSize(tcp)
  if not ok or panelHeight <= 0 then return clearNumbers() end
  local shown = {}
  -- Binary search for the first row on screen in large projects.
  local first, last = 1, #rows
  while first < last do
    local mid = (first + last) // 2
    if r.GetMediaTrackInfo_Value(rows[mid + 1], "I_TCPY") <= 0 then first = mid + 1
    else last = mid end
  end
  for i = first, #rows do
    local track = rows[i]
    local offset = r.GetMediaTrackInfo_Value(track, "I_TCPY")
    if offset >= panelHeight then break end
    if offset + r.GetMediaTrackInfo_Value(track, "I_TCPH") > 0 then
      local x, y, w, h = rect(track, "trackidx")
      if x and h >= 16 then
        -- Reapertips includes folder indentation in the index rectangle.
        local depth = r.GetTrackDepth(track)
        local width = math.floor(w / (1 + depth / 2) + 0.5)
        local folder = r.GetMediaTrackInfo_Value(track, "I_FOLDERDEPTH")
        local shift = folder > 0 and 8 or folder < 0 and -6 or 0
        local left, top = r.JS_Window_ScreenToClient(tcp, x, y)
        local cy = top + h / 2 + (shift - 8) * width / 18
        local number = i == cursor and trackIndex(track) + 1 or math.abs(i - cursor)
        drawBadge(track, left + w - width, math.floor(cy), width, string.format("%d", number), i == cursor)
        shown[track] = true
      end
    end
  end
  for track in pairs(badges) do if not shown[track] then removeBadge(track) end end
end
