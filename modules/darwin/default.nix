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

    casks = [
      "chatgpt"
      "codex"
      "dbx"
      "discord"
      "dockdoor"
      "figma"
      "ghostty"
      "google-chrome"
      "google-gemini"
      "helium-browser"
      "mos"
      "macs-fan-control"
      "markdown-preview"
      "obsidian"
      "opencode-desktop"
      "spotify"
      "steam"
      "telegram"
      "the-unarchiver"
      "whatsapp"
      "zed"
      "zoom"
    ];
  };
}
