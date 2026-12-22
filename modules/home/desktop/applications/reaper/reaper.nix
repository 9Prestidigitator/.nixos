{inputs, ...}: {
  flake.homeModules.reaper = {
    config,
    pkgs,
    ...
  }: let
    reaper-config = "reaper-flake";
  in {
    _module.args.reaperFlake = inputs.reaper-flake;
    imports = [
      inputs.reaper-flake.homeModules.reaper
      (inputs.import-tree ./_config)
    ];

    programs.reaper = {
      enable = true;
      configPath = "${config.xdg.configHome}/${reaper-config}";

      experimental = {
        swell-wayland.enable = true;
        reaimgui-wayland.enable = true;
      };

      theme = {
        active = "Reapertips Theme.ReaperThemeZip";
        packages = [
          inputs.reaper-flake.packages.${pkgs.stdenv.hostPlatform.system}.reapertips-theme
          inputs.reaper-flake.packages.${pkgs.stdenv.hostPlatform.system}.smooth6-theme
          inputs.reaper-flake.packages.${pkgs.stdenv.hostPlatform.system}.imperial-theme
          inputs.reaper-flake.packages.${pkgs.stdenv.hostPlatform.system}.part-theme
          inputs.reaper-flake.packages.${pkgs.stdenv.hostPlatform.system}.reark-theme
          inputs.reaper-flake.packages.${pkgs.stdenv.hostPlatform.system}.reaclassical-theme
          inputs.reaper-flake.packages.${pkgs.stdenv.hostPlatform.system}.xraym-analog-theme
        ];
      };

      swell.colortheme = {
        enable = true;
        preset = "stylix";
        settings = {
          default_font_face = "Geist";
          default_font_size = 14;
          menubar_font_size = 13;
        };
      };
    };

    home.packages = [pkgs.ibm-plex pkgs.inter pkgs.geist-font];
    fonts.fontconfig.enable = true;

    persist.directories = [".config/${reaper-config}"];
  };
}
