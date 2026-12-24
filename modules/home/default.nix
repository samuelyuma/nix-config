{ host, lib, ... }:

{
  imports = [
    ./agents
    ./editor
    ./nxc.nix
    ./packages
    ./security
    ./shell
    ./vcs
  ]
  ++ lib.optionals (host.profile == "darwin") [
    ./terminal
  ];

  home = {
    inherit (host) homeDirectory username;
    stateVersion = "26.05";
  };
}
