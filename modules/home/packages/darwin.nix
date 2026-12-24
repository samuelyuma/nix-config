{
  pkgs,
  ...
}:

{
  home.packages = with pkgs; [
    # AI coding tools
    antigravity-cli

    # macOS containers and utilities
    mactop
    mole-cleaner

    # Terminal document reader and Rex plugin
    leaf
  ];
}
