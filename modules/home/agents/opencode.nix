{
  config,
  lib,
  ...
}:

{
  xdg.configFile."opencode/cli.json" = {
    force = true;
    text = builtins.toJSON {
      "$schema" = "https://opencode.ai/v2/cli.json";
      plugins = lib.optionals config.programs.herdr.enable [ "./herdr-opencode" ];
    };
  };
}
