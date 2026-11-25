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
    in
    {
      programs.google-chrome.enable = true;
      programs.rclone.enable = true;
      services.syncthing.enable = true;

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
