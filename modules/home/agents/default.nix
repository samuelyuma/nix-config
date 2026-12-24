{ host, lib, ... }:

{
  imports = [
    ./opencode.nix
    ./instructions.nix
    ./skills.nix
  ]
  ++ lib.optionals (host.profile == "linux") [ ./mcp.nix ];
}
