{ host, ... }:

{
  imports = [
    ./agents
    ./editor
    ./nxc.nix
    ./packages
    ./security
    ./shell
    ./terminal
    ./vcs
  ];

  home = {
    inherit (host) homeDirectory username;
    stateVersion = "26.05";
  };
}
