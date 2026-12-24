{
  config,
  host,
  lib,
  pkgs,
  ...
}:

{
  home = {
    packages = with pkgs; [
      age
      sops
    ];

    sessionVariables.SOPS_AGE_KEY_FILE = "${config.home.homeDirectory}/.config/sops/age/keys.txt";

    # Run sops-nix after setupLaunchAgents so the launch agent exists before secrets are rendered.
    activation.sops-nix = lib.mkIf (host.profile == "darwin") (
      lib.hm.dag.entryAfter [ "setupLaunchAgents" ] (lib.mkDefault "")
    );
  };

  sops = {
    age.keyFile = config.home.sessionVariables.SOPS_AGE_KEY_FILE;
    defaultSopsFile = ../../../secrets/secrets.yaml;
  };
}
