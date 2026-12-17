{
  lib,
  stdenvNoCC,
  fetchurl,
}:
let
  inherit (stdenvNoCC) hostPlatform;
  inherit (hostPlatform) isDarwin;

  target =
    if isDarwin && hostPlatform.isAarch64 then
      {
        triple = "aarch64-apple-darwin";
        hash = "sha256-T6AlzJOnRLaWP05ToAjluj90tqOAYfSkfGOeHDAj4Ns=";
      }
    else if hostPlatform.isLinux && hostPlatform.isx86_64 then
      {
        triple = "x86_64-unknown-linux-musl";
        hash = "sha256-5OZQ+hZ3wN4vaDmmBA17F/MS0y8WPEArda9w6eWvGpE=";
      }
    else
      throw "rtk: unsupported platform ${hostPlatform.system}";
in
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "rtk";
  version = "0.48.0";

  src = fetchurl {
    url = "https://github.com/rtk-ai/rtk/releases/download/v${finalAttrs.version}/rtk-${target.triple}.tar.gz";
    inherit (target) hash;
  };

  sourceRoot = ".";

  dontConfigure = true;
  dontBuild = true;
  dontFixup = true;

  installPhase = ''
    runHook preInstall
    install -Dm755 rtk "$out/bin/rtk"
    runHook postInstall
  '';

  meta = {
    description = "CLI proxy that reduces LLM token consumption on common dev commands";
    homepage = "https://github.com/rtk-ai/rtk";
    license = lib.licenses.mit;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = [
      "aarch64-darwin"
      "x86_64-linux"
    ];
    mainProgram = "rtk";
  };
})
