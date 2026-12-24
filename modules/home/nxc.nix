{
  host,
  inputs,
  pkgs,
  ...
}:

{
  home.packages = [
    (pkgs.callPackage ../../pkgs/nxc {
      repo = host.dotfilesDirectory;
      hostName = host.name;
      isLinux = host.profile == "linux";
      homeManager = inputs.home-manager.packages.${host.system}.home-manager;
    })
  ];
}
