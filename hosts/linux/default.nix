{
  pkgs,
  ...
}:

{
  imports = [ ../../modules/home ];

  targets.genericLinux.enable = true;

  # The VPS applies committed flake.lock state from Mac; avoid dirtying flake.lock on apply.
  home.sessionVariables.NXC_SYNC_SKILLS = "0";

  programs.nh = {
    enable = true;
    clean = {
      enable = true;
      dates = "weekly";
      extraArgs = "--keep-since 7d --keep 3";
    };
  };

  home.file = {
    ".docker/cli-plugins/docker-compose".source = "${pkgs.docker-compose}/bin/docker-compose";
    ".docker/cli-plugins/docker-buildx".source = "${pkgs.docker-buildx}/bin/docker-buildx";
  };
}
