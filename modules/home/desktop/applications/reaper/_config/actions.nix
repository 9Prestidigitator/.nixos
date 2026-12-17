{
  config,
  lib,
  pkgs,
  reaperActions,
  ...
}: let
  trackEntries = [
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
    (repeatable (template "g" "Guitar Template" "rec_guitar.RTrackTemplate"))
    (repeatable (template "G" "Guitar Template (432 Hz)" "rec_guitar_432.RTrackTemplate"))
    (action "m" "Group under compact parent" "_RS_group_tracks")
    (repeatable (picker "q" "Find track template" "templates"))
    (action "r" "Rename last track" 40696)
    (repeatable (action "t" "New empty track" 40001))
    (repeatable (action "T" "New track above" "_SWS_INSRTTRKABOVE"))
  ];
  trackTemplates = whichKey "track-templates" "Tracks" trackEntries;

  # A count repeats ordinary actions, but operators resolve one range before editing.
  repeatable = entry: entry // {count = "repeat";};
  motions = map repeatable [
    (action "b" "Previous item" "_${previousItem.commandId}")
    (action "B" "Previous group start" "_${previousGroup.commandId}")
    (action "e" "Item end" "_${itemEnd.commandId}")
    (action "E" "Group end" "_${endingGroup.commandId}")
    (action "h" "Grid left" "_${gridLeft.commandId}")
    (action "H" "Back one measure" 40840)
    (action "j" "Next track" "_${nextTrack.commandId}")
    (action "J" "Extend selection down" "_${extendDown.commandId}")
    (action "k" "Previous track" "_${previousTrack.commandId}")
    (action "K" "Extend selection up" "_${extendUp.commandId}")
    (action "l" "Grid right" "_${gridRight.commandId}")
    (action "L" "Forward one measure" 40839)
    (action "w" "Next item" "_${nextItem.commandId}")
    (action "W" "Next group start" "_${nextGroup.commandId}")
  ];
  shortcut = key:
    if key == lib.toUpper key
    then "Shift+${key}"
    else lib.toUpper key;

  operators = [
    {
      key = "s";
      name = "selection";
      label = "Split and select";
    }
    {
      key = "y";
      name = "yank";
      label = "Yank";
    }
    {
      key = "d";
      name = "delete";
      label = "Delete";
    }
    {
      key = "c";
      name = "change";
      label = "Change";
    }
  ];
  objects = [
    (motion "b" "Beat" "beat")
    (target "f" "Folder" "folder")
    (motion "g" "Grid division" "grid")
    (target "l" "Loop selection" "loop")
    (motion "m" "Measure" "measure")
    (target "p" "Project" "project")
    (motion "r" "Region" "region")
    (target "s" "Time selection" "range")
    (target "t" "Track" "track")
    (motion "w" "Item" "item")
    (motion "W" "Touching items" "group")
  ];
  target = key: label: motion: {inherit key label motion;};
  motion = key: label: name: (target key label name) // {count = "motion";};
  objectMenus = [
    (submenu "i" "Inside" objects)
    (submenu "a" "Around" (map (entry: entry // {around = true;}) objects))
  ];
  timelineMotions = [
    (target "$" "To last item end" "last")
    (target "^" "To first item start" "first")
    (motion "C-h" "Back half a grid division" "fineLeft")
    (motion "C-l" "Forward half a grid division" "fineRight")
    (motion "b" "To previous item start" "previous")
    (motion "B" "To previous group start" "previousGroup")
    (motion "e" "To item end" "ending")
    (motion "E" "To group end" "endingGroup")
    (motion "h" "To previous grid line" "left")
    (motion "H" "Back one measure" "prevMeasure")
    (motion "l" "To next grid line" "right")
    (motion "L" "Forward one measure" "nextMeasure")
    (motion "w" "To next item start" "next")
    (motion "W" "To next group start" "nextGroup")
  ];
  trackMotions = visualMode: [
    (submenu "g" "Go to" ([(motion "g" "First track / track number" "trackFirst")]
        ++ lib.optional visualMode (motion "G" "Add last or numbered track" "jumpTrack")))
    (motion "G" "Last track / track number" "trackLast")
    (motion "j" "Through track below" "trackDown")
    (motion "k" "Through track above" "trackUp")
  ];
  visual = whichKey "visual" "Visual selection" (visualEntries "v");
  visualLoop = whichKey "visual-loop" "Visual loop" (visualEntries "V");
  visualEntries = key:
    objectMenus
    ++ timelineMotions
    ++ trackMotions true
    ++ [
      (motion "A-j" "Skip tracks down" "skipDown")
      (motion "A-k" "Skip tracks up" "skipUp")
      (target "o" (
        if key == "V"
        then "Swap loop edge"
        else "Swap time edge"
      ) "swap")
      (target "O" "Swap track edge" "swapTracks")
      (target "[" "Edit start" "startEdge")
      (target "]" "Edit end" "endEdge")
      {
        inherit key;
        label =
          if key == "V"
          then "Finish loop"
          else "Finish selection";
        finish = true;
      }
    ]
    ++ map (op: {
      inherit (op) key label;
      apply = op.name;
    })
    operators;
  rangeMotions = [
    (target "(" "To time selection start" "rangeStart")
    (target ")" "To time selection end" "rangeEnd")
    (target "t" "Inside time selection" "range")
  ];
  operatorEntries = op:
    objectMenus
    ++ timelineMotions
    ++ rangeMotions
    ++ (
      if op.key == "d"
      then [(motion "d" "Cut current track" "cutTrack")] ++ trackMotions false
      else [(target op.key "Whole items at cursor" "whole")]
    )
    ++ lib.optionals (op.key == "s") (map (entry: entry // {key = lib.toLower entry.key;})
      (builtins.filter (entry: builtins.elem entry.key ["J" "K"]) motions));
  operatorMenus = map (op: whichKey op.name op.label (operatorEntries op)) operators;

  countMenu = whichKey "count" "Count" (motions
    ++ map (op: (submenu op.key op.label (operatorEntries op)) // {operator = op.name;}) operators
    ++ [
      (repeatable (action "C-h" "Back half a grid division" "_${fineLeft.commandId}"))
      (repeatable (action "C-H" "Jog left one pixel" "_custom_jog_left"))
      (repeatable (action "C-l" "Forward half a grid division" "_${fineRight.commandId}"))
      (repeatable (action "C-L" "Jog right one pixel" "_custom_jog_right"))
      ((submenu "z" "View" viewEntries) // {operator = "view";})
      ((submenu "v" "Visual selection" (visualEntries "v")) // {visual = "range";})
      ((submenu "V" "Visual loop" (visualEntries "V")) // {visual = "loop";})
      (submenu "t" "Tracks" trackEntries)
      (submenu "g" "Go to" goEntries)
    ]);
  countScripts = map (digit: {
    path = "User/count-${digit}.lua";
    commandId = "RS_count_${digit}";
    description = "Which-key: count ${digit}";
    source = pkgs.writeText "count-${digit}.lua" ''
      assert(loadfile("${countMenu.source}"))("${digit}")
    '';
  }) (map toString (lib.range 1 9));

  plugins = whichKey "plugins" "Plugins" [
    (picker "b" "Toggle FX bypass" "bypass")
    (picker "d" "Toggle FX offline" "offline")
    (picker "D" "Delete FX" "delete")
    (submenu "i" "Insert plugin" insertPlugin)
    (picker "o" "Toggle Track FX Windows" "fx")
  ];

  insertPlugin = [
    (cockos "c" "ReaComp")
    (cockos "d" "ReaDelay")
    (cockos "e" "ReaEQ")
    (cockos "g" "ReaGate")
    (plugin "G" "Global Sampler" "JS: Global Sampler")
    (plugin "i" "JS Inflator" "VST3: JS Inflator (yg331)")
    (action "p" "Open FX browser" 40271)
    (picker "q" "Find installed FX" "plugins")
    (cockos "r" "ReaVerbate")
    (cockos "R" "ReaVerb")
    (plugin "s" "Serum 2" "VST3i: Serum 2 (Xfer Records)")
    (plugin "S" "Serum 2 FX" "VST3: Serum 2 FX (Xfer Records)")
    (cockos "t" "ReaTune")
    (plugin "T" "TONE3000" "VST3: TONE3000 (TONE3000)")
  ];

  items = whichKey "items" "Items" [
    (action "e" "Edit MIDI item at cursor" "_RS_edit_midi_at_cursor")
    (action "m" "Insert MIDI on selected tracks" "_RS_insert_midi")
    (action "p" "Selected item properties" 40009)
    (action "P" "Item properties at playhead" "_RS_item_properties_at_playhead")
    (action "s" "Split at playhead" 40012)
  ];

  # MIDI editor actions use section 32060, even when their IDs overlap main actions.
  midiMenu = name: title: entries:
    (whichKey "midi-${name}" title entries)
    // {
      section = reaperActions.sections.midiEditor;
      commandId = "RS7d3c_which_key_${name}";
    };
  midiMenus = {
    G = midiMenu "grid" "MIDI grid" [
      (action "d" "Dotted" 41005)
      (repeatable (action "h" "Halve grid size" 40212))
      (repeatable (action "l" "Double grid size" 40210))
      (action "n" "Toggle snap" 1014)
      (action "s" "Straight" 41003)
      (action "t" "Triplet" 41004)
      (action "w" "Swing" 41006)
    ];
    I = midiMenu "edit" "Edit MIDI notes" [
      (action "d" "Duplicate events" 40882)
      (action "h" "Humanize notes" 40457)
      (action "j" "Join notes" 40456)
      (action "l" "Legato" 40405)
      (action "m" "Toggle mute" 40055)
      (action "p" "Event properties" 40004)
      (action "s" "Split notes" 40046)
      (action "S" "Split notes on grid" 40641)
    ];
    M = midiMenu "move" "Move MIDI notes" (map repeatable [
      (action "h" "Left one grid unit" 40183)
      (action "H" "Shorten by one grid unit" 40447)
      (action "j" "Down a semitone" 40178)
      (action "J" "Down an octave" 40180)
      (action "k" "Up a semitone" 40177)
      (action "K" "Up an octave" 40179)
      (action "l" "Right one grid unit" 40184)
      (action "L" "Lengthen by one grid unit" 40446)
    ]);
    Q = midiMenu "quantize" "Quantize MIDI" [
      (action "a" "Apply last settings" 40406)
      (action "e" "Snap starts and ends to grid" 40729)
      (action "g" "Snap note starts to grid" 40469)
      (action "q" "Quantize dialog" 40009)
      (action "u" "Unquantize" 40402)
    ];
    S = midiMenu "select" "Select MIDI notes" [
      (action "a" "All notes" 40003)
      (action "c" "Clear selection" 40214)
      (repeatable (action "h" "Previous note" 40414))
      (submenu "i" "Inside" [(action "s" "Notes in time selection" 40746)])
      (repeatable (action "l" "Next note" 40413))
      (action "p" "Same pitch" 40434)
      (action "s" "Nearest to edit cursor" 40425)
      (action "v" "Invert selection" 40501)
    ];
  };

  scriptsMenu = whichKey "scripts" "Scripts" [
    (submenu "c" "Track colors" [
      (action "c" "Random SWS palette color" "_SWS_TRACKRANDCOL")
      (action "g" "Gradient between tracks" "_RS_track_color_span")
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
  goEntries = [
    (repeatable (action "e" "Previous item end" "_${previousEnd.commandId}"))
    ((jump "g" "First track / track number" "first") // {count = "absolute";})
    (recall "l" "Restore loop selection" "loop")
    (action "n" "New Project Tab" 40859)
    (action "p" "Preferences" 40016)
    (picker "q" "Find track" "tracks")
    (action "t" "Next Project Tab" 40861)
    (action "T" "Previous Project Tab" 40862)
    (recall "v" "Restore time selection" "time")
    (recall "V" "Restore track selection" "tracks")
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
    (action "a" "Toggle Arm Track" 9)
    (action "g" "Normal recording" 40252)
    (action "r" "Record" 1013)
    (action "t" "Time selection auto-punch" 40076)
  ];

  view = whichKey "view" "View" viewEntries;
  viewEntries =
    objectMenus
    ++ trackMotions false
    ++ builtins.filter (entry: entry.key != "t") rangeMotions
    ++ builtins.filter (entry: !(builtins.elem entry.key ["^" "$" "b" "B" "e"])) timelineMotions
    ++ [
      {
        key = "^";
        label = "Show project start";
        extendView = "start";
      }
      {
        key = "$";
        label = "Show project end";
        extendView = "end";
      }
      (boundary "[" "Set loop start" "left")
      (boundary "]" "Set loop end" "right")
      (action "f" "Cycle track folder state" 1041)
      (target "b" "Active track at bottom" "alignBottom")
      (target "e" "Cursor at right edge" "alignRight")
      (submenu "m" "Fit timeline motion" (timelineMotions ++ rangeMotions))
      (target "s" "Cursor at left edge" "alignLeft")
      (target "S" "Fit selected items" "selectedItems")
      (target "t" "Active track at top" "alignTop")
      (target "z" "Center cursor and track" "center")
      (target "Z" "Fit selected tracks vertically" "selectedTracks")
      (action "n" "Toggle track height lock" 42336)
      (action "F" "Toggle follow playhead" 40036)
      (action "B" "Toggle continuous scrolling" 41817)
    ];

  recall = key: label: restore: {inherit key label restore;};
  jump = key: label: target: {inherit key label target;};
  picker = key: label: kind: {
    inherit key label;
    picker = kind;
  };
  boundary = key: label: edge: {inherit key label edge;};
  # Sort composed menus too, keeping shifted keys beside their lowercase bindings.
  sortBindings = lib.sort (a: b: let
    left = lib.toLower a.key;
    right = lib.toLower b.key;
  in
    if left == right
    then a.key > b.key
    else left < right);
  submenu = key: label: children: {
    inherit key label;
    children = sortBindings children;
  };
  action = key: label: command: {inherit key label command;};
  template = key: label: file: {inherit key label file;};
  plugin = key: label: fx: {inherit key label fx;};
  cockos = key: label: plugin key label "VST: ${label} (Cockos)";

  itemMotion = motion: description: {
    inherit description;
    path = "User/item-${motion}.lua";
    commandId = "RS_item_${motion}";
    source = pkgs.writeText "item-${motion}.lua" ''
      local r = reaper
      ${trackNavigation}
      local epsilon = 1e-8
      ${builtins.readFile ../_scripts/item-motion.lua}
      local track = activeTrack()
      if not track then return end
      local target = itemEdge({trackClips(track)}, "${motion}", r.GetCursorPosition(), 1)
      if target then r.SetEditCurPos(target, true, true) end
    '';
  };

  previousGroup = itemMotion "previousGroup" "Previous group start on current track";
  endingGroup = itemMotion "endingGroup" "Group end on current track";
  nextGroup = itemMotion "nextGroup" "Next group start on current track";
  nextItem = itemMotion "next" "Next item start on current track";
  previousItem = itemMotion "previous" "Previous item start on current track";
  previousEnd = itemMotion "previous_end" "Previous item end on current track";
  itemEnd = itemMotion "ending" "Current or next item end on current track";

  gridSteps = ''
    local r = reaper
    local epsilon = 1e-8
    ${builtins.readFile ../_scripts/grid-steps.lua}
  '';
  gridMotion = mode: direction: let
    name = "grid_${mode}_${direction}";
  in {
    path = "User/${name}.lua";
    commandId = "RS_${name}";
    description = "Grid: ${mode} ${direction}";
    source = pkgs.writeText "${name}.lua" ''
      local mode, direction = "${mode}", "${direction}"
      ${gridSteps}
      ${builtins.readFile ../_scripts/grid-motion.lua}
    '';
  };
  gridLeft = gridMotion "move" "left";
  gridRight = gridMotion "move" "right";
  fineLeft = gridMotion "fine" "left";
  fineRight = gridMotion "fine" "right";
  expandLeft = gridMotion "expand" "left";
  expandRight = gridMotion "expand" "right";
  expandFineLeft = gridMotion "expand_fine" "left";
  expandFineRight = gridMotion "expand_fine" "right";

  font = config.stylix.fonts.monospace.name or "monospace";

  stemModel = pkgs.fetchurl {
    name = "htdemucs_6s.safetensors";
    url = "https://huggingface.co/set-soft/audio_separation/resolve/939723568b2dca203e61cc7294317ba38549964f/Demucs/htdemucs_6s.safetensors";
    hash = "sha256-9W/mZvC786ZFdkhW7ZD4xd2M9EMLHZZJuU4p7EWqkFc=";
  };
  demucsCpu = pkgs.demucs-rs.overrideAttrs {
    cargoBuildFlags = ["--features=cpu"];
    cargoTestFlags = ["--features=cpu"];
  };
  stemWorker = pkgs.writeShellScript "reaper-stems" ''
    set -eu
    cd -- "$1"
    exec >separation.log 2>&1
    trap 'echo failed > status' EXIT
    export PATH="${lib.makeBinPath [pkgs.coreutils]}:$PATH"
    export XDG_CACHE_HOME="''${XDG_CACHE_HOME:-$HOME/.cache}/reaper-stems"
    mkdir -p "$XDG_CACHE_HOME/demucs-rs"
    ln -sfn ${stemModel} "$XDG_CACHE_HOME/demucs-rs/htdemucs_6s.safetensors"
    mode="$2"
    args=(-m htdemucs_6s --stems "$3" -o . mix.wav)
    failed="$XDG_CACHE_HOME/gpu-failed"
    # Skip Mesa's software Vulkan driver. The native CPU build is much faster.
    export VK_LOADER_DRIVERS_DISABLE="*lvp*''${VK_LOADER_DRIVERS_DISABLE:+,$VK_LOADER_DRIVERS_DISABLE}"

    if [[ "$mode" == Auto && -f "$failed" ]]; then
      echo "Skipping GPU after an earlier failure."
      mode=CPU
    fi
    if [[ "$mode" != CPU ]]; then
      echo "Trying GPU"
      if ${lib.getExe pkgs.demucs-rs} "''${args[@]}"; then
        rm -f -- "$failed"
      else
        touch "$failed"
        if [[ "$mode" == GPU ]]; then exit 1; fi
        echo "GPU failed. Retrying on CPU."
        mode=CPU
      fi
    fi
    if [[ "$mode" == CPU ]]; then
      echo "Using CPU"
      ${lib.getExe demucsCpu} "''${args[@]}"
    fi
    rm -- mix.wav
    trap - EXIT
    echo done > status
  '';

  logicWriter = pkgs.fetchzip {
    url = "https://codeload.github.com/jonkubis/LogicProFormatWriter/tar.gz/9e1e52a79f7c4c558020c1fa64cd4685a937babe";
    extension = "tar.gz";
    hash = "sha256-QyifvGZC6ZamKkiFwBRlW+i1kCaLtsZEyG1bcZDXfM0=";
  };
  projectConverter = import ../_scripts/project-converter.nix {inherit pkgs;};
  exportProject = mode: {
    path = "User/export-${mode}.lua";
    commandId = "RS_export_${mode}";
    description =
      if mode == "bitwig"
      then "Export and open in Bitwig"
      else "Export DAWproject";
    source = pkgs.writeText "export-${mode}.lua" ''
      local mode = "${mode}"
      local writer = "${projectConverter}"
      ${builtins.readFile ../_scripts/export-dawproject.lua}
    '';
  };
  exportLogic = pkgs.writeShellScript "export-logic" ''
    export PYTHONPATH=${logicWriter}
    exec ${lib.getExe pkgs.python3} -sB ${../_scripts/export-logic.py} "$@"
  '';

  trackNavigation = builtins.readFile ../_scripts/track-navigation.lua;
  moveTrack = name: direction: extend: {
    path = "User/${name}.lua";
    commandId = "RS_${name}";
    description = "Navigate visible tracks: ${name}";
    source = pkgs.writeText "${name}.lua" ''
      local r = reaper
      ${trackNavigation}
      local current = activeTrack() or visibleParent(r.GetSelectedTrack(0, 0))
      local index = current and trackIndex(current) or ${
        if direction == "trackDown"
        then "-1"
        else "r.CountTracks(0)"
      }
      local destination = trackDestination(index, "${direction}", 1)
      if destination ~= index then focusTrack(r.GetTrack(0, destination), ${lib.boolToString extend}) end
    '';
  };
  nextTrack = moveTrack "next_track" "trackDown" false;
  previousTrack = moveTrack "previous_track" "trackUp" false;
  extendDown = moveTrack "extend_down" "trackDown" true;
  extendUp = moveTrack "extend_up" "trackUp" true;
  itemAtCursor = ''
    local r = reaper
    ${trackNavigation}
    local function openItem(position, command, midiOnly)
      local track = activeTrack()
      if not track then return end
      for i = r.CountTrackMediaItems(track) - 1, 0, -1 do
        local item = r.GetTrackMediaItem(track, i)
        local start = r.GetMediaItemInfo_Value(item, "D_POSITION")
        if start <= position and position < start + r.GetMediaItemInfo_Value(item, "D_LENGTH") then
          local take = r.GetActiveTake(item)
          if not midiOnly or (take and r.TakeIsMIDI(take)) then
            r.SelectAllMediaItems(0, false)
            r.SetMediaItemSelected(item, true)
            r.UpdateArrange()
            r.Main_OnCommand(command, 0)
            return
          end
        end
      end
    end
  '';
  trackCursor = pkgs.writeText "track-cursor.lua" ''
    local r = reaper
    ${trackNavigation}
    ${builtins.readFile ../_scripts/selection-history.lua}
    ${builtins.readFile ../_scripts/track-numbers.lua}
    ${builtins.readFile ../_scripts/track-cursor.lua}
  '';
  editor = pkgs.writeText "reaper-operators.lua" ''
    ${gridSteps}
    ${builtins.readFile ../_scripts/item-motion.lua}
    ${builtins.readFile ../_scripts/motions.lua}
    ${trackNavigation}
    ${builtins.readFile ../_scripts/objects.lua}
    ${builtins.readFile ../_scripts/fit-project.lua}
    ${builtins.readFile ../_scripts/operators.lua}
  '';
  whichKey = name: title: entries: let
    visualMode =
      {
        visual = "range";
        visual-loop = "loop";
      }.${
        name
      } or null;
    isMidi = lib.hasPrefix "midi-" name;
    isOperator = name == "view" || builtins.any (op: op.name == name) operators;
  in {
    path = "User/which-key-${name}.lua";
    commandId = "RS_which_key_${lib.replaceStrings ["-"] ["_"] name}";
    description = "Which-key: ${title}";
    source = pkgs.writeText "which-key-${name}.lua" ''
      local r = reaper
      ${trackNavigation}
      local midiEditor = ${
        if isMidi
        then "r.MIDIEditor_GetActive()"
        else "nil"
      }
      ${lib.optionalString isMidi "if not midiEditor then return end"}
      local title = ${lib.generators.toLua {} title}
      local fontFace = ${lib.generators.toLua {} font}
      local entries = ${lib.generators.toLua {} (sortBindings entries)}
      local initialCount = ${
        if name == "count"
        then "..."
        else "nil"
      }
      local operator = ${
        if isOperator
        then builtins.toJSON name
        else "nil"
      }
      ${lib.optionalString (isOperator || name == "count" || visualMode != null) ''
        local operate, beginVisual = dofile("${editor}")
      ''}
      local visual = ${
        if visualMode != null
        then "beginVisual(${builtins.toJSON visualMode})"
        else "nil"
      }
      ${builtins.readFile ../_scripts/which-key.lua}
    '';
  };
in {
  programs.reaper.lineFiles.files."Scripts/__startup.lua" = [
    ''dofile("${trackCursor}")''
  ];

  programs.reaper.actions = {
    shortcuts = {
      main =
        lib.listToAttrs (map (entry: lib.nameValuePair (shortcut entry.key) entry.command) motions
          ++ lib.zipListsWith (op: script: lib.nameValuePair (lib.toUpper op.key) "_${script.commandId}") operators operatorMenus
          ++ lib.imap1 (index: script: lib.nameValuePair (toString index) "_${script.commandId}") countScripts)
        // {
          "/" = "_${scriptsMenu.commandId}";
          T = "_${trackTemplates.commandId}";
          I = "_${items.commandId}";
          P = "_${plugins.commandId}";
          R = "_${record.commandId}";
          G = "_${goTo.commandId}";
          "Shift+S" = "_RS_select_track_items";
          "Shift+G" = "_RS_last_track";
          Escape = "_RS_clear_selection";
          "Ctrl+Escape" = "_RS_reset_selection";
          "Shift+Escape" = "_RS_clear_loop";
          Tab = 1042;
          Z = "_${view.commandId}";
          V = "_${visual.commandId}";
          "Shift+V" = "_${visualLoop.commandId}";

          "%" = 1068;

          U = 40029;
          "Ctrl+R" = 40030;

          # Vertical zoom
          "Ctrl+=" = 40111;
          "Ctrl+-" = 40112;

          "^" = 40042;
          "$" = 40043;
          "[" = 40632;
          "]" = 40633;
          "{" = 40630;
          "}" = 40631;

          # Grid navigation and time selection
          "Ctrl+H" = "_${fineLeft.commandId}";
          "Ctrl+L" = "_${fineRight.commandId}";
          "Ctrl+Shift+H" = "_custom_jog_left";
          "Ctrl+Shift+L" = "_custom_jog_right";
          "Alt+H" = "_${expandLeft.commandId}";
          "Alt+L" = "_${expandRight.commandId}";
          "Ctrl+Alt+H" = "_${expandFineLeft.commandId}";
          "Ctrl+Alt+L" = "_${expandFineRight.commandId}";

          # Track navigation
          "Alt+J" = 43648;
          "Alt+K" = 43647;

          # Media item/take properties
          F3 = 41589;

          # Toggle master track visibility
          M = 41610;
          # Toggle TCP
          "Shift+P" = 43185;
          # Toggle project notes
          N = "_S&M_SHOWNOTESHELP";

          "Alt+Shift+P" = "_REAPACK_BROWSE";

          # Global shortcuts
          "Shift+M" = {
            command = 40716;
            actionName = "Toggle MIDI editor";
            scope = "global";
          };

          "Shift+N" = {
            command = "_S&M_ACTIONHELPTGLOCK";
            actionName = "Toggle Notes Lock";
            scope = "global";
          };

          "Shift+R" = 9;

          Mousewheel = 989;
        };

      midiEditor =
        (lib.mapAttrs (_: script: "_${script.commandId}") midiMenus)
        // {
          # Zoom horizontally
          "Ctrl+Mousewheel" = 40431;
          # Zoom vertically
          "Alt+Mousewheel" = 40430;
        };
    };

    keyBindings = [
      {
        modifierFlags = 255;
        keyCode = 1016;
        command = 40432;
        section = reaperActions.sections.midiEditor;
        comment = "MIDI Editor: Mousewheel: Scroll vertically";
      }
      {
        modifierFlags = 255;
        keyCode = 200;
        command = "zoom_in_horizontally_for_multitouch";
        section = reaperActions.sections.midiEditor;
        comment = "MIDI Editor: MultiZoom: Zoom horizontally 3x";
      }
    ];

    customActions = [
      # One arrange-view pixel, followed by a one-shot scrub at the new position.
      {
        name = "Jog left one pixel";
        commandId = "custom_jog_left";
        actions = [40104 43594];
        section = 0;
      }
      {
        name = "Jog right one pixel";
        commandId = "custom_jog_right";
        actions = [40105 43594];
        section = 0;
      }
      {
        name = "Enable fixed lanes and start a new comp";
        commandId = "custom_start_comp";
        actions = [42431 42798];
        section = 0;
      }
      {
        name = "Activate drum view";
        commandId = "custom_drum_view";
        actions = [40043 40450 40454];
        section = reaperActions.sections.midiEditor;
      }
      {
        name = "Activate piano view";
        commandId = "custom_piano_view";
        actions = [40449 40042 40452];
        section = reaperActions.sections.midiEditor;
      }
      {
        name = "Zoom in Horizontally 3x";
        commandId = "zoom_in_horizontally_for_multitouch";
        actions = [40431 40431 40431];
        section = reaperActions.sections.midiEditor;
      }
    ];

    scripts =
      operatorMenus
      ++ countScripts
      ++ builtins.attrValues midiMenus
      ++ [
        {
          path = "User/select-track-items.lua";
          commandId = "RS_select_track_items";
          description = "Select all items on selected visible tracks";
          source = pkgs.writeText "select-track-items.lua" ''
            local r = reaper
            ${trackNavigation}
            if not activeTrack() then return end
            r.Undo_BeginBlock2(0)
            r.SelectAllMediaItems(0, false)
            for i = 0, r.CountSelectedTracks(0) - 1 do
              local track = r.GetSelectedTrack(0, i)
              if visibleTrack(track) then
                for j = 0, r.CountTrackMediaItems(track) - 1 do
                  r.SetMediaItemSelected(r.GetTrackMediaItem(track, j), true)
                end
              end
            end
            r.UpdateArrange()
            r.Undo_EndBlock2(0, "Select track items", 4)
          '';
        }
        {
          path = "User/clear-loop.lua";
          commandId = "RS_clear_loop";
          description = "Clear item selection, then loop points";
          source = pkgs.writeText "clear-loop.lua" ''
            local r = reaper
            if r.CountSelectedMediaItems(0) > 0 then
              r.Main_OnCommand(40289, 0)
              return
            end
            local a, b = r.GetSet_LoopTimeRange(false, true, 0, 0, false)
            if b <= a then return end

            -- The native link action re-syncs the ranges when re-enabled.
            local link = r.SNM_GetIntConfigVar("locklooptotime", -1)
            if link < 0 then return end
            if link ~= 0 then r.SNM_SetIntConfigVar("locklooptotime", 0) end
            r.GetSet_LoopTimeRange(true, true, 0, 0, false)
            if link ~= 0 then r.SNM_SetIntConfigVar("locklooptotime", link) end
            r.UpdateTimeline()
          '';
        }
        {
          path = "User/reset-selection.lua";
          commandId = "RS_reset_selection";
          description = "Clear all selections except loop points";
          source = pkgs.writeText "reset-selection.lua" ''
            local r = reaper
            r.Main_OnCommand(42406, 0) -- Clear razor edits
            r.Main_OnCommand(r.NamedCommandLookup("_SWS_UNSELALL"), 0) -- Items, tracks and envelope points
            r.SetTrackSelected(r.GetMasterTrack(0), false)
            r.Main_OnCommand(r.NamedCommandLookup("_XENAK_REMOVETIMESEL"), 0)
          '';
        }
        {
          path = "User/clear-selection.lua";
          commandId = "RS_clear_selection";
          description = "Clear time selection, keep active track, then clear tracks";
          source = pkgs.writeText "clear-selection.lua" ''
            local r = reaper
            ${trackNavigation}
            local start, finish = r.GetSet_LoopTimeRange(false, false, 0, 0, false)
            local selected = r.CountSelectedTracks2(0, true)
            if finish > start then
              r.Main_OnCommand(r.NamedCommandLookup("_XENAK_REMOVETIMESEL"), 0)
            elseif selected > 1 then
              r.SetTrackSelected(r.GetMasterTrack(0), false)
              focusTrack(activeTrack() or visibleParent(r.GetSelectedTrack(0, 0)))
            elseif selected == 1 then
              r.Main_OnCommand(40297, 0) -- Unselect all tracks
              r.SetTrackSelected(r.GetMasterTrack(0), false)
            end
          '';
        }
        {
          path = "User/last-track.lua";
          commandId = "RS_last_track";
          description = "Go to last track";
          source = pkgs.writeText "last-track.lua" ''
            local r = reaper
            ${trackNavigation}
            focusTrack(numberedTrack(r.CountTracks(0) - 1))
          '';
        }
        {
          path = "User/zoom-center.lua";
          commandId = "RS_zoom_center";
          description = "Toggle zoom center between mouse and edit/play cursor";
          source = pkgs.writeText "zoom-center.lua" ''
            local mouse = reaper.SNM_GetIntConfigVar("zoommode", 0) ~= 3
            local horizontal = mouse and "MOUSECUR" or "EDITPLAYCUR"
            local vertical = mouse and "TRACKMOUSECUR" or "LASTSELTRACK"
            reaper.Main_OnCommand(reaper.NamedCommandLookup("_WOL_SETHZOOMC_" .. horizontal), 0)
            reaper.Main_OnCommand(reaper.NamedCommandLookup("_WOL_SETVZOOMC_" .. vertical), 0)
          '';
        }
        scriptsMenu
        {
          path = "User/insert-midi.lua";
          commandId = "RS_insert_midi";
          description = "Insert MIDI items on selected tracks";
          source = pkgs.writeText "insert-midi.lua" ''
            local r = reaper
            ${trackNavigation}
            local tracks = {}
            for i = 0, r.CountSelectedTracks(0) - 1 do
              local track = r.GetSelectedTrack(0, i)
              if visibleTrack(track) then tracks[#tracks + 1] = track end
            end
            if #tracks == 0 then return end

            local start, finish = r.GetSet_LoopTimeRange(false, false, 0, 0, false)
            local sourceTrack
            r.Undo_BeginBlock2(0)
            r.PreventUIRefresh(1)
            r.SelectAllMediaItems(0, false)
            if finish <= start then
              -- Let REAPER choose the default length at the current tempo and meter.
              if #tracks < r.CountSelectedTracks(0) then
                r.SetOnlyTrackSelected(activeTrack())
                r.Main_OnCommand(40914, 0)
                for _, track in ipairs(tracks) do r.SetTrackSelected(track, true) end
              end
              r.Main_OnCommand(40214, 0)
              local item = r.GetSelectedMediaItem(0, 0)
              if item then
                sourceTrack = r.GetMediaItemTrack(item)
                start = r.GetMediaItemInfo_Value(item, "D_POSITION")
                finish = start + r.GetMediaItemInfo_Value(item, "D_LENGTH")
              end
            end
            if finish > start then
              for _, track in ipairs(tracks) do
                if track ~= sourceTrack then
                  local item = r.CreateNewMIDIItemInProj(track, start, finish, false)
                  if item then r.SetMediaItemSelected(item, true) end
                end
              end
              r.SetEditCurPos(finish, false, false)
            end
            r.PreventUIRefresh(-1)
            r.UpdateArrange()
            r.Undo_EndBlock2(0, "Insert MIDI items on selected tracks", -1)
          '';
        }
        {
          path = "User/edit-midi-at-cursor.lua";
          commandId = "RS_edit_midi_at_cursor";
          description = "Open MIDI item at edit cursor on current track";
          source = pkgs.writeText "edit-midi-at-cursor.lua" ''
            ${itemAtCursor}
            openItem(r.GetCursorPosition(), 40153, true)
          '';
        }
        {
          path = "User/item-properties-at-playhead.lua";
          commandId = "RS_item_properties_at_playhead";
          description = "Open item properties at playhead on active track";
          source = pkgs.writeText "item-properties-at-playhead.lua" ''
            ${itemAtCursor}
            local position = (r.GetPlayState() & 1) ~= 0 and r.GetPlayPosition() or r.GetCursorPosition()
            openItem(position, 40009, false)
          '';
        }
        {
          path = "User/group-tracks.lua";
          commandId = "RS_group_tracks";
          description = "Group selected tracks under a compact, height-locked parent";
          source = ../_scripts/group-tracks.lua;
        }
        visual
        visualLoop
        {
          path = "User/open-project-directory.lua";
          commandId = "RS_open_project_directory";
          description = "Open project directory in the system file manager";
          source = pkgs.writeText "open-project-directory.lua" ''
            local _, file = reaper.EnumProjects(-1)
            local directory = file:match("^(.*[/\\])")
            if not directory then
              reaper.ShowMessageBox("Save the project first.", "Open project directory", 0)
            elseif not reaper.CF_ShellExecute(directory) then
              reaper.ShowMessageBox("Could not open " .. directory, "Open project directory", 0)
            end
          '';
        }

        {
          path = "User/separate-stems.lua";
          commandId = "RS_separate_stems";
          description = "Separate selected audio item into six stems";
          source = pkgs.writeText "separate-stems.lua" ''
            local worker = "${stemWorker}"
            ${builtins.readFile ../_scripts/separate-stems.lua}
          '';
        }
        (exportProject "bitwig")
        (exportProject "dawproject")
        {
          path = "User/export-logic.lua";
          commandId = "RS_export_logic";
          description = "Export Logic Pro project with rendered tracks";
          source = pkgs.writeText "export-logic.lua" ''
            local writer = "${exportLogic}"
            ${builtins.readFile ../_scripts/export-logic.lua}
          '';
        }
        {
          path = "User/render-di.lua";
          commandId = "RS_render_di";
          description = "Render selected tracks as dry DIs";
          source = ../_scripts/render-di.lua;
        }
        {
          path = "User/track-color-span.lua";
          commandId = "RS_track_color_span";
          description = "Color tracks between selected endpoints";
          source = ../_scripts/track-color-span.lua;
        }

        goTo
        items
        nextTrack
        previousTrack
        extendDown
        extendUp
        gridLeft
        gridRight
        fineLeft
        fineRight
        expandLeft
        expandRight
        expandFineLeft
        expandFineRight
        previousGroup
        endingGroup
        nextGroup
        nextItem
        previousItem
        previousEnd
        itemEnd

        record
        view
        trackTemplates
        plugins
      ];
  };
}
