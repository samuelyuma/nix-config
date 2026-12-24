{ lib }:
let
  starshipBase = builtins.fromTOML (builtins.readFile ./starship.toml);

  # Linux hosts always show the hostname and use a yellow prompt character.
  # Home Manager's Linux module and the Ansible bundle share these overrides.
  starshipLinux = {
    format = "$hostname" + starshipBase.format;
    hostname = {
      ssh_only = false;
      format = "\\[$hostname\\]($style) ";
      style = "bold yellow";
    };
    character = {
      success_symbol = "[>](bold yellow)";
    };
  };

  starshipStandalone = starshipBase // {
    inherit (starshipLinux) format hostname;
    character = starshipBase.character // starshipLinux.character;
  };

  # Shell settings shared by Home Manager and the portable Ansible zshrc.
  zsh = {
    history = {
      size = 10000;
      save = 10000;
      share = true;
      ignoreDups = true;
      ignoreSpace = true;
    };

    zoxideAliases = {
      cd = "z";
      cdi = "zi";
    };

    omzPlugins = [
      { name = "git"; }
      {
        name = "docker";
        command = "docker";
      }
      {
        name = "bun";
        command = "bun";
      }
      {
        name = "uv";
        command = "uv";
      }
      {
        name = "dotnet";
        command = "dotnet";
      }
      {
        name = "golang";
        command = "go";
      }
    ];
  };

  historyOpts = lib.concatStringsSep " " (
    lib.optional zsh.history.share "share_history"
    ++ lib.optional zsh.history.ignoreDups "hist_ignore_dups"
    ++ lib.optional zsh.history.ignoreSpace "hist_ignore_space"
  );

  omzStandalone = lib.concatMapStringsSep "\n" (
    plugin:
    if plugin ? command then
      "(( $+commands[${plugin.command}] )) && zinit snippet OMZP::${plugin.name}"
    else
      "zinit snippet OMZP::${plugin.name}"
  ) zsh.omzPlugins;

  # Render the portable zshrc that Ansible copies to shell-only hosts.
  standaloneZshrc = ''
    # Generated from modules/shared/shell/default.nix. Do not edit directly.
    export PATH="$HOME/.local/bin:$PATH"

    HISTFILE="$HOME/.zsh_history"
    HISTSIZE=${toString zsh.history.size}
    SAVEHIST=${toString zsh.history.save}
    setopt ${historyOpts}

    # Configure zinit.
    typeset -gA ZINIT
    ZINIT[HOME_DIR]="$HOME/.local/share/zinit"
    # zinit defines aliases such as zi that clash with zoxide. Disable them.
    ZINIT[NO_ALIASES]=1
    source "$ZINIT[HOME_DIR]/zinit.git/zinit.zsh"

    # Load Oh My Zsh git helpers and plugins.
    zinit snippet OMZ::lib/git.zsh
    ${omzStandalone}

    # Add completions before compinit.
    zinit light zsh-users/zsh-completions
    autoload -Uz compinit && compinit
    zstyle ':completion:*' menu select
    zstyle ':completion:*' matcher-list 'm:{a-zA-Z}={A-Za-z}'

    # Load suggestions, fuzzy tab completion, and syntax highlighting.
    zinit light zsh-users/zsh-autosuggestions
    zinit light Aloxaf/fzf-tab
    zinit light zsh-users/zsh-syntax-highlighting

    # Load fzf key bindings and completion from the Ubuntu package.
    [[ -f /usr/share/doc/fzf/examples/key-bindings.zsh ]] && source /usr/share/doc/fzf/examples/key-bindings.zsh
    [[ -f /usr/share/doc/fzf/examples/completion.zsh ]] && source /usr/share/doc/fzf/examples/completion.zsh

    # Load zoxide and set its aliases when zoxide is installed.
    if (( $+commands[zoxide] )); then
      eval "$(zoxide init zsh)"
      alias cd='${zsh.zoxideAliases.cd}'
      alias cdi='${zsh.zoxideAliases.cdi}'
    fi

    reload() {
      exec zsh -l
    }

    eval "$(starship init zsh)"
  '';
in
{
  inherit
    standaloneZshrc
    starshipBase
    starshipLinux
    starshipStandalone
    zsh
    ;
}
