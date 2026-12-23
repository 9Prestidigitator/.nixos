{inputs, ...}: {
  flake.homeModules.yabridge = {config, ...}: {
    imports = [inputs.yabridge-flake.homeModules.yabridge];

    programs.yabridge = {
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

    persist.directories = [
      ".wine-audio"
    ];
  };
}
