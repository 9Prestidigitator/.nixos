{inputs, ...}: {
  flake.nixosModules.music-production = {pkgs, ...}: {
    imports = [
      inputs.musnix.nixosModules.musnix
      inputs.maxpkgs.nixosModules.overwitch
    ];

    musnix.enable = true;
    services.overwitch.enable = true;

    environment.systemPackages = with pkgs; [
      # DAWs
      bitwig6

      # plugins
      gvst
      neural-amp-modeler-lv2
      tone3000-bin
      rubberband-lv2
      js-inflator
      amplocker
      drumlocker
      mixlocker
      mt-power-drumkit-2
      neuralnote
      pianoteq-trial
      auburn-sounds-free
      # melissa
      spice-oss
      pulse-visualizer
      minimeters
      ildaeil
      ultimate-vocal-remover-gui
      serum2-bin
      dexed
      guitar-pro8

      carla
      inputs.nixpkgs.legacyPackages.${pkgs.stdenv.hostPlatform.system}.chow-tape-model
      lsp-plugins
      x42-avldrums
      x42-plugins
      x42-gmsynth
      wolf-shaper
      drumgizmo
      drumkv1
      guitarix
      gxplugins-lv2
      dragonfly-reverb
      surge-xt
      helm
      bespokesynth
      ysfx
      vcv-rack
      vital

      # Utilities
      musescore
      paulxstretch
      easyeffects
      qjackctl
      qpwgraph

      # hardware
      elektroid
      overwitch

      glib-networking
    ];

    nixpkgs.overlays = [
      inputs.audio-nix.overlays.default
      inputs.maxpkgs.overlays.default
    ];

    persist = {
      userDirs = [
        ".vst"
        ".vst3"
        ".clap"
        ".lv2"
        ".config/falkTX"
        ".config/lsp-plugins"
        ".config/MuseScore"
        ".config/TONE3000"
        ".config/overwitch"
        ".config/REAPER"
        ".config/rncbc.org"
        ".config/yabridgectl"
        ".local/state/Serum2"
        ".BitwigStudio"
        "Audio Assault"
      ];
      userFiles = [".config/Serum2Prefs.json"];
    };
  };
}
