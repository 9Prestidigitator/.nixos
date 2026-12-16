local function trackFX(track)
  local items, used = {}, {}
  local formats = {VST=true, VST3=true, CLAP=true, JS=true, LV2=true, AU=true, DX=true}
  for index = 0, reaper.TrackFX_GetCount(track) - 1 do
    local _, name = reaper.TrackFX_GetFXName(track, index, "")
    local format, label = name:match("^([%w]+):%s*(.+)$")
    if not format or not formats[(format:gsub("i$", ""))] then
      label = name
    end
    local letter = label:lower():match("^[a-z]")
    if letter and used[letter] then letter = nil end
    if letter then used[letter] = true end

    local digit = index < 10 and tostring((index + 1) % 10) or ""
    local keys = digit .. (letter or "")
    if keys ~= "" then
      table.insert(items, {
        key = keys,
        hint = #keys == 2 and digit .. " / " .. letter or keys,
        label = label,
        index = index,
        track = track,
      })
    end
  end
  return items
end

local opening = entries.openTrackFX
if opening then
  local track = reaper.GetSelectedTrack(0, 0)
  if not track then
    reaper.ShowMessageBox("Select a track first.", title, 0)
    return
  end
  entries = trackFX(track)
  if #entries == 0 then
    reaper.ShowMessageBox("This track has no FX.", title, 0)
    return
  end
end

local function execute(entry)
  if entry.target then
    local count = reaper.CountTracks(0)
    if count == 0 then return end
    local index = entry.target == "first" and 0 or count - 1
    reaper.SetOnlyTrackSelected(reaper.GetTrack(0, index))
    reaper.Main_OnCommand(40914, 0) -- Set last touched track for subsequent navigation.
    reaper.Main_OnCommand(40913, 0) -- Scroll selection into view.
    return
  end

  if entry.armTrack then
    local track = reaper.GetSelectedTrack(0, 0)
    if not track then
      reaper.ShowMessageBox("Select a track first.", title, 0)
    elseif reaper.GetMediaTrackInfo_Value(track, "I_RECARM") == 0 then
      reaper.SetMediaTrackInfo_Value(track, "I_RECARM", 1)
      reaper.Undo_OnStateChange(entry.label)
    end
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

  if entry.index then
    if reaper.ValidatePtr2(0, entry.track, "MediaTrack*") then
      reaper.TrackFX_Show(entry.track, entry.index, 3)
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

local function draw()
  gfx.set(1, 1, 1, 1)
  for i, entry in ipairs(entries) do
    gfx.x, gfx.y = 16, 10 + (i - 1) * 28
    gfx.drawstr(entry.hint or entry.key)
    gfx.x = 66
    gfx.drawstr(entry.label)
  end
  gfx.set(0.7, 0.7, 0.7, 1)
  gfx.x, gfx.y = 16, 10 + #entries * 28
  gfx.drawstr("Esc   Cancel")
  gfx.update()
end

gfx.init("REAPER which-key - " .. title, opening and 460 or 320, 28 * (#entries + 1) + 16)
gfx.setfont(1, "sans-serif", 17)

-- Give the compositor time to focus the window on startup only.
local deadline = reaper.time_precise() + 1
local had_focus = false

local function listen()
  local focused = (gfx.getchar(65537) & 2) ~= 0
  if not focused and (had_focus or reaper.time_precise() >= deadline) then
    gfx.quit()
    return
  end

  if focused then
    had_focus = true
    local key = gfx.getchar()
    if key == -1 or key == 27 then
      gfx.quit()
      return
    end

    local char = key > 0 and key < 128 and string.char(key)
    if opening and char then char = char:lower() end
    for _, entry in ipairs(entries) do
      if char and entry.key:find(char, 1, true) then
        gfx.quit()
        execute(entry)
        return
      end
    end
  end

  draw()
  reaper.defer(listen)
end

listen()
