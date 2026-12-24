{
  config,
  lib,
  pkgs,
  reaperActions,
  ...
}: let
  bindings = import ./_actions/bindings.nix {inherit lib;};
  navigation = import ./_actions/navigation.nix {inherit lib pkgs;};
  repetition = import ./_actions/repeat.nix {inherit lib pkgs navigation;};
  motions = import ./_actions/motions.nix {inherit lib bindings navigation;};
  inherit
    (import ./_actions/which-key.nix {
      inherit lib pkgs config bindings navigation;
      inherit (keys) globalEntries;
    })
    whichKey
    operatorMenu
    trackCursor
    ;

  menus = import ./_actions/menus.nix {inherit bindings motions whichKey;};
  midiMenus = import ./_actions/midi.nix {inherit bindings whichKey reaperActions;};
  editing = import ./_actions/operators.nix {inherit lib pkgs bindings motions menus whichKey operatorMenu;};
  keys = import ./_actions/shortcuts.nix {
    inherit lib reaperActions menus midiMenus motions editing repetition;
  };
  globalMenu = whichKey "global" "All shortcuts" keys.globalEntries;
in {
  programs.reaper.lineFiles.files."Scripts/__startup.lua" = [
    ''dofile("${trackCursor}")''
  ];

  programs.reaper.actions = {
    inherit (keys) shortcuts keyBindings customActions;
    scripts =
      editing.operatorMenus
      ++ editing.countScripts
      ++ builtins.attrValues midiMenus
      ++ repetition.scripts
      ++ keys.directScripts
      ++ [editing.repeatScript]
      ++ [
        globalMenu
        menus.scriptsMenu
        menus.goTo
        menus.items
        menus.plugins
        menus.record
        menus.trackTemplates
        editing.visual
        editing.visualLoop
        editing.view
      ];
  };
}
