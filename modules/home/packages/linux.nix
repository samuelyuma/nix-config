{ pkgs, ... }:

{
  home.packages = with pkgs; [
    # Linux system monitoring
    bottom
  ];
}
