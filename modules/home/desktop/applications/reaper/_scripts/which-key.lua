local r = reaper
local picker, history, page = entries.picker, {}, 0
local pageSize = 16
local formats = {VST=true, VST3=true, CLAP=true, JS=true, LV2=true, AU=true, DX=true}

local function candidates(kind)
  local items = {}
  local track = r.GetSelectedTrack(0, 0)
  if kind == "fx" and not track then return items, "Select a track first." end

  local count = kind == "fx" and r.TrackFX_GetCount(track) or r.CountTracks(0)
  for index = 0, count - 1 do
    local label
    if kind == "fx" then
      local _, name = r.TrackFX_GetFXName(track, index, "")
      local format, rest = name:match("^([%w]+):%s*(.+)$")
      label = format and formats[(format:gsub("i$", ""))] and rest or name
    else
      track = r.GetTrack(0, index)
      label = select(2, r.GetTrackName(track))
    end
    items[#items + 1] = {
      track = track, index = index, label = label,
      letters = label:lower():gsub("[^a-z]", ""),
    }
  end
  return items, kind == "fx" and "This track has no FX." or "No tracks in project."
end

-- Skip only the prefix shared by every visible candidate.
local function hints(items)
  local pos = 1
  local prefix = items[1].letters
  if #items > 1 then
    for _, item in ipairs(items) do
      while prefix ~= "" and item.letters:sub(1, #prefix) ~= prefix do
        prefix = prefix:sub(1, -2)
      end
    end
    pos = #prefix + 1
  end
  for _, item in ipairs(items) do item.key = item.letters:sub(pos, pos) end

  -- An exhausted name or a duplicate gets a stable spare key.
  local used = {}
  for _, item in ipairs(items) do
    used[item.key] = true
  end
  local spare = ("asdfghjklqwertyuiopzxcvbnm"):gsub(".", function(c)
    return used[c] and "" or c
  end)
  if spare == "" then spare = "abcdefghijklmnopqrstuvwxyz" end
  local n = 0
  for _, item in ipairs(items) do
    if item.key == "" then
      n = n % #spare + 1
      item.key = spare:sub(n, n)
    end
  end
end

local function selectTrack(track, center)
  r.SetOnlyTrackSelected(track)
  r.Main_OnCommand(40914, 0)
  r.Main_OnCommand(40913, 0)
  if not center or not r.JS_Window_GetScrollInfo then return end
  local view = r.JS_Window_FindChildByID(r.GetMainHwnd(), 1000)
  if not view then return end
  local ok, scroll, height = r.JS_Window_GetScrollInfo(view, "v")
  if ok then
    local y = r.GetMediaTrackInfo_Value(track, "I_TCPY")
    local h = r.GetMediaTrackInfo_Value(track, "I_TCPH")
    r.JS_Window_SetScrollPos(view, "v", math.floor(scroll + y + (h - height) / 2))
  end
end

local function choose(item)
  if not r.ValidatePtr2(0, item.track, "MediaTrack*") then return end
  if picker == "tracks" then
    selectTrack(item.track, true)
  elseif r.TrackFX_GetFloatingWindow(item.track, item.index) then
    r.TrackFX_Show(item.track, item.index, 2)
  elseif r.TrackFX_GetChainVisible(item.track) == item.index then
    r.TrackFX_Show(item.track, item.index, 0)
  else
    r.TrackFX_Show(item.track, item.index, 3)
  end
end

local function execute(entry)
  if entry.target then
    local count = reaper.CountTracks(0)
    if count == 0 then return end
    local index = entry.target == "first" and 0 or count - 1
    selectTrack(reaper.GetTrack(0, index), false)
    return
  end

  if entry.command then
    local id = tonumber(entry.command) or reaper.NamedCommandLookup(entry.command)
    if id > 0 then
      reaper.Main_OnCommand(id, 0)
    else
      reaper.ShowMessageBox("Action not found: " .. entry.label, title, 0)
    end
    return
  end

  if entry.fx then
    local track = reaper.GetSelectedTrack(0, 0)
    if not track then
      reaper.ShowMessageBox("Select a track first.", title, 0)
    elseif reaper.TrackFX_AddByName(track, entry.fx, false, -1) < 0 then
      reaper.ShowMessageBox("Could not add " .. entry.fx, title, 0)
    else
      reaper.Undo_OnStateChange("Add " .. entry.label)
    end
    return
  end

  local path = reaper.GetResourcePath() .. "/TrackTemplates/" .. entry.file
  if reaper.file_exists(path) then
    reaper.Main_openProject(path)
  else
    reaper.ShowMessageBox("Template not found:\n" .. path, title, 0)
  end
end

local function menuRows(menu)
  local rows = #menu
  for _, entry in ipairs(menu) do
    if entry.children then rows = math.max(rows, menuRows(entry.children)) end
  end
  return math.min(pageSize, rows)
end

local deadline, hadFocus
local function start(kind)
  picker = kind
  if picker then
    local message
    entries, message = candidates(kind)
    if #entries == 0 then
      r.ShowMessageBox(message, title, 0)
      return false
    end
    hints(entries)
  end
  local rows = menuRows(entries)
  gfx.init("REAPER which-key - " .. title, picker and 460 or 320, 28 * (rows + 1) + 16)
  gfx.setfont(1, fontFace, 17)
  deadline, hadFocus = r.time_precise() + 1, false
  return true
end

local function draw()
  local offset = page * pageSize
  local rows = math.min(pageSize, #entries - offset)
  for i = 1, rows do
    local entry = entries[offset + i]
    gfx.x, gfx.y = 16, 10 + (i - 1) * 28
    gfx.set(0.55, 0.85, 1, 1)
    local digit = picker and entry.index < 10 and ((entry.index + 1) % 10) .. " / " or ""
    gfx.drawstr(digit .. entry.key)
    gfx.x = 76
    gfx.set(1, 1, 1, 1)
    gfx.drawstr(entry.label)
  end
  gfx.set(0.7, 0.7, 0.7, 1)
  gfx.x, gfx.y = 16, 10 + rows * 28
  local footer = "Esc   Cancel"
  if #history > 0 then footer = footer .. "    Backspace   Back" end
  if #entries > pageSize then footer = footer .. "    [ ]   Page " .. (page + 1) .. "/" .. math.ceil(#entries / pageSize) end
  gfx.drawstr(footer)
  gfx.update()
end

local function handle(key)
  if key == -1 or key == 27 then gfx.quit(); return true end
  if key == 8 and #history > 0 then
    entries, page = table.remove(history), 0
    if picker then hints(entries) end
    return
  end
  if key <= 0 or key >= 128 then return end
  local char = string.char(key)
  if char == "[" or char == "]" then
    page = (page + (char == "]" and 1 or -1)) % math.ceil(#entries / pageSize)
    return
  end
  if picker then
    local matches = {}
    for _, entry in ipairs(entries) do
      if entry.key == char:lower() or (entry.index < 10 and tonumber(char) == (entry.index + 1) % 10) then
        matches[#matches + 1] = entry
      end
    end
    if #matches == 1 then
      gfx.quit()
      choose(matches[1])
      return true
    elseif #matches > 1 then
      history[#history + 1] = entries
      entries, page = matches, 0
      hints(entries)
    end
  else
    for _, entry in ipairs(entries) do
      if char == entry.key then
        if entry.children then
          history[#history + 1] = entries
          entries, page = entry.children, 0
          return
        end
        gfx.quit()
        if entry.picker then
          title = entry.label
          return not start(entry.picker)
        end
        execute(entry)
        return true
      end
    end
  end
end

local function listen()
  local focused = (gfx.getchar(65537) & 2) ~= 0
  if not focused and (hadFocus or r.time_precise() >= deadline) then
    gfx.quit()
    return
  end
  if focused then
    hadFocus = true
    if handle(gfx.getchar()) then return end
  end
  draw()
  r.defer(listen)
end

if start(picker) then listen() end
