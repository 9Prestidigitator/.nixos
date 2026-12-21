{inputs, ...}: {
  flake.homeModules.discord = let
    plugins = {
      accountPanelServerProfile.enable = true;
      alwaysAnimate.enable = true;
      betterFolders.enable = true;
      blurNsfw.enable = true;
      callTimer.enable = true;
      copyFileContents.enable = true;
      copyUserUrls.enable = true;
      experiments.enable = true;
      fakeNitro = {
        enable = true;
        enableEmojiBypass = true;
        enableStickerBypass = true;
      };
      gifPaste.enable = true;
      noMosaic.enable = true;
      notificationVolume.enable = true;
      pinDms.enable = true;
      volumeBooster.enable = true;
      relationshipNotifier.enable = true;
      serverInfo.enable = true;
      spotifyCrack.enable = true;
      showHiddenChannels.enable = true;
      showHiddenThings.enable = true;
      whoReacted.enable = true;
    };
  in {
    imports = [inputs.nixcord.homeModules.nixcord];
    programs.nixcord = {
      enable = true;
      discord = {
        electron = {
          enable = true;
          clientMod = "vencord";
        };
        # New discord client, will try when it's available outside nitro
        phoenix = {
          enable = false;
          clientMod = "equicord";
        };
      };

      config = {
        transparent = true;
        plugins =
          plugins
          // {
            equicordPhoenix = plugins;
          };
      };
    };

    persist.directories = [
      ".cache/discord"
      ".config/discord"
    ];
  };
}
