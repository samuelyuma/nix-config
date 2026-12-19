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

  # Keep /usr/bin/zsh in /etc/passwd for SSH safety, then hand off interactive
  # shells to Nix zsh so compiled plugins (like fzf-tab) match Nix glibc.
  programs.zsh.envExtra = ''
    if [[ -o interactive ]] && [[ -z "''${NIX_ZSH_EXEC:-}" ]] && [[ -x "$HOME/.nix-profile/bin/zsh" ]]; then
      export NIX_ZSH_EXEC=1
      exec "$HOME/.nix-profile/bin/zsh" -l
    fi
  '';

  programs.starship.settings = {
    format = lib.mkForce (
      builtins.concatStringsSep "" [
        "$hostname"
        "$directory"
        "$git_branch"
        "$git_status"
        "$nodejs"
        "$python"
        "$bun"
        "$golang"
        "$fill"
        "$time"
        "$line_break"
        "$character"
      ]
    );

    hostname = {
      ssh_only = false;
      format = "\\[$hostname\\]($style) ";
      style = "bold yellow";
    };

    character.success_symbol = lib.mkForce "[>](bold yellow)";
  };
}
