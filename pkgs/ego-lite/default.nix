{
  lib,
  stdenvNoCC,
  fetchurl,
  undmg,
}:

stdenvNoCC.mkDerivation (_finalAttrs: {
  pname = "ego-lite";
  version = "0.6.4.23";

  src = fetchurl {
    # The vendor rotates the token in the CDN path on each release.
    url = "https://cdn.ego.app/setup/macos/arm64/egolite-fHoqgZ74bOEM.dmg";
    hash = "sha256-ljFJBVVclmwb8j2iYEmYtA4fCjnqvxL93oEJ3B/Dwr8=";
  };

  sourceRoot = "ego lite.app";

  nativeBuildInputs = [ undmg ];

  dontConfigure = true;
  dontBuild = true;
  dontFixup = true;

  installPhase = ''
    runHook preInstall
    mkdir -p "$out/Applications/ego lite.app" "$out/bin"
    cp -R . "$out/Applications/ego lite.app"
    ln -s "$out/Applications/ego lite.app/Contents/Frameworks/ego Framework.framework/Versions/Current/Helpers/ego-browser" "$out/bin/ego-browser"
    runHook postInstall
  '';

  meta = {
    description = "Chromium browser for AI agents with isolated Spaces";
    homepage = "https://lite.ego.app/";
    license = lib.licenses.mit;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = [ "aarch64-darwin" ];
    mainProgram = "ego-browser";
  };
})
