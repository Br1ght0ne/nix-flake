{
  lib,
  stdenvNoCC,
  fetchurl,
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "pi-bolt";
  version = "1.4.0";

  src = fetchurl {
    url = "https://github.com/opensec-git/Pi-Bolt/releases/download/bolt-v${finalAttrs.version}/pi-bolt-darwin-arm64.tar.gz";
    hash = "sha256-soU8n4WQxjR1+4liikgI+gpZVFtPumASV1AgJOXjrgo=";
  };

  dontBuild = true;
  dontFixup = true;

  installPhase = ''
    runHook preInstall
    mkdir -p "$out/bin" "$out/libexec/pi-bolt"
    cp -R . "$out/libexec/pi-bolt"
    ln -s ../libexec/pi-bolt/pi "$out/bin/pi-bolt"
    runHook postInstall
  '';

  meta = {
    description = "Pi coding agent compiled ahead of time";
    homepage = "https://github.com/opensec-git/Pi-Bolt";
    license = lib.licenses.mit;
    mainProgram = "pi-bolt";
    platforms = [ "aarch64-darwin" ];
  };
})
