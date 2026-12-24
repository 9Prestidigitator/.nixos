-- Session-only data. Store the resolved operation, never a track/item pointer
-- or a string of keystrokes that could select a different picker result.
local r = reaper
local section = "which-key-repeat"
local fields = {"label", "command", "motion", "count", "target", "edge", "extendView",
  "visualMode", "restore", "fx", "file", "fxKind", "fxID", "instance", "trackGUID"}
local function save(entry, operator, count, counted)
  local function put(key, value)
    r.SetExtState(section, key, value and tostring(value) or "", false)
  end
  for _, key in ipairs(fields) do put(key, entry[key]) end
  put("operator", operator)
  put("objectMenu", entry.objectMenu)
  put("around", entry.around)
  put("verticalOnly", entry.verticalOnly)
  put("prefix", counted and count)
end

local function recall()
  local function get(key)
    local value = r.GetExtState(section, key)
    if value ~= "" then return value end
    return nil
  end
  if not get("label") then return end
  local entry = {}
  for _, key in ipairs(fields) do entry[key] = get(key) end
  entry.objectMenu = get("objectMenu") ~= nil
  entry.around = get("around") ~= nil
  entry.verticalOnly = get("verticalOnly") ~= nil
  return entry, get("operator"), tonumber(get("prefix"))
end
return {save = save, recall = recall}
