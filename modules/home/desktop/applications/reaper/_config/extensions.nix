{pkgs, ...}: let
  globalSamplerSettings = {
    theme = "theme_rainbow";
    waveform_zoom = 1;
    window_state = 1;
  };
in {
  programs.reaper = {
    extensions = {
      reapack = {
        enable = true;

        repositories = [
          {
            name = "reaper-keys";
            url = "https://github.com/gwatcha/reaper-keys/raw/master/index.xml";
          }
          {
            name = "Sexan_Scripts";
            url = "https://github.com/GoranKovac/ReaScripts/raw/master/index.xml";
          }
          {
            name = "Helgobox";
            url = "https://github.com/helgoboss/reaper-packages/raw/master/index.xml";
          }
          {
            name = "Bird-Bird";
            url = "https://github.com/Bird-Bird/ReaScript_Testing/raw/main/index.xml";
          }
          {
            name = "Saike Tools";
            url = "https://github.com/JoepVanlier/JSFX/raw/master/index.xml";
          }
          {
            name = "Suzuki Scripts";
            url = "https://github.com/Suzuki-Re/Suzuki-Scripts/raw/master/index.xml";
          }
          {
            name = "Reaticulate";
            url = "https://reaticulate.com/index.xml";
          }
          {
            name = "Hackey-Trackey";
            url = "https://github.com/joepvanlier/Hackey-Trackey/raw/master/index.xml";
          }
          {
            name = "Hackey-Machines";
            url = "https://github.com/joepvanlier/Hackey-Machines/raw/master/index.xml";
          }
        ];

        packagesByRepository = {
          "Bird-Bird" = {
            "Envelope Palette" = ["BirdBird_Envelope Palette.lua"];
            "FX Inspector" = ["BirdBird_FX Inspector.lua"];
            "FX Mangler" = ["BirdBird_FX Mangler.lua"];
            "Functional Console" = ["BirdBird_Functional Console.lua"];
            "Global Sampler" = ["BirdBird_Global Sampler.lua"];
            "Item Modifiers" = ["BirdBird_Item Modifiers.lua"];
            "Track Tags" = ["BirdBird_Track Tags.lua"];
          };

          "Hackey-Machines".MachineView = ["MachineView_exec.lua"];
          "Hackey-Trackey".Tracker = ["tracker.lua"];

          Helgobox.Extensions = ["ReaLearn-x64"];

          "MPL Scripts".FX = [
            "mpl_Toggle bypass FX with latency (PDC) higher than X samples.lua"
          ];

          "ReaTeam JSFX".Modulation = ["snjuk2_LFO.jsfx"];

          "ReaTeam Scripts"."MIDI Editor" = [
            "Lokasenna_MIDI Randomization Tool.lua"
          ];

          Reaticulate."MIDI Articulations" = [
            "Reaticulate: an articulation management system for REAPER"
          ];

          "Saike Tools".Basics = ["BandSplitter.jsfx"];

          Sexan_Scripts = {
            FX = ["Sexan_FX_Browser_ParserV7.lua"];
            ImGui_Tools = ["FileManager.lua"];
            ParanormalFX = ["Sexan_ParaNormal_FX_Router.lua"];
          };

          "Suzuki Scripts"."lewloiwc's Splitter Suite" = [
            "lewloiwc's Splitter Suite.jsfx"
          ];

          "X-Raym Scripts" = {
            JSFX = ["X-Raym_Tap tempo.jsfx"];
            "Tempo and Time Signature" = ["X-Raym_Tap tempo.lua"];
          };
        };

        promptToUninstallObsoletePackages = true;
        synchronizeOnActivation = true;
      };

      sws = {
        enable = true;
        colors = [
          "#F5E0E6" # rosewater
          "#F2CDCD" # flamingo
          "#F5C2E7" # pink
          "#CBA6F7" # mauve
          "#F38BA8" # red; typos: ignore
          "#EBA0AC" # maroon
          "#FAB387" # peach
          "#F9E2AF" # yellow
          "#A6E3A1" # green
          "#94E2D5" # teal
          "#89DCEB" # sky
          "#74C7EC" # sapphire
          "#89B4FA" # blue
          "#B4BEFE" # lavender
          "#CDD6F4" # text
          "#BAC2DE" # subtext1
        ];
      };

      reaimgui.enable = true;

      jsReaScriptAPI.enable = true;
    };

    # Ugggh yet another config file to manage...
    resourceFiles.files."Scripts/Bird-Bird/Global Sampler/global_sampler_libraries/sampler_settings.json" = pkgs.writeText "global-sampler-settings.json" (builtins.toJSON globalSamplerSettings);
  };
}
