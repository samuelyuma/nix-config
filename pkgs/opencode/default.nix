{
  lib,
  stdenv,
  stdenvNoCC,
  fetchurl,
  gnutar,
  makeWrapper,
  ripgrep,
  autoPatchelfHook,
}:
let
  inherit (stdenvNoCC) hostPlatform;
  inherit (hostPlatform) isDarwin;

  sources = {
    aarch64-darwin = {
      platform = "darwin-arm64";
      hash = "sha256-eEWxbD04A8YUbKFurwsJwdAfS7Mbd3w2ZHyf7had9h4=";
    };
    x86_64-linux = {
      platform = "linux-x64";
      hash = "sha256-9nuxXHVYy3pcTlIvJ+lS2zlBBwNvRLYSOtQczGBqy3s=";
    };
  };

  source =
    sources.${hostPlatform.system} or (throw "opencode: unsupported platform ${hostPlatform.system}");
in
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "opencode";
  version = "2.6.4";

  src = fetchurl {
    url = "https://registry.npmjs.org/@opencode/cli-${source.platform}/-/cli-${source.platform}-${finalAttrs.version}.tgz";
    inherit (source) hash;
  };

  dontUnpack = true;
  dontConfigure = true;
  dontBuild = true;
  dontStrip = true;

  nativeBuildInputs = [
    gnutar
    makeWrapper
  ]
  ++ lib.optional (!isDarwin) autoPatchelfHook;

  buildInputs = lib.optionals (!isDarwin) [ stdenv.cc.cc.lib ];

  installPhase = ''
    runHook preInstall

    tar -xzf "$src" -C "$TMPDIR" package/bin/opencode
    install -Dm755 "$TMPDIR/package/bin/opencode" "$out/libexec/opencode"

    makeWrapper "$out/libexec/opencode" "$out/bin/opencode" \
      --set OPENCODE_DISABLE_AUTOUPDATE true \
      --prefix PATH : "${lib.makeBinPath [ ripgrep ]}"

    runHook postInstall
  '';

  meta = {
    description = "AI coding agent built for the terminal";
    homepage = "https://opencode.ai/";
    license = lib.licenses.mit;
    mainProgram = "opencode";
    platforms = builtins.attrNames sources;
  };
})
