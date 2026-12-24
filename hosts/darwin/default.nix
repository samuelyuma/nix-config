{ host, lib, ... }:
let
  nixpkgsConfig = import ../../flake/nixpkgs.nix { inherit lib; };
in
{
  imports = [ ../../modules/darwin ];

  nix.enable = false;
  nixpkgs = {
    hostPlatform = host.system;
    config = {
      inherit (nixpkgsConfig) allowUnfreePredicate;
    };
    overlays = [ nixpkgsConfig.overlay ];
  };
  system.primaryUser = host.username;
  system.stateVersion = 6;

  users.users.${host.username}.home = host.homeDirectory;
}
