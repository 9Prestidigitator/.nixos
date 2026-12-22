{
  lib,
  bindings,
  navigation,
}: let
  inherit (bindings) action jump motion repeatable submenu target;
  command = script: "_${script.commandId}";

  # A shared key runs a command in normal mode and resolves a range in an operator.
  pair = key: label: script: name: {
    normal = repeatable (action key label (command script));
    range = motion key label name;
  };
  horizontal = [
    (pair "b" "Previous item" navigation.previousItem "previous")
    (pair "B" "Previous group start" navigation.previousGroup "previousGroup")
    (pair "C-h" "Half grid left" navigation.fineLeft "fineLeft")
    (pair "C-l" "Half grid right" navigation.fineRight "fineRight")
    (pair "e" "Item end" navigation.itemEnd "ending")
    (pair "E" "Group end" navigation.endingGroup "endingGroup")
    (pair "h" "Grid left" navigation.gridLeft "left")
    (pair "l" "Grid right" navigation.gridRight "right")
    (pair "w" "Next item" navigation.nextItem "next")
    (pair "W" "Next group start" navigation.nextGroup "nextGroup")
  ];
  vertical = [
    (pair "j" "Next track" navigation.nextTrack "trackDown")
    (pair "k" "Previous track" navigation.previousTrack "trackUp")
  ];
  previousEnd = pair "e" "Previous item end" navigation.previousEnd "previous_end";
  edge = key: label: id: name: {
    normal = action key label id;
    range = target key label name;
  };
  edges = [
    (edge "0" "Project start" 40042 "projectStart")
    (edge "{" "Time selection start" 40630 "rangeStart")
    (edge "}" "Time selection end" 40631 "rangeEnd")
  ];
  extend = [
    (repeatable (action "J" "Extend selection down" (command navigation.extendDown)))
    (repeatable (action "K" "Extend selection up" (command navigation.extendUp)))
  ];
  repeated =
    map (entry: entry.normal) (horizontal ++ vertical)
    ++ extend
    ++ map repeatable [
      (action "C-e" "Scroll view down" (command navigation.scrollDown))
      (action "C-y" "Scroll view up" (command navigation.scrollUp))
      (action "C-H" "Jog left" "_custom_jog_left")
      (action "C-L" "Jog right" "_custom_jog_right")
    ];
  absolute = key: label: name: (jump key label name) // {count = "absolute";};
  viewport = [
    (absolute "H" "Top visible track" "top")
    (absolute "L" "Bottom visible track" "bottom")
  ];
in {
  normal =
    repeated
    ++ map (entry: entry.normal) edges
    ++ map (entry: action entry.key entry.label "_RS_track_${entry.target}") viewport
    ++ [
      (action "G" "Last track" "_RS_last_track")
      (action "^" "Project start" 40042)
      (action "$" "Project end" 40043)
      (action "[" "Loop start" 40632)
      (action "]" "Loop end" 40633)
      (action "A-h" "Extend left" (command navigation.expandLeft))
      (action "A-l" "Extend right" (command navigation.expandRight))
      (action "C-A-h" "Extend half grid left" (command navigation.expandFineLeft))
      (action "C-A-l" "Extend half grid right" (command navigation.expandFineRight))
    ];
  counted = repeated ++ viewport;
  go = [previousEnd.normal (absolute "g" "First track / track number" "first")];

  # H/L and ^/$ retain their timeline meanings inside editing commands.
  timeline =
    map (entry: entry.range) (horizontal ++ edges)
    ++ [
      (target "$" "To last item end" "last")
      (target "^" "To first item start" "first")
      (motion "H" "Back one measure" "prevMeasure")
      (motion "L" "Forward one measure" "nextMeasure")
    ];
  ranges = [
    (target "(" "To time selection start" "rangeStart")
    (target ")" "To time selection end" "rangeEnd")
    (target "t" "Inside time selection" "range")
  ];
  selectTracks = map (entry: entry // {key = lib.toLower entry.key;}) extend;
  goMenu = tracks: visual:
    submenu "g" "Go to" ([previousEnd.range]
      ++ lib.optional tracks (motion "g" "First track / track number" "trackFirst")
      ++ lib.optional visual (motion "G" "Add last or numbered track" "jumpTrack"));
  tracks = map (entry: entry.range) vertical ++ [(motion "G" "Last track / track number" "trackLast")];
  visualTracks = [
    (motion "A-j" "Skip tracks down" "skipDown")
    (motion "A-k" "Skip tracks up" "skipUp")
  ];
}
