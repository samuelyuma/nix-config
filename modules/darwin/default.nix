{ pkgs, inputs, ... }:

{
  imports = [ ./mcp.nix ];

  environment.systemPackages = [
    inputs.self.packages.${pkgs.stdenv.hostPlatform.system}.anyscp
    inputs.self.packages.${pkgs.stdenv.hostPlatform.system}.dbdelve
    inputs.self.packages.${pkgs.stdenv.hostPlatform.system}.ego-lite
    inputs.self.packages.${pkgs.stdenv.hostPlatform.system}.kiri
    inputs.self.packages.${pkgs.stdenv.hostPlatform.system}.monocode
    inputs.self.packages.${pkgs.stdenv.hostPlatform.system}.rex
    inputs.self.packages.${pkgs.stdenv.hostPlatform.system}.synara
  ];

  fonts.packages = [ pkgs.nerd-fonts.geist-mono ];

  homebrew = {
    enable = true;
    onActivation.cleanup = "uninstall";

    taps = [ "yetanotherbrowser/tap" ];

    casks = [
      "athas"
      "chatgpt"
      "codex"
      "dbx"
      "discord"
      "dockdoor"
      "figma"
      "google-chrome"
      "google-gemini"
      "mos"
      "macs-fan-control"
      "obsidian"
      "opencode-desktop"
      "yetanotherbrowser/tap/yab"
      "zed"
      "zoom"
    ];
  };
}
