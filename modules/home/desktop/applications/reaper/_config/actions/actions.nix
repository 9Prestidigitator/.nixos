{
  config,
  lib,
  pkgs,
  reaperActions,
  ...
}: let
  bindings = import ./_bindings.nix {inherit lib;};
  navigation = import ./_navigation.nix {inherit lib pkgs bindings;};
  inherit
    (import ./_which-key.nix {
      inherit lib pkgs config bindings navigation;
      inherit (keys) globalEntries;
    })
    whichKey
    operatorMenu
    trackCursor
    ;

  menus = import ./_menus.nix {inherit bindings navigation whichKey;};
  midiMenus = import ./_midi.nix {inherit bindings whichKey reaperActions;};
  editing = import ./_operators.nix {inherit lib pkgs bindings navigation menus whichKey operatorMenu;};
  keys = import ./_shortcuts.nix {
    inherit lib reaperActions menus midiMenus navigation editing;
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
      ++ navigation.scripts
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
