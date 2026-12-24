{ pkgs }:
# Render the shell files that Ansible copies to shell-only hosts.
let
  shell = import ./. { inherit (pkgs) lib; };
  zshrc = pkgs.writeText "zshrc" shell.standaloneZshrc;
  starshipToml = (pkgs.formats.toml { }).generate "starship.toml" shell.starshipStandalone;
in
pkgs.runCommand "shell-bundle" { } ''
  mkdir -p $out
  cp ${zshrc} $out/zshrc
  chmod 0644 $out/zshrc
  {
    echo "# Generated from modules/shared/shell/default.nix. Do not edit directly."
    cat ${starshipToml}
  } > $out/starship.toml
  chmod 0644 $out/starship.toml
''
