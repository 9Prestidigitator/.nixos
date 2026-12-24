local picker, history, page = entries.picker, {}, 0
local numbered, pickerCount = false, nil
local finishKey
local function setFinishKey()
  for _, entry in ipairs(entries) do
    if entry.finish then finishKey = entry.key:byte() end
  end
end
if visual then setFinishKey() end
local columns = shortcutKey and 3 or 1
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
local moving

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
  local trackFX = kind == "fx" or kind == "bypass" or kind == "offline" or kind == "delete" or kind == "move"
  if (trackFX or kind == "plugins") and r.CountSelectedTracks(0) == 0 then
    return items, "Select a track first."
  end

  if kind == "projects" then
    local ini = io.open(r.get_ini_file(), "r")
    if not ini then return items, "Cannot read recent projects." end
    local recent = false
    for line in ini:lines() do
      if line:sub(1, 1) == "[" then
        if recent then break end
        recent = line == "[Recent]"
      elseif recent then
        local index, path = line:match("^recent(%d+)=(.+)$")
        if path and r.file_exists(path) then
          local folder, name = path:match("^(.*)/([^/]+)$")
          local label = name and (name .. "  ·  " .. folder) or path
          items[#items + 1] = {label = label, project = path, recent = tonumber(index)}
        end
      end
    end
    ini:close()
    table.sort(items, function(a, b) return a.recent > b.recent end)
  elseif kind == "templates" then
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
    local message = fxCandidates(items, kind)
    if message then return items, message end
  else
    for index = 0, r.CountTracks(0) - 1 do
      local tr = r.GetTrack(0, index)
      if visibleTrack(tr) then
        local _, name = r.GetTrackName(tr)
        items[#items + 1] = {label = name, track = tr}
      end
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
  local empty = {fx="No FX on selected tracks.", tracks="No tracks in project.",
    projects="No recent projects found.", plugins="No installed FX found.", templates="No track templates found."}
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

local function centerTrack(track)
  focusTrack(track)
  if not r.JS_Window_GetScrollInfo then return end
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
  if item.project then
    local current = r.EnumProjects(-1)
    r.Main_OnCommand(41929, 0) -- New tab without the default project template
    if r.EnumProjects(-1) ~= current then r.Main_openProject(item.project) end
    return
  end
  if picker == "tracks" then
    if r.ValidatePtr2(0, item.track, "MediaTrack*") then centerTrack(item.track) end
  else
    applyFX(item, picker)
  end
end

local function execute(entry)
  if entry.trackGUID or entry.fxKind then
    local kind = entry.fxKind or "tracks"
    for _, item in ipairs(candidates(kind)) do
      if entry.trackGUID and r.GetTrackGUID(item.track) == entry.trackGUID then return centerTrack(item.track) end
      if entry.fxKind and item.fxID == entry.fxID and item.instance == tonumber(entry.instance) then
        return applyFX(item, kind)
      end
    end
    return false
  end
  if entry.visualMode then
    local selection = beginVisual(entry.visualMode)
    return selection.move(entry, count(), entry.objectMenu, prefix ~= nil)
  end
  if entry.motion then return operate(operator, entry, count(), prefix ~= nil or digits ~= "") end

  if entry.restore then
    r.SetExtState("which-key", "restore:" .. tostring(r.EnumProjects(-1)), entry.restore, false)
    return
  end

  if entry.extendView then
    local left, right = r.GetSet_ArrangeView2(0, false, 0, 0)
    if entry.extendView == "start" then
      left = math.min(left, 0)
    else
      local finish = r.GetProjectLength(0)
      if finish > right then right = finish + (finish - left) * 0.01 end
    end
    r.GetSet_ArrangeView2(0, true, 0, 0, left, right)
    return
  end

  if entry.edge then
    local cursor = r.GetCursorPosition()
    local playing = (r.GetPlayState() & 1) ~= 0
    if playing then r.SetEditCurPos(r.GetPlayPosition(), false, false) end
    r.Main_OnCommand(entry.edge == "left" and 40222 or 40223, 0)
    if playing then r.SetEditCurPos(cursor, false, false) end
    return
  end

  if entry.target then
    if entry.target == "top" or entry.target == "bottom" then
      return focusViewTrack(entry.target, count())
    end
    focusTrack(numberedTrack(count() - 1))
    return
  end

  if entry.command == "_S&M_COPYFXCHAIN5" and r.CountSelectedTracks(0) ~= 1 then
    return r.ShowMessageBox("Select exactly one track to yank its FX chain.", title, 0)
  end
  if entry.command then
    local id = tonumber(entry.command) or reaper.NamedCommandLookup(entry.command)
    if id > 0 then
      if midiEditor then
        if r.MIDIEditor_GetActive() == midiEditor then r.MIDIEditor_OnCommand(midiEditor, id) end
      else
        r.Main_OnCommand(id, 0)
      end
    else
      reaper.ShowMessageBox("Action not found: " .. entry.label, title, 0)
      return false
    end
    return
  end

  if entry.fx then return addFX(entry) end

  local path = reaper.GetResourcePath() .. "/TrackTemplates/" .. entry.file
  if reaper.file_exists(path) then
    reaper.Main_openProject(path)
  else
    reaper.ShowMessageBox("Template not found:\n" .. path, title, 0)
    return false
  end
end

local function perform(entry, n)
  if entry.count ~= "repeat" or n == 1 then return execute(entry) end
  if n > 100 and r.ShowMessageBox("Repeat " .. entry.label .. " " .. n .. " times?", title, 4) ~= 6 then return false end
  r.Undo_BeginBlock2(0)
  r.PreventUIRefresh(1)
  local ok, err = pcall(function()
    for _ = 1, n do execute(entry) end
  end)
  r.PreventUIRefresh(-1)
  r.Undo_EndBlock2(0, entry.label .. " ×" .. n, -1)
  r.UpdateArrange()
  if not ok then r.ShowMessageBox(err, title, 0); return false end
end

local function run(entry)
  local n, counted = count(), prefix ~= nil or digits ~= ""
  if entry.replay then
    local saved, op, amount = repetition.recall()
    if not saved then return end
    operator = op
    if not counted then n, counted = amount or 1, amount ~= nil end
    prefix, digits = counted and n or nil, ""
    entry = saved
  end
  if perform(entry, n) ~= false and not midiEditor then
    repetition.save(entry, operator, n, counted)
  end
end

-- Reuse the count dispatcher and its operator engine without opening a window.
if initialCount == "repeat" then
  digits = ""
  run({replay = true})
  return
end

local function menuRows(menu)
  local rows = #menu
  for _, entry in ipairs(menu) do
    if entry.children then rows = math.max(rows, menuRows(entry.children)) end
  end
  return math.min(pageSize, rows)
end

local rowHeight, padding, headerHeight, footerHeight = 23, 5, 29, 29
local colors = {
  key = 0x9fc5bc, label = 0xdcdcdc, muted = 0x999999, rule = 0x292929,
}

local function color(rgb)
  gfx.set((rgb >> 16) / 255, ((rgb >> 8) & 255) / 255, (rgb & 255) / 255, 1)
end

local function height(rows)
  return headerHeight + padding * 2 + rows * rowHeight + footerHeight
end

local deadline, window, lastRows
local function resize(rows, width)
  if not window or not r.JS_Window_IsWindow(window) then return false end
  local ok, x, y, right, bottom = r.JS_Window_GetRect(window)
  if not ok then return false end
  local w = math.abs(right - x) + (width and width - gfx.w or 0)
  local h = math.abs(bottom - y) + height(rows) - gfx.h
  r.JS_Window_Resize(window, w, h)
  lastRows = rows
  return true
end

local function start(kind)
  picker = kind
  if picker then
    local message
    entries, message = candidates(kind)
    if #entries == 0 then
      if lastRows then gfx.quit() end
      r.ShowMessageBox(message, title, 0)
      return false
    end
    hints(entries)
  end
  local name = "REAPER which-key - " .. title
  local rows = math.ceil(menuRows(entries) / columns)
  if lastRows then
    -- Keep the focused window and its input queue when entering a picker.
    if resize(rows, 480) then
      r.JS_Window_SetTitle(window, name)
    else
      pageSize = math.min(pageSize, lastRows)
    end
    return true
  end
  lastRows = rows
  gfx.init(name, shortcutKey and columns * 320 or picker and 480 or 316, height(lastRows))
  window = r.JS_Window_Resize and r.JS_Window_Find(name, true)
  gfx.setfont(1, fontFace, 17)
  gfx.setfont(2, fontFace, 17, string.byte("b"))
  gfx.setfont(3, fontFace, 15)
  deadline = r.time_precise() + 1
  return true
end

-- Keep the focused Scripts window alive across //, including queued keystrokes.
local scriptsMenu
local function switchOverview()
  if not window or not r.JS_Window_IsWindow(window) then return false end
  local width
  if scriptsMenu then
    title, entries, pageSize = scriptsMenu.title, scriptsMenu.entries, scriptsMenu.pageSize
    scriptsMenu, shortcutKey, columns, width = nil, nil, 1, 316
  else
    scriptsMenu = {title = title, entries = entries, pageSize = pageSize}
    entries, shortcutKey = loadOverview()
    title, columns, pageSize = "All shortcuts", 3, #entries
    width = columns * 320
  end
  local rows = math.ceil(menuRows(entries) / columns)
  if not resize(rows, width) then return false end
  r.JS_Window_SetTitle(window, "REAPER which-key - " .. title)
  return true
end

local function text(value, font, tint, x, y, right, align)
  gfx.setfont(font)
  color(tint)
  gfx.x, gfx.y = x, y
  gfx.drawstr(value, 4 | (align or 0), right, y + rowHeight)
end

local function header(total, right)
  local caption = title
  if not picker then
    for _, level in ipairs(history) do
      caption = caption == "Count" and level.label or caption .. "  ›  " .. level.label
    end
  end
  local info
  if moving then
    info = "k up    j down    Enter done"
  elseif prefix or digits ~= "" then
    info = "×" .. count()
  elseif visual then
    info = visual.side()
  elseif picker then
    info = total .. (total == 1 and " match" or " matches")
  end
  local limit = right
  if info then
    text(info, 3, colors.muted, 12, 3, right, 2)
    limit = right - gfx.measurestr(info) - 10
  end
  text(caption, 2, colors.label, 12, 3, limit)
  color(colors.rule)
  gfx.line(12, headerHeight, right, headerHeight)
end

local function draw()
  local choices = visible()
  local offset = page * pageSize
  local total = math.min(pageSize, #choices - offset)
  local rows = math.ceil(total / columns)
  if rows ~= lastRows then resize(rows) end
  local divider = numbered and 72 or 40
  if not picker then
    for _, entry in ipairs(choices) do
      if #entry.key > 1 then divider = 54; break end
    end
  end
  local right = gfx.w - 12
  color(0x000000)
  gfx.rect(0, 0, gfx.w, gfx.h, true)
  header(#choices, right)
  for i = 1, total do
    local left = math.floor((i - 1) / rows) * gfx.w / columns
    local entry = choices[offset + i]
    local y = headerHeight + padding + ((i - 1) % rows) * rowHeight
    if numbered then
      text(tostring((entry.index + 1) % 10), 2, colors.muted, 4, y, 30, 1)
      text("/", 3, colors.muted, 30, y, 39, 1)
    end
    local split = left + (shortcutKey and 68 or divider)
    local key = entry.key
    if moving then key = entry.targets[1].guid == moving.guid and ">" or "" end
    text(key, 2, colors.key, left + (numbered and 43 or 3), y, split - 3, 1)

    local branch = entry.children or entry.picker
    local label = (branch and "+ " or "") .. entry.label
    local status = entry.status or ""
    if picker == "plugins" then
      local name, format = label:match("^(.*)  ·  (.+)$")
      if format then label, status = name, format end
    end
    local limit = left + gfx.w / columns - 12
    if status ~= "" then
      text(status, 3, colors.muted, divider, y, right, 2)
      limit = right - gfx.measurestr(status) - 10
    end
    text(label, 1, colors.label, split + 4, y, limit)
  end

  local bottom = headerHeight + padding * 2 + rows * rowHeight
  color(colors.rule)
  gfx.line(12, bottom, right, bottom)
  local y = bottom + 4
  text("Esc", 3, colors.label, 12, y, 44)
  text((visual or moving) and "Done" or "Cancel", 3, colors.muted, 43, y, 98)
  if shortcutKey then
    text("Press a key or click a row    ·    + menu    ·    C Ctrl    A Alt    S Shift", 3, colors.muted, 112, y, right)
  end
  if digits ~= "" or #history > 0 then
    text("Backspace", 3, colors.label, 105, y, 182)
    text(digits ~= "" and "Digit" or "Back", 3, colors.muted, 184, y, 228)
  end
  if #choices > pageSize then
    text("[ ]    " .. (page + 1) .. " / " .. math.ceil(#choices / pageSize), 3, colors.muted, 228, y, right, 2)
  end
  gfx.update()
end

local midiFocus = midiEditor and r.JS_Window_GetFocus and r.JS_Window_GetFocus()
local function closeMenu()
  gfx.quit()
  if midiFocus and r.JS_Window_IsWindow(midiFocus) and r.MIDIEditor_GetActive() == midiEditor then
    r.JS_Window_SetFocus(midiFocus)
  end
end

-- Dispatch the original REAPER action so each branch keeps its own state,
-- including numeric prefixes, operators and visual selections.
local function overview(key)
  local chord = shortcutKey(key)
  if key == -1 or (key == 27 and not chord) then
    closeMenu()
    return true
  end
  if (gfx.mouse_wheel or 0) ~= 0 then
    r.CSurf_OnScroll(0, gfx.mouse_wheel > 0 and -1 or 1)
    gfx.mouse_wheel = 0
  end
  if (gfx.mouse_cap or 0) & 1 ~= 0 then
    local row = math.floor((gfx.mouse_y - headerHeight - padding) / rowHeight)
    local col = math.floor(gfx.mouse_x * columns / gfx.w)
    if row >= 0 and row < lastRows and col >= 0 and col < columns then
      local entry = entries[col * lastRows + row + 1]
      chord = entry and (entry.commands and "1" or entry.key)
    end
  end
  if not chord or chord == "Wheel" then return end
  for _, entry in ipairs(entries) do
    local command = entry.commands and entry.commands[tonumber(chord)]
    if command then
      closeMenu()
      execute({command = command, label = entry.label})
      return true
    end
    if entry.key == chord then
      if scriptsMenu and chord == "/" and switchOverview() then return end
      closeMenu()
      execute(entry)
      return true
    end
  end
end

local lastVisual
local function rememberVisual()
  if lastVisual then
    repetition.save(lastVisual.entry, nil, lastVisual.count, lastVisual.counted)
  end
end

local function handle(key)
  if shortcutKey then return overview(key) end
  if key == -1 or key == 27 or (visual and (key == 13 or key == finishKey)) then
    if visual and (key == 13 or key == finishKey) then rememberVisual() end
    closeMenu()
    return true
  end
  if moving then
    if key == 13 then closeMenu(); return true end
    if key ~= 106 and key ~= 107 then return end
    if r.CountSelectedTracks(0) ~= 1 or not validFX(moving) then closeMenu(); return true end
    local dest = moving.index + (key == 106 and 1 or -1)
    if dest < 0 or dest >= r.TrackFX_GetCount(moving.track) then return end
    r.TrackFX_CopyToTrack(moving.track, moving.index, moving.track, dest, true)
    moving.index = dest
    r.Undo_OnStateChange("Move plugin")
    entries = candidates("move")
    numbered = false
    page = math.floor(dest / pageSize)
    return
  end
  -- gfx reports Ctrl+h as Backspace and Alt+letters as 256 + uppercase ASCII.
  local mods = gfx.mouse_cap or 0
  local chord
  if not picker then
    if (mods & 4) ~= 0 and (key == 8 or key == 104) then chord = (mods & 8) ~= 0 and "C-H" or "C-h"
    elseif key == 5 or ((mods & 4) ~= 0 and key == 101) then chord = "C-e"
    elseif key == 25 or ((mods & 4) ~= 0 and key == 121) then chord = "C-y"
    elseif key == 12 or ((mods & 4) ~= 0 and key == 108) then chord = (mods & 8) ~= 0 and "C-L" or "C-l"
    elseif key == 330 or ((mods & 16) ~= 0 and key == 106) then chord = "A-j"
    elseif key == 331 or ((mods & 16) ~= 0 and key == 107) then chord = "A-k" end
  end
  if not chord and key == 8 and not picker and digits ~= "" then
    digits = digits:sub(1, -2)
    if initialCount and not prefix and digits == "" then closeMenu(); return true end
    return
  end
  if not chord and key == 8 and #history > 0 then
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
  if not chord and (key <= 0 or key >= 128) then return end
  local char = chord or string.char(key)
  -- A leading zero is a motion. Subsequent zeros extend the count.
  if not picker and char:match("^%d$") and (digits ~= "" or char ~= "0") then
    if #counted(entries) > 0 then
      local nextCount = tonumber(digits .. char) * (prefix or 1)
      if nextCount > 99999 then
        closeMenu()
        r.ShowMessageBox("Maximum count is 99999.", title, 0)
        return true
      end
      digits = digits .. char
    end
    return
  end
  if picker and (char == "[" or char == "]") then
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
      local item = matches[1]
      if picker == "move" then
        moving = item.targets[1]
        if r.CountSelectedTracks(0) ~= 1 or not validFX(moving) then closeMenu(); return true end
        entries = candidates("move")
        history, numbered = {}, false
        page = math.floor(moving.index / pageSize)
        return
      end
      closeMenu()
      if item.file or item.fx then
        item.count = pickerCount
        run(item)
      else
        choose(item)
        if picker == "tracks" then
          repetition.save({label = item.label, trackGUID = r.GetTrackGUID(item.track)})
        elseif item.fxID then
          repetition.save({label = item.label, fxKind = picker, fxID = item.fxID, instance = item.instance})
        end
      end
      return true
    elseif #matches > 1 then
      history[#history + 1] = entries
      entries, page = matches, 0
      hints(entries)
    end
  else
    for _, entry in ipairs(visible()) do
      if char == entry.key then
        if entry.visual then
          prefix, digits, initialCount = count(), "", nil
          entries, history, page = entry.children, {}, 0
          title, visual = entry.label, beginVisual(entry.visual)
          visual.exitAfterMotion = true
          pageSize = math.max(pageSize, #entries)
          setFinishKey()
          return
        end
        if entry.children then
          history[#history + 1] = {
            entries = entries, digits = digits, prefix = prefix, operator = operator, label = entry.label, objectMenu = entry.objectMenu,
          }
          if digits ~= "" then prefix = count() end
          digits, operator = "", entry.operator or operator
          entries, page = entry.children, 0
          return
        end
        if visual and entry.motion then
          local counted = prefix ~= nil or digits ~= ""
          local object = history[1] and history[1].objectMenu
          visual.move(entry, count(), object, counted)
          entry.visualMode, entry.objectMenu = visual.target.motion, object
          lastVisual = {entry = entry, count = count(), counted = counted}
          if visual.exitAfterMotion then rememberVisual(); closeMenu(); return true end
          if #history > 0 then entries, history = history[1].entries, {} end
          digits, prefix, page = "", nil, 0
          return
        end
        if entry.command == "_RS_which_key_global" and loadOverview then
          if switchOverview() then return end
          -- Without window resizing, let the old window finish closing first.
          closeMenu()
          r.defer(function() execute(entry) end)
          return true
        end
        if entry.picker then
          -- Freeze the repeat count before digits take on their picker meaning.
          if digits ~= "" then prefix = count() end
          digits, history, page = "", {}, 0
          title, pickerCount = entry.label, entry.count
          return not start(entry.picker)
        end
        closeMenu()
        if visual and entry.apply then
          if operate(entry.apply, visual.target, 1) ~= false then repetition.save(visual.target, entry.apply) end
          return true
        end
        run(entry)
        return true
      end
    end
  end
end

local function listen()
  if visual and visual.project ~= r.EnumProjects(-1) then gfx.quit(); return end
  local focused = (gfx.getchar(65537) & 2) ~= 0
  if focused then
    deadline = nil
    if handle(gfx.getchar()) then return end
  else
    -- Window resizing can briefly interrupt focus on macOS. Never consume
    -- input while another window has focus, and dismiss on sustained blur.
    local now = r.time_precise()
    deadline = deadline or (now + 0.15)
    if now >= deadline then gfx.quit(); return end
  end
  draw()
  r.defer(listen)
end

if start(picker) then listen() end
