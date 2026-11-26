{ den, ... }:
{
  den.aspects.essential-apps.includes = [
    (den.batteries.unfree [
      "google-chrome"
      "raycast"
    ])
  ];

  den.aspects.essential-apps.homeManager =
    {
      config,
      lib,
      pkgs,
      self',
      ...
    }:
    let
      # The older nixpkgs build cannot open databases already migrated by 2.14.
      raycast =
        if lib.versionAtLeast pkgs.raycast.version "2.14.0.0" then
          pkgs.raycast
        else
          pkgs.raycast.overrideAttrs {
            version = "2.14.0.0";
            src = pkgs.fetchurl {
              name = "Raycast.dmg";
              url = "https://x-r2.raycast-releases.com/Raycast_2.14.0.0_d39ace2418_arm64.dmg";
              hash = "sha256-LRZjKGRAmAnuho+m2Gv2MWw5Mbiu1X4x7K8Cj3SK7ik=";
            };
          };

      # Backport https://github.com/NixOS/nixpkgs/pull/592443 until it reaches the flake's pin.
      tinycastVersion = "0.12.15";
      tinycast =
        if lib.versionAtLeast pkgs.tinycast.version tinycastVersion then
          pkgs.tinycast
        else
          pkgs.tinycast.overrideAttrs (
            finalAttrs: previousAttrs: {
              version = tinycastVersion;
              src = pkgs.fetchurl {
                url = "https://github.com/abue-ammar/tinycast/releases/download/v${finalAttrs.version}/Tinycast-Universal-${finalAttrs.version}.dmg";
                hash = "sha256-Y46e+oJ1U+w4lb+GgKXcRDyUvBq/z8cjtwmN1vVIF24=";
              };

              sourceRoot = "Tinycast.app";
              installPhase = ''
                runHook preInstall

                mkdir -p "$out/Applications/Tinycast.app"
                cp -R . "$out/Applications/Tinycast.app"

                runHook postInstall
              '';

              passthru = builtins.removeAttrs (previousAttrs.passthru or { }) [ "updateScript" ];
              meta = previousAttrs.meta // {
                description = "Native macOS launcher with hotkeys and clipboard history";
                license = lib.licenses.agpl3Plus;
              };
            }
          );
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

      # Keep the writable app copy from updating beyond the Nix-managed version.
      home.activation.disableRaycastUpdates =
        lib.hm.dag.entryBetween [ "copyApps" "setupLaunchAgents" ] [ "writeBoundary" ]
          ''
            run /usr/bin/defaults write com.raycast.macos DisableAutomaticUpdates -bool true
          '';

      # Replace the login item removed with the old Homebrew installation.
      launchd.agents.raycast = {
        enable = true;
        config = {
          ProgramArguments = [ "${raycast}/Applications/Raycast.app/Contents/MacOS/Raycast" ];
          RunAtLoad = true;
        };
      };
      home.packages = [
        raycast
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
