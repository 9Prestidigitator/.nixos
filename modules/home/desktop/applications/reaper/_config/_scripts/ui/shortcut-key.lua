-- Translate gfx key codes into the same notation as _shortcuts.nix.
return function(key)
  local mods = gfx.mouse_cap or 0
  local ctrl, shift, alt = mods & 4 ~= 0, mods & 8 ~= 0, mods & 16 ~= 0
  if key == 27 then return ctrl and "C-Esc" or shift and "S-Esc" or nil end
  if key == 8 and not ctrl then return end
  if key == 9 then return ctrl and (shift and "C-S-Tab" or "C-Tab") or "Tab" end
  if key == 26163 then return "F3" end
  if key >= 1 and key <= 26 then
    key, ctrl = key + 64, true
  elseif key >= 257 and key <= 282 then
    key, ctrl, alt = key - 192, true, true
  elseif key >= 321 and key <= 346 then
    key, alt = key - 256, true
  elseif key < 32 or key > 126 then
    return
  end
  local char = string.char(key)
  if ctrl or alt then char = shift and char:upper() or char:lower() end
  return (ctrl and "C-" or "") .. (alt and "A-" or "") .. char
end
