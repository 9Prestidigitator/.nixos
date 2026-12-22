local r = reaper
r.Main_OnCommand(42406, 0) -- Clear razor edits
r.Main_OnCommand(r.NamedCommandLookup("_SWS_UNSELALL"), 0) -- Items, tracks and envelope points
r.SetTrackSelected(r.GetMasterTrack(0), false)
r.Main_OnCommand(r.NamedCommandLookup("_XENAK_REMOVETIMESEL"), 0)
