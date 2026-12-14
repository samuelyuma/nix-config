{
  lib,
  stdenvNoCC,
  fetchurl,
  _7zz,
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "dbdelve";
  version = "0.8.0";

  src = fetchurl {
    url = "https://github.com/ShayanAbbas1/dbdelve/releases/download/v${finalAttrs.version}/DBDelve-${finalAttrs.version}.dmg";
    hash = "sha256-1aXUPEkoM8VbCrQmwTrJBIdHe6PrquArJEiPi4sx5JE=";
  };

  sourceRoot = "DBDelve.app";

  # undmg only supports HFS+; this DMG is APFS.
  nativeBuildInputs = [ _7zz ];

  dontConfigure = true;
  dontBuild = true;
  dontFixup = true;

  unpackPhase = ''
    runHook preUnpack
    7zz x -y -o. "$src"
    runHook postUnpack
  '';

  installPhase = ''
    runHook preInstall
    mkdir -p "$out/Applications/DBDelve.app"
    cp -R . "$out/Applications/DBDelve.app"
    runHook postInstall
  '';

  meta = {
    description = "Fast, native, multi-engine database client";
    homepage = "https://dbdelve.github.io/";
    license = lib.licenses.gpl3Only;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = [ "aarch64-darwin" ];
  };
})
