{ host, lib, ... }:

{
  imports = [ ./common.nix ] ++ lib.optionals (host.profile == "darwin") [ ./darwin.nix ];
}
