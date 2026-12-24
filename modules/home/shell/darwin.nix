{ lib, ... }:

{
  home.sessionPath = lib.mkOrder 1100 [
    "/run/current-system/sw/bin"
    "/opt/homebrew/bin"
    "/opt/homebrew/sbin"
  ];

  # macOS /etc/zshrc runs compinit before this file, so completion
  # initialization would run twice. Skip the system copy on macOS.
  programs.zsh.envExtra = ''
    export NOSYSZSHRC=1
  '';
}
