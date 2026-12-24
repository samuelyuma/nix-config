{ lib }:
let
  allowUnfreeNames = [
    "antigravity-cli"
    "rex"
  ];

  allowUnfreePredicate = pkg: builtins.elem (lib.getName pkg) allowUnfreeNames;
  overlay = import ../pkgs;
in
{
  inherit
    allowUnfreeNames
    allowUnfreePredicate
    overlay
    ;

  pkgsFor =
    nixpkgs: system:
    import nixpkgs {
      inherit system;
      config = {
        inherit allowUnfreePredicate;
      };
      overlays = [ overlay ];
    };
}
