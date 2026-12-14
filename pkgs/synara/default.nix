{
  lib,
  stdenvNoCC,
  fetchurl,
  undmg,
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "synara";
  version = "1.7.0";

  src = fetchurl {
    url = "https://github.com/Emanuele-web04/synara/releases/download/v${finalAttrs.version}/Synara-${finalAttrs.version}-arm64.dmg";
    hash = "sha256-cch4fz3+lDRQtZtfD4Ph42wopJarR9N2v0iaubp/nXw=";
  };

  sourceRoot = "Synara.app";

  # Synara's updater writes beside the app, which is read-only here.
  # Update version/hash above instead.
  nativeBuildInputs = [ undmg ];

  dontConfigure = true;
  dontBuild = true;
  dontFixup = true;

  installPhase = ''
    runHook preInstall
    mkdir -p "$out/Applications/Synara.app"
    cp -R . "$out/Applications/Synara.app"
    runHook postInstall
  '';

  meta = {
    description = "Local-first workspace for coding agents";
    homepage = "https://www.trysynara.com/";
    license = lib.licenses.mit;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = [ "aarch64-darwin" ];
  };
})
