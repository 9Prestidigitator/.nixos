{
  bindings,
  whichKey,
  motions,
}: let
  inherit (bindings) action submenu repeatable plugin cockos picker recall;
  trackEntries = [
    (action ";" "Group under compact parent" "_RS_group_tracks")
    (submenu "c" "Lanes and comping" [
      (action "a" "Enable lanes and start a new comp" "_custom_start_comp")
      (action "d" "Delete lanes without media" 42689)
      (action "D" "Delete lanes without comp areas, including media" 42690)
      (action "e" "Delete empty comp areas" 42954)
      (action "j" "Play only next lane" 42482)
      (action "k" "Play only previous lane" 42481)
      (action "n" "Add empty lane at bottom" 42647)
      (action "s" "Toggle big/small lanes" 42704)
      (action "v" "Toggle collapsed lanes" 42638)
      (action "x" "Stop comping" 42692)
    ])
    (action "i" "Routing and I/O" 40293)
    (action "m" "Toggle mute" "_RS_toggle_mute")
    (action "M" "Toggle exclusive mute" "_RS_toggle_exclusive_mute")
    (repeatable (picker "q" "Find track template" "templates"))
    (action "r" "Rename last track" 40696)
    (action "s" "Toggle solo" "_RS_toggle_solo")
    (action "S" "Toggle exclusive solo" "_RS_toggle_exclusive_solo")
    (repeatable (action "t" "New empty track" 40001))
    (repeatable (action "T" "New track above" "_SWS_INSRTTRKABOVE"))
  ];
  trackTemplates = whichKey "track-templates" "Tracks" trackEntries;

  plugins = whichKey "plugins" "Plugins" [
    (picker "b" "Toggle FX bypass" "bypass")
    (picker "d" "Toggle FX offline" "offline")
    (picker "D" "Delete FX" "delete")
    (action "f" "Open selected FX chains" "_RS_open_track_fx")
    (submenu "i" "Insert plugin" insertPlugin)
    (picker "m" "Move plugin" "move")
    (picker "o" "Toggle Track FX Windows" "fx")
    (action "p" "Append FX chain to selected tracks" "_S&M_COPYFXCHAIN10")
    (action "y" "Yank FX chain" "_S&M_COPYFXCHAIN5")
  ];

  insertPlugin = [
    (cockos "c" "ReaComp")
    (cockos "d" "ReaDelay")
    (cockos "e" "ReaEQ")
    (cockos "g" "ReaGate")
    (plugin "G" "Global Sampler" "JS: Global Sampler")
    (action "i" "Open FX browser" 40271)
    (plugin "j" "JS Inflator" "VST3: JS Inflator (yg331)")
    (picker "q" "Find installed FX" "plugins")
    (cockos "r" "ReaVerbate")
    (cockos "R" "ReaVerb")
    (plugin "s" "Serum 2" "VST3i: Serum 2 (Xfer Records)")
    (plugin "S" "Serum 2 FX" "VST3: Serum 2 FX (Xfer Records)")
    (cockos "t" "ReaTune")
    (plugin "T" "TONE3000" "VST3: TONE3000 (TONE3000)")
  ];

  items = whichKey "items" "Items" [
    (action "e" "Edit MIDI items at cursor" "_RS_edit_midi_at_cursor")
    (action "m" "Insert MIDI on selected tracks" "_RS_insert_midi")
    (action "p" "Selected item properties" 40009)
    (action "P" "Item properties at playhead" "_RS_item_properties_at_playhead")
    (action "s" "Split at playhead" "_RS_split_at_playhead")
    (action "x" "Reveal item source in file manager" "_RS_reveal_item_source")
  ];

  scriptsMenu = whichKey "scripts" "Scripts" [
    (action "/" "+ All shortcuts" "_RS_which_key_global")
    (submenu "c" "Track colors" [
      (action "c" "Random SWS palette color" "_SWS_TRACKRANDCOL")
      (action "g" "Gradient between tracks" "_RS_track_color_span")
      (action "p" "Paste track color" "_RS_paste_track_color")
      (action "y" "Copy track color" "_RS_copy_track_color")
    ])
    (action "e" "Open project directory" "_RS_open_project_directory")
    (action "i" "Render selected DIs" "_RS_render_di")
    (action "s" "Separate item into stems" "_RS_separate_stems")
    (action "v" "Toggle mouse-centered zoom" "_RS_zoom_center")
    (submenu "w" "Windows" windows)
    (submenu "x" "Export" [
      (action "b" "Export and open in Bitwig" "_RS_export_bitwig")
      (action "d" "Export DAWproject" "_RS_export_dawproject")
      (action "l" "Export Logic project" "_RS_export_logic")
    ])
  ];

  goTo = whichKey "go-to" "Go to" goEntries;
  goEntries =
    motions.go
    ++ [
      (recall "i" "Restore item selection" "items")
      (recall "l" "Restore loop selection" "loop")
      (action "n" "New Project Tab" 40859)
      (action "p" "Preferences" 40016)
      (picker "q" "Find track" "tracks")
      (action "t" "Next Project Tab" 40861)
      (action "T" "Previous Project Tab" 40862)
      (recall "v" "Restore time selection" "time")
      (recall "V" "Restore track selection" "tracks")
      (submenu "w" "Project tabs" [
        (action "c" "New project tab" 40859)
        (action "n" "Move project tab right" 3243)
        (picker "o" "Open recent project in new tab" "projects")
        (action "p" "Move project tab left" 3242)
        (action "x" "Close project tab" 40860)
      ])
    ];

  windows = [
    (action "e" "Toggle Media Explorer" 50124)
    (action "g" "Snap/grid settings" 40071)
    (action "m" "Metronome settings" 40363)
    (action "r" "Render" 40015)
    (action "s" "Global Sampler" "_RS5f688cc3f0ccdcb59dbeec10cfae4545059b5f20")
    (action "t" "Tap Tempo" "_RSfc9d5d2c7b02b7984564819f689b3bbf279dae50")
    (action "u" "Undo history" 40072)
  ];

  record = whichKey "record" "Record" [
    (action "a" "Toggle arm on selected tracks" 9)
    (action "g" "Normal recording" 40252)
    (action "r" "Record" 1013)
    (action "t" "Time selection auto-punch" 40076)
  ];
in {
  inherit trackEntries trackTemplates plugins items scriptsMenu goTo goEntries record;
}
