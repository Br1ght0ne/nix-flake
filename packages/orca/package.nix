{
  lib,
  stdenvNoCC,
  fetchurl,
  unzip,
}:

stdenvNoCC.mkDerivation rec {
  pname = "orca";
  version = "1.4.280";

  src = fetchurl {
    url = "https://github.com/stablyai/orca/releases/download/v${version}/Orca-${version}-arm64-mac.zip";
    hash = "sha256-9oAzZ1n95xaAQQKo8F57GvjNm3xv77chT5f+PD5wEoQ=";
  };

  nativeBuildInputs = [ unzip ];
  sourceRoot = ".";
  strictDeps = true;
  dontBuild = true;
  dontFixup = true;

  installPhase = ''
    runHook preInstall
    mkdir -p "$out/Applications"
    cp -R Orca.app "$out/Applications/"
    runHook postInstall
  '';

  meta = {
    description = "Agent development environment for parallel coding agents";
    homepage = "https://orca.dev/";
    license = lib.licenses.mit;
    platforms = [ "aarch64-darwin" ];
    mainDarwinApp = "Orca.app";
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
}
