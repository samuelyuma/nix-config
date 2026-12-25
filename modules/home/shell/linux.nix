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

  # Keep /usr/bin/zsh in /etc/passwd so SSH login still works. Hand off every
  # interactive /usr/bin/zsh process to Nix zsh so compiled plugins (like
  # fzf-tab) use Nix glibc. Match the executable instead of a sticky env var
  # so child shells still hand off after the first exec.
  programs.zsh.envExtra = ''
    if [[ -o interactive ]] && [[ "''${NIX_ZSH_EXEC_PID:-}" != "$$" ]]; then
      _nix_zsh="${config.home.profileDirectory}/bin/zsh"
      if [[ -x "$_nix_zsh" ]]; then
        _current_zsh="$(readlink -f "/proc/$$/exe" 2>/dev/null || true)"
        _target_zsh="$(readlink -f "$_nix_zsh" 2>/dev/null || true)"
        if [[ -n "$_current_zsh" && -n "$_target_zsh" && "$_current_zsh" != "$_target_zsh" ]]; then
          export NIX_ZSH_EXEC_PID=$$
          exec "$_nix_zsh" -l
        fi
        unset _current_zsh _target_zsh
      fi
      unset _nix_zsh
    else
      unset NIX_ZSH_EXEC_PID
    fi
  '';

  # Always show the hostname on the VPS. Keep the prompt character yellow.
  programs.starship.settings = {
    format = lib.mkForce shell.starshipLinux.format;
    inherit (shell.starshipLinux) hostname;
    character.success_symbol = lib.mkForce shell.starshipLinux.character.success_symbol;
  };
}
