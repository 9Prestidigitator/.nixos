{
  lib,
  pkgs,
  config,
  bindings,
  navigation,
  globalEntries,
}: let
  inherit (bindings) sortBindings;
  inherit (navigation) trackNavigation gridSteps;
  font = config.stylix.fonts.monospace.name or "monospace";
  trackCursor = pkgs.writeText "track-cursor.lua" ''
    local r = reaper
    ${trackNavigation}
    ${builtins.readFile ../_scripts/selection/selection-history.lua}
    ${builtins.readFile ../_scripts/ui/track-numbers.lua}
    ${builtins.readFile ../_scripts/ui/track-cursor.lua}
  '';
  editor = pkgs.writeText "reaper-operators.lua" ''
    ${gridSteps}
    ${builtins.readFile ../_scripts/navigation/item-motion.lua}
    ${builtins.readFile ../_scripts/operators/motions.lua}
    ${trackNavigation}
    ${builtins.readFile ../_scripts/operators/objects.lua}
    ${builtins.readFile ../_scripts/operators/fit-project.lua}
    ${builtins.readFile ../_scripts/operators/operators.lua}
  '';
  makeMenu = isOperator: name: title: entries: let
    visualMode =
      {
        visual = "range";
        visual-loop = "loop";
      }.${
        name
      } or null;
    isMidi = lib.hasPrefix "midi-" name;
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
      local repetition = dofile("${../_scripts/ui/repeat.lua}")
      local title = ${lib.generators.toLua {} title}
      local fontFace = ${lib.generators.toLua {} font}
      local entries = ${lib.generators.toLua {} (sortBindings entries)}
      local shortcutKey = ${
        if name == "global"
        then ''dofile("${../_scripts/ui/shortcut-key.lua}")''
        else "nil"
      }
      ${lib.optionalString (name == "scripts") ''
        local function loadOverview()
          return ${lib.generators.toLua {} (sortBindings globalEntries)}, dofile("${../_scripts/ui/shortcut-key.lua}")
        end
      ''}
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
      ${builtins.readFile ../_scripts/ui/track-fx.lua}
      ${builtins.readFile ../_scripts/ui/which-key.lua}
    '';
  };
in {
  inherit trackCursor;
  whichKey = makeMenu false;
  operatorMenu = makeMenu true;
}
