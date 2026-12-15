{
  flake.nixosModules.vimium = {
    pkgs,
    lib,
    ...
  }: let
    # Saved preferences in each browser profile take precedence over these defaults.
    settings = {
      smoothScroll = true;
      scrollStepSize = 60;
      linkHintCharacters = "asdfghjklewcp";
      grabBackFocus = true;
      hideUpdateNotifications = true;
      helpDialog_showAdvancedCommands = true;
      newTabDestination = "browserNewTabPage";

      searchUrl = "https://www.google.com/search?q=";
      searchEngines = ''
        n: https://search.nixos.org/packages?query=%s Nix Packages
        no: https://search.nixos.org/options?query=%s NixOS Options
        nw: https://wiki.nixos.org/w/index.php?search=%s NixOS Wiki
        gh: https://github.com/search?q=%s GitHub
        yt: https://www.youtube.com/results?search_query=%s YouTube
        d: https://duckduckgo.com/?q=%s DuckDuckGo
        b: https://search.brave.com/search?q=%s Brave Search
        g: https://www.google.com/search?q=%s Google
        w: https://en.wikipedia.org/wiki/Special:Search?search=%s Wikipedia
      '';

      keyMappings = ''
        map J nextTab
        map K previousTab
      '';

      exclusionRules =
        map (host: {
          pattern = "https?://${host}/*";
          passKeys = "";
        }) [
          "mail\\.google\\.com"
          "drive\\.google\\.com"
          "docs\\.google\\.com"
          "calendar\\.google\\.com"
          "atoz\\.amazon\\.work"
          "((www|html|lite)\\.)?duckduckgo\\.com"
          "search\\.brave\\.com"
          "discord\\.com"
          "music\\.youtube\\.com"
          "open\\.spotify\\.com"
          "excalidraw\\.com"
          "(www\\.)?figma\\.com"
          "vscode\\.dev"
        ]
        ++ [
          {
            pattern = "https?://(www\\.)?youtube\\.com/*";
            passKeys = "j k l m f c t i";
          }
        ];
    };

    # Keep the unpacked extension ID stable across store paths, separate from the Web Store ID.
    publicKey = "MFkwEwYHKoZIzj0CAQYIKoZIzj0DAQcDQgAEA8navAo3dYfpj1M1ROKjo6r+N60AdSzvthMtU07DdszKI6BL9FomalPYYaOUl5xvncdhR43F24KhDv8k6PhSvQ==";

    vimium = pkgs.stdenvNoCC.mkDerivation rec {
      pname = "vimium";
      version = "2.4.2";

      src = pkgs.fetchFromGitHub {
        owner = "philc";
        repo = "vimium";
        rev = "v${version}";
        hash = "sha256-i4JT2moQSVGzygC4BDAqkjioCAJiFCo5Bc5pmIAfovE=";
      };

      postPatch = ''
        substituteInPlace manifest.json \
          --replace-fail '"manifest_version": 3,' '"manifest_version": 3, "key": "${publicKey}",'
        substituteInPlace lib/settings.js \
          --replace-fail 'const Settings = {' \
          ${lib.escapeShellArg "Object.assign(defaultOptions, ${builtins.toJSON settings}); const Settings = {"}
      '';

      installPhase = ''
        mkdir -p "$out"
        cp -r manifest.json background_scripts content_scripts icons lib pages resources MIT-LICENSE.txt "$out/"
      '';
    };
  in {
    environment.etc."vimium".source = vimium;
  };
}
