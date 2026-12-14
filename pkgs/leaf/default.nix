{
  lib,
  stdenvNoCC,
  fetchurl,
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "leaf";
  version = "0.21.0";

  src = fetchurl {
    url = "https://github.com/DeepanshuMishraa/leaf/releases/download/v${finalAttrs.version}/leaf-aarch64-apple-darwin.tar.gz";
    hash = "sha256-2VgLVdtWHE+Dlgw6fSAbVo36CkZpAqojtxl6jEdTBRg=";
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
