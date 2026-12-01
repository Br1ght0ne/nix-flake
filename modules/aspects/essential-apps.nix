{ den, ... }:
{
  den.aspects.essential-apps.includes = [ (den.batteries.unfree [ "google-chrome" ]) ];

  den.aspects.essential-apps.homeManager =
    {
      config,
      lib,
      pkgs,
      self',
      ...
    }:
    let
      tinycastVersion = "0.17.0";
      tinycast =
        if lib.versionAtLeast pkgs.tinycast.version tinycastVersion then
          pkgs.tinycast
        else
          pkgs.tinycast.overrideAttrs {
            version = tinycastVersion;
            src = pkgs.fetchurl {
              url = "https://github.com/abue-ammar/tinycast/releases/download/v${tinycastVersion}/Tinycast-Universal-${tinycastVersion}.dmg";
              hash = "sha256-Wdq8L1fY/s/mdnyPKMHJpFUrlwBI+UVLM8Rrf30Fowk=";
            };
          };
    in
    {
      programs.google-chrome.enable = true;
      programs.rclone.enable = true;
      services.syncthing.enable = true;

      # Keep Tinycast's mirror writable and give preferences saved in the app precedence.
      home.activation.tinycastSettings = lib.hm.dag.entryAfter [ "linkGeneration" ] (
        lib.hm.generators.mkImpureConfigMerger {
          inherit pkgs;
          format = "json";
          empty = "{}";
          path = "${config.home.homeDirectory}/.config/tinycast/settings.json";
          staticSettings = ../_assets/tinycast/settings.json;
          jqOperation = "$static * $dynamic";
          mode = "600";
        }
      );

      home.packages = [
        tinycast
        pkgs.proton-pass
        pkgs.itsycal
        self'.packages.thaw
      ];
    };
  den.aspects.essential-apps.darwin.homebrew.casks = [
    # macOS requires the real app in /Applications to activate its extensions.
    "protonvpn"
    # Keep the native Telegram client; nixpkgs packages Telegram Desktop.
    "telegram"
  ];
}
