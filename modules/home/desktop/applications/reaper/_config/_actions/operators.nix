{
  lib,
  pkgs,
  bindings,
  motions,
  menus,
  whichKey,
  operatorMenu,
}: let
  inherit (bindings) action submenu motion target boundary;
  inherit (motions) timeline ranges tracks goMenu;
  inherit (menus) trackEntries goEntries;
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
  objectMenus = map (menu: menu // {objectMenu = true;}) [
    (submenu "i" "Inside" objects)
    (submenu "a" "Around" (map (entry: entry // {around = true;}) objects))
  ];
  visual = whichKey "visual" "Visual selection" (visualEntries "v");
  visualLoop = whichKey "visual-loop" "Visual loop" (visualEntries "V");
  visualEntries = key:
    objectMenus
    ++ timeline
    ++ tracks
    ++ motions.visualTracks
    ++ [
      (goMenu true true)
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
  operatorEntries = op: let
    trackwise = builtins.elem op.key ["d" "y"];
  in
    objectMenus
    ++ timeline
    ++ ranges
    ++ [(goMenu trackwise false)]
    ++ (
      if trackwise
      then
        [
          (motion op.key (
            if op.key == "d"
            then "Cut selected tracks"
            else "Copy selected tracks"
          ) "currentTrack")
        ]
        ++ tracks
      else [(target op.key "Whole items at cursor" "whole")]
    )
    ++ lib.optionals (op.key == "s") motions.selectTracks;
  operatorMenus = map (op: operatorMenu op.name op.label (operatorEntries op)) operators;

  countMenu = whichKey "count" "Count" (motions.counted
    ++ map (op: (submenu op.key op.label (operatorEntries op)) // {operator = op.name;}) operators
    ++ [
      {
        key = ";";
        label = "Repeat with count";
        count = "absolute";
        replay = true;
      }
      ((submenu "z" "View" viewEntries) // {operator = "view";})
      ((submenu "v" "Visual selection" (visualEntries "v")) // {visual = "range";})
      ((submenu "V" "Visual loop" (visualEntries "V")) // {visual = "loop";})
      (submenu "t" "Tracks" trackEntries)
      (submenu "g" "Go to" goEntries)
    ]);
  repeatScript = {
    path = "User/which-key-repeat.lua";
    commandId = "RS_which_key_repeat";
    description = "Repeat last action or motion";
    source = pkgs.writeText "which-key-repeat.lua" ''
      assert(loadfile("${countMenu.source}"))("repeat")
    '';
  };
  countScripts = map (digit: {
    path = "User/count-${digit}.lua";
    commandId = "RS_count_${digit}";
    description = "Which-key: count ${digit}";
    source = pkgs.writeText "count-${digit}.lua" ''
      assert(loadfile("${countMenu.source}"))("${digit}")
    '';
  }) (map toString (lib.range 1 9));

  view = operatorMenu "view" "View" viewEntries;
  viewEntries =
    objectMenus
    ++ tracks
    ++ [(goMenu true false)]
    ++ builtins.filter (entry: entry.key != "t") ranges
    ++ builtins.filter (entry: !(builtins.elem entry.key ["0" "^" "$" "b" "B" "e"])) timeline
    ++ map (key: {
      inherit key;
      label = "Show project start";
      extendView = "start";
    }) ["0" "^"]
    ++ [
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
      (submenu "m" "Fit timeline motion" (timeline ++ ranges))
      (target "s" "Cursor at left edge" "alignLeft")
      (target "S" "Fit selected items" "selectedItems")
      (target "t" "Active track at top" "alignTop")
      (target "z" "Center cursor and track" "center")
      (target "Z" "Fit selected tracks vertically" "selectedTracks")
      (action "n" "Toggle track height lock" 42336)
      (action "N" "Toggle relative track numbers" "_RS_toggle_track_numbers")
      (action "F" "Toggle follow playhead" 40036)
      (action "B" "Toggle continuous scrolling" 41817)
    ];
in {
  inherit operators operatorMenus countScripts repeatScript visual visualLoop view;
}
