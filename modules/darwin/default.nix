{ pkgs, ... }:

{
  imports = [ ./mcp.nix ];

  environment.systemPackages = [
    pkgs.ego-lite
    pkgs.rex
  ];

  fonts.packages = [ pkgs.nerd-fonts.geist-mono ];

  services.tailscale.enable = true;

  homebrew = {
    enable = true;
    onActivation = {
      autoUpdate = true;
      cleanup = "uninstall";
      upgrade = true;
    };

    taps = [ "yetanotherbrowser/tap" ];

    casks = [
      "athas"
      "dbx"
      "discord"
      "dockdoor"
      "figma"
      "google-chrome"
      "mos"
      "macs-fan-control"
      "obsidian"
      "yetanotherbrowser/tap/yab"
      "zoom"
    ];
  };
}
