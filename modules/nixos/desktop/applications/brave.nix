{
  flake.nixosModules.brave = {
    config,
    lib,
    pkgs,
    ...
  }: {
    programs.brave = {
      enable = true;
      extensions = [
        "hkgfoiooedgoejojocmhlaklaeopbecg"
        "gebbhagfogifgggkldgodflihgfeippi"
        "ioimlbgefgadofblnajllknopjboejda"
      ];
      package = pkgs.brave.override {
        commandLineArgs = "--enable-blink-features=MiddleClickAutoscroll" + lib.optionalString (config.environment.etc ? vimium) " --load-extension=/etc/vimium";
      };
    };

    xdg.mime.defaultApplications = {
      "x-scheme-handler/http" = ["com.brave.Browser.desktop"];
      "x-scheme-handler/https" = ["com.brave.Browser.desktop"];
    };

    home-manager.sharedModules = [{desktop.browser.name = "brave";}];

    persist.userDirs = [
      ".cache/BraveSoftware"
      ".config/BraveSoftware"
    ];
  };
}
