{
  lib,
  stdenvNoCC,
  fetchurl,
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "leaf";
  version = "0.22.1";

  src = fetchurl {
    url = "https://github.com/DeepanshuMishraa/leaf/releases/download/v${finalAttrs.version}/leaf-aarch64-apple-darwin.tar.gz";
    hash = "sha256-OM0bva01RgZeejbpcam/s8F8mOyLxUav7YNZG1juos8=";
  };

  sourceRoot = ".";

  dontConfigure = true;
  dontBuild = true;
  dontFixup = true;

  installPhase = ''
    runHook preInstall
    install -Dm755 leaf "$out/bin/leaf"
    runHook postInstall
  '';

  meta = {
    description = "Terminal document reader, diff and pull request reviewer";
    homepage = "https://leaf.dipxsy.app/";
    license = lib.licenses.mit;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = [ "aarch64-darwin" ];
    mainProgram = "leaf";
  };
})
