{ config, lib, ... }:

let
  shell = import ../../shared/shell { inherit lib; };
in

{
  home.sessionPath = lib.mkMerge [
    (lib.mkOrder 1100 [
      "${config.home.profileDirectory}/bin"
      "${config.home.homeDirectory}/.nix-profile/bin"
    ])
    (lib.mkOrder 1160 [
      "/usr/local/sbin"
    ])
  ];

  # Keep /usr/bin/zsh in /etc/passwd so SSH login still works. The interactive
  # shell then hands off to Nix zsh, so compiled plugins (like fzf-tab) use
  # Nix glibc.
  programs.zsh.envExtra = ''
    if [[ -o interactive ]] && [[ -z "''${NIX_ZSH_EXEC:-}" ]] && [[ -x "$HOME/.nix-profile/bin/zsh" ]]; then
      export NIX_ZSH_EXEC=1
      exec "$HOME/.nix-profile/bin/zsh" -l
    fi
  '';

  # Always show the hostname on the VPS. Keep the prompt character yellow.
  programs.starship.settings = {
    format = lib.mkForce shell.starshipLinux.format;
    inherit (shell.starshipLinux) hostname;
    character.success_symbol = lib.mkForce shell.starshipLinux.character.success_symbol;
  };
}
