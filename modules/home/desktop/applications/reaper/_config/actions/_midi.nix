{
  bindings,
  whichKey,
  reaperActions,
}: let
  inherit (bindings) action repeatable submenu;
  # MIDI editor actions use section 32060, even when their IDs overlap main actions.
  midiMenu = name: title: entries:
    (whichKey "midi-${name}" title entries)
    // {
      section = reaperActions.sections.midiEditor;
      commandId = "RS7d3c_which_key_${name}";
    };
in {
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
}
