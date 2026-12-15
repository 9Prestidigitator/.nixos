{
  flake.homeModules.stylix = {
    lib,
    pkgs,
    ...
  }: {
    stylix = {
      targets = {
        spicetify.enable = false;
        neovim.enable = false;
        # Might explore more interesting kde ricing later
        # kde.enable = false;
      };
    };

    gtk = {
      gtk2.force = true;
      iconTheme = lib.mkForce {
        package = pkgs.adwaita-icon-theme;
        name = "Adwaita";
      };
    };
  };
}
