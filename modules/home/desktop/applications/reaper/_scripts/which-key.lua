local r = reaper
local picker, history, page = entries.picker, {}, 0
local numbered = false
local pageSize = math.max(16, #entries)
local digits, prefix = initialCount or "", nil
local function count()
  return (prefix or 1) * (tonumber(digits) or 1)
end

-- Only declared repeatable branches consume digits. Pickers own their entire input.
local function counted(menu)
  local result = {}
  for _, entry in ipairs(menu) do
    if entry.count or (entry.children and #counted(entry.children) > 0) then
      result[#result + 1] = entry
    end
  end
  return result
end

local function visible()
  if picker or (digits == "" and not prefix) then return entries end
  return counted(entries)
end
local homeRowKeys = "asdfghjklqwertyuiopzxcvbnm"
local formats = {VST=true, VST3=true, CLAP=true, JS=true, LV2=true, AU=true, DX=true}

local function fxLabel(name)
  local format, rest = name:match("^([%w]+):%s*(.+)$")
  if format and formats[(format:gsub("i$", ""))] then return rest, format end
  return name, nil
end

local function templates(items, folder)
  local dir = r.GetResourcePath() .. "/TrackTemplates/" .. folder
  local i = 0
  while true do
    local file = r.EnumerateFiles(dir, i)
    if not file then break end
    if file:lower():match("%.rtracktemplate$") then
      local label = file:gsub("%.[^.]+$", "")
      if folder ~= "" then label = label .. "  ·  " .. folder end
      items[#items + 1] = {label = label, file = folder .. file}
    end
    i = i + 1
  end
  i = 0
  while true do
    local sub = r.EnumerateSubdirectories(dir, i)
    if not sub then break end
    templates(items, folder .. sub .. "/")
    i = i + 1
  end
end

local function candidates(kind)
  local items = {}
  local track = r.GetSelectedTrack(0, 0)
  local trackFX = kind == "fx" or kind == "bypass" or kind == "offline" or kind == "delete"
  if (trackFX or kind == "plugins") and not track then return items, "Select a track first." end

  if kind == "templates" then
    templates(items, "")
  elseif kind == "plugins" then
    local i = 0
    while true do
      local ok, name = r.EnumInstalledFX(i)
      if not ok then break end
      local label, format = fxLabel(name)
      if format then label = label .. "  ·  " .. format end
      items[#items + 1] = {label = label, fx = name}
      i = i + 1
    end
  elseif trackFX then
    for index = 0, r.TrackFX_GetCount(track) - 1 do
      local _, name = r.TrackFX_GetFXName(track, index, "")
      local status = ""
      if r.TrackFX_GetOffline(track, index) then status = " [offline]"
      elseif not r.TrackFX_GetEnabled(track, index) then status = " [bypassed]" end
      items[#items + 1] = {
        label = fxLabel(name), status = status, track = track,
        guid = r.TrackFX_GetFXGUID(track, index),
      }
    end
  else
    for index = 0, r.CountTracks(0) - 1 do
      local tr = r.GetTrack(0, index)
      local _, name = r.GetTrackName(tr)
      items[#items + 1] = {label = name, track = tr}
    end
  end
  if kind == "plugins" or kind == "templates" then
    table.sort(items, function(a, b) return a.label:lower() < b.label:lower() end)
  end
  -- Keep the original digit policy even when narrowing or going back.
  numbered = #items <= 10
  for i, item in ipairs(items) do
    item.index = i - 1
    item.letters = item.label:lower():gsub(numbered and "[^a-z]" or "[^a-z0-9]", "")
  end
  local empty = {fx="This track has no FX.", tracks="No tracks in project.",
    plugins="No installed FX found.", templates="No track templates found."}
  return items, trackFX and empty.fx or empty[kind]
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
  local spare = homeRowKeys:gsub(".", function(c)
    return used[c] and "" or c
  end)
  if spare == "" then spare = homeRowKeys end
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
  elseif r.TrackFX_GetFXGUID(item.track, item.index) ~= item.guid then
    r.ShowMessageBox("The FX chain changed. Choose the plugin again.", title, 0)
  elseif picker == "bypass" then
    r.TrackFX_SetEnabled(item.track, item.index, not r.TrackFX_GetEnabled(item.track, item.index))
    r.Undo_OnStateChange("Toggle bypass: " .. item.label)
  elseif picker == "offline" then
    r.TrackFX_SetOffline(item.track, item.index, not r.TrackFX_GetOffline(item.track, item.index))
    r.Undo_OnStateChange("Toggle offline: " .. item.label)
  elseif picker == "delete" then
    if r.TrackFX_Delete(item.track, item.index) then
      r.Undo_OnStateChange("Delete FX: " .. item.label)
    end
  elseif r.TrackFX_GetFloatingWindow(item.track, item.index) then
    r.TrackFX_Show(item.track, item.index, 2)
  elseif r.TrackFX_GetChainVisible(item.track) == item.index then
    r.TrackFX_Show(item.track, item.index, 0)
  else
    r.TrackFX_Show(item.track, item.index, 3)
  end
end

local function execute(entry)
  if entry.motion then return operate(operator, entry, count()) end

  if entry.edge then
    local cursor = r.GetCursorPosition()
    local playing = (r.GetPlayState() & 1) ~= 0
    if playing then r.SetEditCurPos(r.GetPlayPosition(), false, false) end
    r.Main_OnCommand(entry.edge == "left" and 40625 or 40626, 0)
    if playing then r.SetEditCurPos(cursor, false, false) end
    return
  end

  if entry.target then
    local tracks = r.CountTracks(0)
    if tracks == 0 then return end
    local index = entry.target == "first" and math.min(count(), tracks) - 1 or tracks - 1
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

local function run(entry)
  local n = count()
  if entry.count ~= "repeat" or n == 1 then return execute(entry) end
  if n > 100 and r.ShowMessageBox("Repeat " .. entry.label .. " " .. n .. " times?", title, 4) ~= 6 then return end
  r.Undo_BeginBlock2(0)
  r.PreventUIRefresh(1)
  local ok, err = pcall(function()
    for _ = 1, n do execute(entry) end
  end)
  r.PreventUIRefresh(-1)
  r.Undo_EndBlock2(0, entry.label .. " ×" .. n, -1)
  r.UpdateArrange()
  if not ok then r.ShowMessageBox(err, title, 0) end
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
  local entries = visible()
  local offset = page * pageSize
  local rows = math.min(pageSize, #entries - offset)
  for i = 1, rows do
    local entry = entries[offset + i]
    gfx.x, gfx.y = 16, 10 + (i - 1) * 28
    gfx.set(0.55, 0.85, 1, 1)
    local digit = numbered and ((entry.index + 1) % 10) .. " / " or ""
    gfx.drawstr(digit .. entry.key)
    gfx.x = 76
    gfx.set(1, 1, 1, 1)
    gfx.drawstr(entry.label .. (entry.status or ""))
  end
  gfx.set(0.7, 0.7, 0.7, 1)
  gfx.x, gfx.y = 16, 10 + rows * 28
  local footer = "Esc   Cancel"
  if prefix or digits ~= "" then footer = "×" .. count() .. "    " .. footer end
  if digits ~= "" then footer = footer .. "    Backspace  Digit"
  elseif #history > 0 then footer = footer .. "    Backspace   Back" end
  if #entries > pageSize then footer = footer .. "    [ ]   Page " .. (page + 1) .. "/" .. math.ceil(#entries / pageSize) end
  gfx.drawstr(footer)
  gfx.update()
end

local function handle(key)
  if key == -1 or key == 27 then gfx.quit(); return true end
  if key == 8 and not picker and digits ~= "" then
    digits = digits:sub(1, -2)
    if initialCount and not prefix and digits == "" then gfx.quit(); return true end
    return
  end
  if key == 8 and #history > 0 then
    local previous = table.remove(history)
    if picker then
      entries = previous
      hints(entries)
    else
      entries, digits, prefix, operator = previous.entries, previous.digits, previous.prefix, previous.operator
    end
    page = 0
    return
  end
  if key <= 0 or key >= 128 then return end
  local char = string.char(key)
  if not picker and char:match("%d") then
    if (digits ~= "" or char ~= "0") and #counted(entries) > 0 then
      local nextCount = tonumber(digits .. char) * (prefix or 1)
      if nextCount > 99999 then
        gfx.quit()
        r.ShowMessageBox("Maximum count is 99999.", title, 0)
        return true
      end
      digits = digits .. char
    end
    return
  end
  if char == "[" or char == "]" then
    page = (page + (char == "]" and 1 or -1)) % math.ceil(#entries / pageSize)
    return
  end
  if picker then
    local matches = {}
    for _, entry in ipairs(entries) do
      if entry.key == char:lower() or (numbered and tonumber(char) == (entry.index + 1) % 10) then
        matches[#matches + 1] = entry
      end
    end
    if #matches == 1 then
      gfx.quit()
      local item = matches[1]
      if item.file or item.fx then execute(item) else choose(item) end
      return true
    elseif #matches > 1 then
      history[#history + 1] = entries
      entries, page = matches, 0
      hints(entries)
    end
  else
    for _, entry in ipairs(visible()) do
      if char == entry.key then
        if entry.children then
          history[#history + 1] = {entries = entries, digits = digits, prefix = prefix, operator = operator}
          if digits ~= "" then prefix = count() end
          digits, operator = "", entry.operator or operator
          entries, page = entry.children, 0
          return
        end
        gfx.quit()
        if entry.picker then
          title = entry.label
          return not start(entry.picker)
        end
        run(entry)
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
