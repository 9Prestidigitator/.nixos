{
  lib,
  pkgs,
}: let
  itemMotion = motion: description: {
    inherit description;
    path = "User/item-${motion}.lua";
    commandId = "RS_item_${motion}";
    source = pkgs.writeText "item-${motion}.lua" ''
      local r = reaper
      ${trackNavigation}
      local epsilon = 1e-8
      ${builtins.readFile ../../_scripts/navigation/item-motion.lua}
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
    ${builtins.readFile ../../_scripts/navigation/grid-steps.lua}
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
      ${builtins.readFile ../../_scripts/navigation/grid-motion.lua}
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
  trackNavigation = builtins.readFile ../../_scripts/navigation/track-navigation.lua;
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
  viewTrack = edge: {
    path = "User/track-${edge}.lua";
    commandId = "RS_track_${edge}";
    description = "Go to ${edge} visible track";
    source = pkgs.writeText "track-${edge}.lua" ''
      local r = reaper
      ${trackNavigation}
      focusViewTrack("${edge}", 1)
    '';
  };
  scrollView = direction: {
    path = "User/scroll-${direction}.lua";
    commandId = "RS_scroll_${direction}";
    description = "Scroll view ${direction} keeping the active track visible";
    source = pkgs.writeText "scroll-${direction}.lua" ''
      local r = reaper
      ${trackNavigation}
      local direction = ${
        if direction == "down"
        then "1"
        else "-1"
      }
      ${builtins.readFile ../../_scripts/navigation/scroll-view.lua}
    '';
  };
  scrollDown = scrollView "down";
  scrollUp = scrollView "up";
  nextTrack = moveTrack "next_track" "trackDown" false;
  previousTrack = moveTrack "previous_track" "trackUp" false;
  extendDown = moveTrack "extend_down" "trackDown" true;
  extendUp = moveTrack "extend_up" "trackUp" true;
in {
  inherit trackNavigation gridSteps previousEnd fineLeft fineRight expandLeft expandRight expandFineLeft expandFineRight;
  inherit previousItem previousGroup itemEnd endingGroup nextItem nextGroup gridLeft gridRight;
  inherit nextTrack previousTrack extendDown extendUp scrollDown scrollUp;
  scripts = [
    (viewTrack "top")
    (viewTrack "bottom")
    scrollDown
    scrollUp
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
  ];
}
