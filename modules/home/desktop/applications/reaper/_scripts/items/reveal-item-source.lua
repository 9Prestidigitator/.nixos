local item = itemAtCursor(r.GetCursorPosition())
if not item and r.CountSelectedMediaItems(0) == 1 then item = r.GetSelectedMediaItem(0, 0) end
local take = item and r.GetActiveTake(item)
if not take then return end

-- Section and reversed takes wrap the original file source.
local source = r.GetMediaItemTake_Source(take)
while source do
  local parent = r.GetMediaSourceParent(source)
  if not parent then break end
  source = parent
end
local path = source and r.GetMediaSourceFileName(source)
if path and path ~= "" and r.file_exists(path) then r.CF_LocateInExplorer(path) end
