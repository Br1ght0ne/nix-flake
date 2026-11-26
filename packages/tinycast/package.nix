{
  fetchurl,
  lib,
  tinycast,
}:

# Backport https://github.com/NixOS/nixpkgs/pull/592443 until it reaches the flake's pin.
let
  stableVersion = "0.12.15";
in
if lib.versionAtLeast tinycast.version stableVersion then
  tinycast
else
  tinycast.overrideAttrs (
    finalAttrs: previousAttrs: {
      version = stableVersion;
      src = fetchurl {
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
  )
