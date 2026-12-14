{
  lib,
  stdenvNoCC,
  fetchurl,
  _7zz,
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "rex";
  version = "1.0.0-2275";

  src = fetchurl {
    url = "https://dl.superlogical.com/public/rex-app/stable/Rex-${finalAttrs.version}.dmg";
    hash = "sha256-bDkZ7sG1zKglqY/LvMSTadlmOuCRzz7IHbShTUCkbb0=";
  };

  sourceRoot = "Rex/Rex.app";

  # The DMG uses UDIF LZMA compression; 7zz extracts it.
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
    mkdir -p "$out/Applications/Rex.app" "$out/bin"
    cp -R . "$out/Applications/Rex.app"
    ln -s "$out/Applications/Rex.app/Contents/Helpers/Rex Server.rex/Contents/MacOS/rex" "$out/bin/rex"
    runHook postInstall
  '';

  meta = {
    description = "Terminal for sessions across machines";
    homepage = "https://www.superlogical.com/rex";
    license = lib.licenses.unfree;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = [
      "aarch64-darwin"
      "x86_64-darwin"
    ];
    mainProgram = "rex";
  };
})
