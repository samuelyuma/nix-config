{
  config,
  host,
  lib,
  pkgs,
  ...
}:

let
  # Kiri's first-launch setup skips profiles containing this marker. These
  # profiles are Home Manager symlinks, so Kiri cannot write the marker itself.
  # Prefer the app's CLI so Kiri recognizes it as the same installation.
  kiriShellPath = ''
    # Added by Kiri: its docker and kiri commands (kiri setup --uninstall removes this)
    export PATH="$HOME/.kiri/bin:$PATH"
  '';
in
{
  modules.home.shell.platformInit = kiriShellPath;

  home = {
    # Global .NET tools are apphosts and do not find the SDK inside the Nix
    # store on their own. Keep this in sync with dotnet-sdk_10 in
    # modules/home/packages/darwin.nix.
    sessionVariables.DOTNET_ROOT = "${pkgs.dotnet-sdk_10}/share/dotnet";

    sessionPath = lib.mkOrder 1100 [
      "/run/current-system/sw/bin"
      "${config.home.homeDirectory}/.dotnet/tools"
      "/opt/homebrew/bin"
      "/opt/homebrew/sbin"
      "/usr/local/bin"
      "/usr/bin"
      "/bin"
      "/usr/sbin"
      "/sbin"
    ];
  };

  programs.zsh = {
    profileExtra = kiriShellPath;

    # macOS /etc/zshrc runs compinit before this file, so completion
    # initialization would run twice. Skip the system copy on macOS.
    envExtra = ''
      export NOSYSZSHRC=1
    '';

    shellAliases.ghosttyconf = "nano ${host.dotfilesDirectory}/modules/home/terminal/ghostty.conf";
  };
}
