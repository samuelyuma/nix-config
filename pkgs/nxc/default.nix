{
  lib,
  writeShellApplication,
  nh,
  homeManager ? null,
  hostName,
  isLinux ? false,
  repo,
}:

writeShellApplication {
  name = "nxc";
  runtimeInputs = [ nh ] ++ lib.optional isLinux homeManager;
  text = ''
    repo=${lib.escapeShellArg repo}
    host_name=${lib.escapeShellArg hostName}
    is_linux=${if isLinux then "1" else "0"}

  ''
  + builtins.readFile ./nxc.sh;
}
