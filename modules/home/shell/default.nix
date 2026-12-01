{
  config,
  host,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.modules.home.shell;

  omzPlugins = "${pkgs.oh-my-zsh}/share/oh-my-zsh/plugins";

  zinitInit = ''
    typeset -gA ZINIT
    ZINIT[NO_ALIASES]=1
    ZINIT[HOME_DIR]="${config.home.homeDirectory}/.local/share/zinit"
    source ${pkgs.zinit}/share/zinit/zinit.zsh
    mkdir -p "$ZSH_CACHE_DIR/completions"

    # Git aliases depend on helpers defined outside the plugin.
    source ${pkgs.oh-my-zsh}/share/oh-my-zsh/lib/git.zsh
    zinit load ${omzPlugins}/git
    zinit load ${omzPlugins}/docker

    if (( $+commands[bun] )); then
      zinit load ${omzPlugins}/bun
    fi
    if (( $+commands[uv] )); then
      zinit load ${omzPlugins}/uv
    fi
    if (( $+commands[dotnet] )); then
      zinit load ${omzPlugins}/dotnet
    fi
    if (( $+commands[go] )); then
      zinit load ${omzPlugins}/golang
    fi
  '';
in

{
  imports =
    lib.optionals (host.profile == "darwin") [ ./darwin.nix ]
    ++ lib.optionals (host.profile == "linux") [ ./linux.nix ];

  options.modules.home.shell.platformInit = lib.mkOption {
    type = lib.types.lines;
    default = "";
  };

  config = {
    home = lib.mkMerge [
      {
        sessionVariables.BAT_THEME = "base16";

        sessionPath = [
          "/etc/profiles/per-user/${host.username}/bin"
          "/nix/var/nix/profiles/default/bin"
        ];
      }
      {
        sessionPath = lib.mkOrder 1200 [ "${config.home.homeDirectory}/.local/bin" ];
      }
    ];

    programs = {
      starship = {
        enable = true;
        enableZshIntegration = true;
        settings = builtins.fromTOML (builtins.readFile ./starship.toml);
      };

      zsh = {
        enable = true;
        enableCompletion = true;
        autosuggestion.enable = true;
        syntaxHighlighting.enable = true;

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

        shellAliases = {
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
          cd = "z";
          cdi = "zi";
          path = "print -l $path";

          zshconf = "nano ${host.dotfilesDirectory}/modules/home/shell/default.nix";
        };

        initContent = lib.mkOrder 850 ''
          # /etc/zshrc normally loads bashcompinit; keep it when that file is skipped.
          autoload -Uz bashcompinit && bashcompinit

          ${cfg.platformInit}

          # Re-exec the login shell so the full zsh configuration is read again.
          # Clear Home Manager's guards so session variables are refreshed too.
          reload() {
            unset __HM_SESS_VARS_SOURCED __HM_ZSH_SESS_VARS_SOURCED
            exec zsh -l
          }

          # Keep zoxide's `zi` binding; zinit runs with NO_ALIASES.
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

      zoxide = {
        enable = true;
        enableZshIntegration = true;
      };
    };
  };
}
