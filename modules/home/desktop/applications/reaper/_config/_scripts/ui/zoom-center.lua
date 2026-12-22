local mouse = reaper.SNM_GetIntConfigVar("zoommode", 0) ~= 3
local horizontal = mouse and "MOUSECUR" or "EDITPLAYCUR"
local vertical = mouse and "TRACKMOUSECUR" or "LASTSELTRACK"
reaper.Main_OnCommand(reaper.NamedCommandLookup("_WOL_SETHZOOMC_" .. horizontal), 0)
reaper.Main_OnCommand(reaper.NamedCommandLookup("_WOL_SETVZOOMC_" .. vertical), 0)
