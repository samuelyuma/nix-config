{
  pkgs,
  ...
}:

{
  home.packages = with pkgs; [
    # macOS containers and utilities
    cloudflared
    mactop
    mole-cleaner

    # Terminal document reader and Rex plugin
    leaf
  ];
}
