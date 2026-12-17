{
  pkgs,
  inputs,
  host,
  ...
}:
let
  inherit (inputs.self.packages.${host.system})
    docker-credential-osxkeychain
    leaf
    ;
in

{
  home.packages = with pkgs; [
    # macOS-only language and development tooling
    air
    bun
    dotnet-sdk_10
    go_1_27
    golangci-lint
    gopls
    moon
    pipreqs
    typst

    # AI coding tools
    antigravity-cli

    # macOS containers and utilities
    docker-credential-osxkeychain
    mactop
    mole-cleaner

    # Terminal document reader and Rex plugin
    leaf
  ];
}
