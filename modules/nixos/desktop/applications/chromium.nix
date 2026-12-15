{
  flake.nixosModules.chromium = {
    config,
    lib,
    pkgs,
    ...
  }: {
    environment.systemPackages = [
      (pkgs.chromium.override {commandLineArgs = lib.optionalString (config.environment.etc ? vimium) "--load-extension=/etc/vimium";})
    ];

    programs.chromium = {
      enable = true;
      extensions = [
        "hkgfoiooedgoejojocmhlaklaeopbecg"
        "gebbhagfogifgggkldgodflihgfeippi"
        "ioimlbgefgadofblnajllknopjboejda"
      ];
    };
  };
}
