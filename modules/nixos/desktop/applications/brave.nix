{
  flake.nixosModules.brave = {pkgs, ...}: {
    programs.brave = {
      enable = true;
      extensions = [
        "dbepggeogbaibhgnhhndojpepiihcmeb"
        "hkgfoiooedgoejojocmhlaklaeopbecg"
        "gebbhagfogifgggkldgodflihgfeippi"
        "ioimlbgefgadofblnajllknopjboejda"
      ];
      package = pkgs.brave.override {
        commandLineArgs = "--enable-blink-features=MiddleClickAutoscroll";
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
