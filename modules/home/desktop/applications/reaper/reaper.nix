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

      yabridge = {
        enable = true;
        variant = "git";

        wine.install = false;
        managePluginPathsExclusively = true;

        prefixes.general = {
          path = "${config.home.homeDirectory}/.wine-audio";
          initialize = true;
          winetricks = [
            "corefonts"
            "mfc42"
            "vcrun6sp6"
            "gdiplus"
            "dxvk"
          ];
        };
        pluginPaths = [
          "drive_c/Program Files/VstPlugins"
          "drive_c/Program Files/Steinberg/VstPlugins"
          "drive_c/Program Files/Common Files/VST2"
          "drive_c/Program Files/Common Files/VST3"
          "drive_c/Program Files/Common Files/CLAP"

          "drive_c/Program Files (x86)/VstPlugins"
          "drive_c/Program Files (x86)/Steinberg/VstPlugins"
          "drive_c/Program Files (x86)/Common Files/VST2"
          "drive_c/Program Files (x86)/Common Files/VST3"
          "drive_c/Program Files (x86)/Common Files/CLAP"
        ];
        sync.prune = true;
        runner.winetricks.enable = true;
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

    persist.directories = [
      ".config/${reaper-config}"
      ".wine-audio"
    ];
  };
}
