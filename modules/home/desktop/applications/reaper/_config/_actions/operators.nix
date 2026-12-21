{
  lib,
  pkgs,
  bindings,
  navigation,
  menus,
  whichKey,
  operatorMenu,
}: let
  inherit (bindings) action repeatable submenu motion target boundary;
  inherit (navigation) fineLeft fineRight motions;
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
  objectMenus = [
    (submenu "i" "Inside" objects)
    (submenu "a" "Around" (map (entry: entry // {around = true;}) objects))
  ];
  timelineMotions = [
    (target "0" "To project start" "projectStart")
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
      if builtins.elem op.key ["d" "y"]
      then
        [
          (motion op.key (
            if op.key == "d"
            then "Cut current track"
            else "Copy current track"
          ) "currentTrack")
        ]
        ++ trackMotions false
      else [(target op.key "Whole items at cursor" "whole")]
    )
    ++ lib.optionals (op.key == "s") (map (entry: entry // {key = lib.toLower entry.key;})
      (builtins.filter (entry: builtins.elem entry.key ["J" "K"]) motions));
  operatorMenus = map (op: operatorMenu op.name op.label (operatorEntries op)) operators;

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

  view = operatorMenu "view" "View" viewEntries;
  viewEntries =
    objectMenus
    ++ trackMotions false
    ++ builtins.filter (entry: entry.key != "t") rangeMotions
    ++ builtins.filter (entry: !(builtins.elem entry.key ["0" "^" "$" "b" "B" "e"])) timelineMotions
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
      (submenu "m" "Fit timeline motion" (timelineMotions ++ rangeMotions))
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
  inherit operators operatorMenus countScripts visual visualLoop view;
}
