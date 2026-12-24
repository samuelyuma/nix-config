{
  config,
  lib,
  pkgs,
  ...
}:

{
  home = {
    packages = with pkgs; [
      air
      bun
      dotnet-sdk_10
      go_1_27
      golangci-lint
      gopls
      moon
      pipreqs
      typst
    ];

    # Global .NET tools are apphosts and do not find the SDK inside the Nix
    # store on their own. Declared alongside dotnet-sdk_10 so they stay in sync.
    sessionVariables.DOTNET_ROOT = "${pkgs.dotnet-sdk_10}/share/dotnet";

    sessionPath = lib.mkOrder 1100 [
      "${config.home.homeDirectory}/.dotnet/tools"
    ];
  };
}
