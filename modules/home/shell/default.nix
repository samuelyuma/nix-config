{
  config,
  host,
  lib,
  pkgs,
  ...
}:

let
  shell = import ../../shared/shell { inherit lib; };

  omzPlugins = "${pkgs.oh-my-zsh}/share/oh-my-zsh/plugins";

  omzPluginLines = lib.concatStringsSep "\n" (
    map (
      plugin:
      if plugin ? command then
        "if (( $+commands[${plugin.command}] )); then\n  zinit load ${omzPlugins}/${plugin.name}\nfi"
      else
        "zinit load ${omzPlugins}/${plugin.name}"
    ) shell.zsh.omzPlugins
  );

  zinitInit = ''
    typeset -gA ZINIT
    ZINIT[NO_ALIASES]=1
    ZINIT[HOME_DIR]="${config.home.homeDirectory}/.local/share/zinit"
    source ${pkgs.zinit}/share/zinit/zinit.zsh

    # The Oh My Zsh git aliases depend on helpers defined outside the plugin.
    source ${pkgs.oh-my-zsh}/share/oh-my-zsh/lib/git.zsh
    ${lib.replaceStrings [ "\n" ] [ "\n    " ] omzPluginLines}
  '';
in

{
  imports =
    lib.optionals (host.profile == "darwin") [ ./darwin.nix ]
    ++ lib.optionals (host.profile == "linux") [ ./linux.nix ];

  home = {
    sessionVariables.BAT_THEME = "base16";

    sessionPath = lib.mkMerge [
      [
        "/etc/profiles/per-user/${host.username}/bin"
        "/nix/var/nix/profiles/default/bin"
      ]
      (lib.mkOrder 1150 [
        "/usr/local/bin"
        "/usr/bin"
        "/bin"
        "/usr/sbin"
        "/sbin"
      ])
      (lib.mkOrder 1200 [ "${config.home.homeDirectory}/.local/bin" ])
    ];
  };

  programs = {
    starship = {
      enable = true;
      enableZshIntegration = true;
      settings = shell.starshipBase;
    };

    zsh = {
      enable = true;
      enableCompletion = true;
      autosuggestion.enable = true;
      syntaxHighlighting.enable = true;

      history = {
        inherit (shell.zsh.history)
          ignoreDups
          ignoreSpace
          save
          share
          size
          ;
        path = "${config.home.homeDirectory}/.zsh_history";
      };

      plugins = [
        {
          name = "zsh-completions";
          src = pkgs.zsh-completions;
          file = "share/zsh/site-functions";
        }
        {
          name = "fzf-tab";
          src = pkgs.zsh-fzf-tab;
          file = "share/fzf-tab/fzf-tab.plugin.zsh";
        }
      ];

      shellAliases = shell.zsh.zoxideAliases // {
        v = "nvim";
        vi = "nvim";
        cls = "clear";
        ls = "eza --color=auto --icons";
        l = "eza -l --icons";
        la = "eza -la --icons";
        lla = "eza -la --icons";
        lt = "eza --tree --icons";
        cat = "bat -p";
        rcat = "/bin/cat";
        grep = "grep --color=auto";
        df = "df -h";
        du = "du -h";
        cp = "cp -iv";
        mv = "mv -iv";
        mkdir = "mkdir -pv";
        path = "print -l $path";
      };

      initContent = lib.mkOrder 850 ''
        # /etc/zshrc normally loads bashcompinit. Load it here when that file is skipped.
        autoload -Uz bashcompinit && bashcompinit

        # Re-exec the login shell so the full zsh configuration is read again.
        # Clear Home Manager's guards so session variables are refreshed too.
        reload() {
          unset __HM_SESS_VARS_SOURCED __HM_ZSH_SESS_VARS_SOURCED
          exec zsh -l
        }

        # Keep zoxide's `zi` binding. zinit runs with NO_ALIASES.
        unalias zi 2>/dev/null || true
        ${zinitInit}
      '';
    };

    atuin = {
      enable = true;
      enableZshIntegration = true;
      settings.enter_accept = true;
    };

    direnv = {
      enable = true;
      nix-direnv.enable = true;
    };

    fzf = {
      enable = true;
      enableZshIntegration = true;
      defaultCommand = "fd --type f --hidden --follow --exclude .git";
      fileWidget.command = config.programs.fzf.defaultCommand;
      changeDirWidget.command = "fd --type d --hidden --follow --exclude .git";
      historyWidget.command = "";
    };

    yazi = {
      enable = true;
      enableZshIntegration = true;
    };

    zoxide = {
      enable = true;
      enableZshIntegration = true;
    };
  };
}
