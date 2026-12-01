{ config, lib, ... }:

{
  home.sessionPath = lib.mkOrder 1100 [
    "${config.home.profileDirectory}/bin"
    "${config.home.homeDirectory}/.nix-profile/bin"
    "/usr/local/bin"
    "/usr/local/sbin"
    "/usr/bin"
    "/bin"
    "/usr/sbin"
    "/sbin"
  ];

  programs.zsh.envExtra = "";
}
