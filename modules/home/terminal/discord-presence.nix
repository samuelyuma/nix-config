{
  config,
  lib,
  pkgs,
  ...
}:

{
  launchd.agents.herdr-discord-presence = {
    enable = true;
    config = {
      Label = "org.herdr.discord-presence";
      ProgramArguments = [
        (lib.getExe pkgs.nodejs)
        "${./discord-presence.mjs}"
      ];
      EnvironmentVariables = {
        HC_BIN = lib.getExe' config.programs.herdr.core.package "hc";
        HERDR_APP_BIN = lib.getExe' config.programs.herdr.desktop.package "herdr-app";
      };
      RunAtLoad = true;
      KeepAlive = true;
      ProcessType = "Background";
      StandardOutPath = "${config.home.homeDirectory}/Library/Logs/herdr-discord-presence.log";
      StandardErrorPath = "${config.home.homeDirectory}/Library/Logs/herdr-discord-presence.log";
    };
  };
}
