{
  pkgs,
  ...
}:

{
  home.packages = with pkgs; [
    # macOS containers and utilities
    mactop
    mole-cleaner

    # Terminal document reader and Rex plugin
    leaf
  ];
}
