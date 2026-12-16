{
  lib,
  pkgs,
  reaperActions,
  ...
}: let
  trackTemplates = whichKey "track-templates" "Tracks" [
    (action "t" "New empty track" 40001)
    (action "r" "Rename last track" 40696)
    (template "g" "Guitar Template" "rec_guitar.RTrackTemplate")
    (template "G" "Guitar Template (432 Hz)" "rec_guitar_432.RTrackTemplate")
  ];

  insertPlugin = whichKey "plugins" "Add Track FX" [
    (action "p" "Open FX browser" 40271)
    (plugin "T" "TONE3000" "VST3: TONE3000 (TONE3000)")
    (plugin "s" "Serum 2" "VST3i: Serum 2 (Xfer Records)")
    (plugin "S" "Serum 2 FX" "VST3: Serum 2 FX (Xfer Records)")
    (plugin "i" "JS Inflator" "VST3: JS Inflator (yg331)")
    (plugin "G" "Global Sampler" "JS: Global Sampler")
    (cockos "e" "ReaEQ")
    (cockos "c" "ReaComp")
    (cockos "g" "ReaGate")
    (cockos "t" "ReaTune")
    (cockos "d" "ReaDelay")
    (cockos "r" "ReaVerbate")
    (cockos "R" "ReaVerb")
  ];

  openPlugin = whichKey "open-plugin" "Toggle Track FX" {picker = "fx";};

  scriptsMenu = whichKey "scripts" "Scripts" [
    (action "i" "Render selected DIs" "_RS_render_di")
  ];

  goTo = whichKey "go-to" "Go to" [
    {
      key = "q";
      label = "Find track";
      picker = "tracks";
    }
    (jump "g" "First track" "first")
    (jump "G" "Last track" "last")
    (action "l" "Toggle Lane Visibility" 42638)
    (action "t" "Next Project Tab" 40861)
    (action "T" "Previous Project Tab" 40862)
  ];

  windows = whichKey "windows" "Windows" [
    (action "r" "Render" "40015")
    (action "t" "Tap Tempo" "_RSfc9d5d2c7b02b7984564819f689b3bbf279dae50")
    (action "m" "Metronome settings" 40363)
    (action "u" "Undo history" 40072)
    (action "s" "Global Sampler" "_RS5f688cc3f0ccdcb59dbeec10cfae4545059b5f20")
  ];

  record = whichKey "record" "Record" [
    (action "r" "Record" 1013)
    (action "a" "Toggle Arm Track" 9)
    (action "g" "Normal recording" 40252)
    (action "t" "Time selection auto-punch" 40076)
  ];

  view = whichKey "view" "View" [
    (action "a" "Cycle folder collapsed state" 1042)
    (action "f" "Cycle track folder state" 1041)
    (action "s" "H-zoom to item selection" "_SWS_HZOOMITEMS")
    (action "t" "H-zoom to time selection" "_SWS_TOGZOOMHORIZ_TSEL")
    (action "z" "Zoom out Project horizontally" 40295)
    (action "Z" "Zoom out Project vertically" "_SWS_VZOOMFIT")
  ];

  jump = key: label: target: {inherit key label target;};
  action = key: label: command: {inherit key label command;};
  template = key: label: file: {inherit key label file;};
  plugin = key: label: fx: {inherit key label fx;};
  cockos = key: label: plugin key label "VST: ${label} (Cockos)";

  positionPopup = pkgs.writeShellScript "position-which-key" ''
    export PATH="${lib.makeBinPath [pkgs.jq]}:$PATH"
    ${builtins.readFile ../_scripts/position-which-key.sh}
  '';

  whichKey = name: title: entries: {
    path = "User/which-key-${name}.lua";
    commandId = "RS_which_key_${lib.replaceStrings ["-"] ["_"] name}";
    description = "Which-key: ${title}";
    source = pkgs.writeText "which-key-${name}.lua" ''
      local title = ${lib.generators.toLua {} title}
      local positionPopup = "${positionPopup}"
      local entries = ${lib.generators.toLua {} entries}
      ${builtins.readFile ../_scripts/which-key.lua}
    '';
  };
in {
  programs.reaper.actions = {
    shortcuts = {
      main = {
        "/" = "_${scriptsMenu.commandId}";
        T = "_${trackTemplates.commandId}";
        P = "_${insertPlugin.commandId}";
        O = "_${openPlugin.commandId}";
        W = "_${windows.commandId}";
        R = "_${record.commandId}";
        G = "_${goTo.commandId}";
        Z = "_${view.commandId}";

        "%" = 1068;

        U = 40029;
        "Ctrl+R" = 40030;

        # Vertical zoom
        "Ctrl+=" = 40111;
        "Ctrl+-" = 40112;

        # Project start and end
        "^" = 40042;
        "$" = 40043;

        # Move between measure boundaries and tracks
        H = 41041;
        L = 41040;
        J = 40285;
        K = 40286;
        "Alt+J" = 43648;
        "Alt+K" = 43647;

        # Media item/take properties
        F3 = 41589;
        # Insert MIDI item
        "Ctrl+Shift+I" = 40214;

        "Ctrl+Shift+R" = "_RS_random_selected_track_color_gradient";

        # Toggle master track visibility
        M = 41610;
        # Toggle explorer
        "Shift+E" = 50124;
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

      midiEditor = {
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

    scripts = [
      scriptsMenu
      {
        path = "User/render-di.lua";
        commandId = "RS_render_di";
        description = "Render selected tracks as dry DIs";
        source = ../_scripts/render-di.lua;
      }
      goTo
      windows
      record
      view
      trackTemplates
      insertPlugin
      openPlugin
      {
        path = "User/random-selected-track-color-gradient.lua";
        commandId = "RS_random_selected_track_color_gradient";
        description = "Set selected tracks to a random color gradient";
        source = ../_scripts/random-selected-track-color-gradient.lua;
      }
    ];
  };
}
