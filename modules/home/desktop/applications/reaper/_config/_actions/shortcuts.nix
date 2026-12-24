{
  lib,
  reaperActions,
  menus,
  midiMenus,
  motions,
  editing,
  repetition,
}: let
  inherit (editing) operators operatorMenus countScripts visual visualLoop view;
  inherit (menus) scriptsMenu trackTemplates items plugins record goTo;
  # Each entry supplies both the REAPER shortcut and its label in //.
  bind = key: label: command: {inherit key label command;};
  menu = key: script: bind key ("+ " + lib.removePrefix "Which-key: " script.description) "_${script.commandId}";
  counts = lib.imap1 (n: script: bind (toString n) "+ Count" "_${script.commandId}") countScripts;
  main = map repetition.wrap (
    motions.normal
    ++ lib.zipListsWith (op: script: menu op.key script) operators operatorMenus
    ++ [
      (menu "/" scriptsMenu)
      (menu "f" plugins)
      (menu "g" goTo)
      (menu "i" items)
      (menu "r" record)
      (menu "t" trackTemplates)
      (menu "v" visual)
      (menu "V" visualLoop)
      (menu "z" view)

      (bind ";" "Repeat last action or motion" "_RS_which_key_repeat")
      (bind "S" "Select track items" "_RS_select_track_items")
      (bind "Esc" "Clear selection" "_RS_clear_selection")
      (bind "C-Esc" "Reset selections" "_RS_reset_selection")
      (bind "S-Esc" "Clear items or loop" "_RS_clear_loop")
      (bind "Tab" "Cycle folder state" 1042)
      (bind "C-Tab" "Next project tab" 40861)
      (bind "C-S-Tab" "Previous project tab" 40862)
      (bind "%" "Toggle repeat" 1068)
      (bind "p" "Paste" 40058)
      (bind "u" "Undo" 40029)
      (bind "C-r" "Redo" 40030)
      (bind "C-=" "Zoom in vertically" 40111)
      (bind "C--" "Zoom out vertically" 40112)

      (bind "A-j" "Move tracks down" 43648)
      (bind "A-k" "Move tracks up" 43647)

      (bind "F3" "Item properties" 41589)
      (bind "m" "Toggle master track" 41610)
      (bind "P" "Toggle track panel" 43185)
      (bind "n" "Project notes" "_S&M_SHOWNOTESHELP")
      (bind "A-P" "Browse ReaPack" "_REAPACK_BROWSE")
      (bind "R" "Toggle record arm" 9)
      (bind "Wheel" "Scroll vertically" 989)
      (bind "M" "Toggle MIDI editor" {
        command = 40716;
        actionName = "Toggle MIDI editor";
        scope = "global";
      })
      (bind "N" "Toggle notes lock" {
        command = "_S&M_ACTIONHELPTGLOCK";
        actionName = "Toggle Notes Lock";
        scope = "global";
      })
    ]
  );

  shortcut = key:
    if lib.hasPrefix "C-" key
    then "Ctrl+" + shortcut (lib.removePrefix "C-" key)
    else if lib.hasPrefix "A-" key
    then "Alt+" + shortcut (lib.removePrefix "A-" key)
    else if builtins.match "[A-Z]" key != null
    then "Shift+" + key
    else if builtins.match "[a-z]" key != null
    then lib.toUpper key
    else
      {
        Esc = "Escape";
        S-Esc = "Shift+Escape";
        S-Tab = "Shift+Tab";
        Wheel = "Mousewheel";
      }.${
        key
      } or key;
in {
  # Aliases such as 0 and ^ share the same REAPER action.
  directScripts = builtins.attrValues (lib.listToAttrs
    (map (entry: lib.nameValuePair entry.command entry.script)
      (builtins.filter (entry: entry ? script) main)));
  globalEntries =
    map (entry: {
      inherit (entry) key label;
      command = entry.command.command or entry.command;
    })
    main
    ++ [
      {
        key = "1-9";
        label = "+ Count";
        commands = map (entry: entry.command) counts;
      }
    ];
  shortcuts = {
    main = lib.listToAttrs (map (entry: lib.nameValuePair (shortcut entry.key) entry.command) (main ++ counts));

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
}
