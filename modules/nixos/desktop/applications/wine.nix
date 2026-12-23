{
  flake.nixosModules.wine = {pkgs, ...}: {
    environment.systemPackages = with pkgs; [
      wineWow64Packages.staging

      winetricks
      winePackages.fonts
      wineasio
    ];

    persist.userDirs = [
      ".wine"
      ".wine-11"
      ".local/share/applications/wine"
      ".local/share/mime"
    ];
  };
}
