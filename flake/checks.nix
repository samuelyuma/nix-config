{
  self,
  inputs,
  pkgs,
  host,
  localChecks,
}:
let
  inherit (pkgs) lib;
  shellBundle = self.packages.${host.system}.shell-bundle;
  shellBundleCheck =
    pkgs.runCommand "shell-bundle-check" { nativeBuildInputs = [ pkgs.diffutils ]; }
      ''
        diff -u ${../ansible/roles/shell/files/zshrc} ${shellBundle}/zshrc
        diff -u ${../ansible/roles/shell/files/starship.toml} ${shellBundle}/starship.toml
        touch $out
      '';
in
{
  hooks = localChecks pkgs host;
  shell-bundle-check = shellBundleCheck;
}
// lib.optionalAttrs (host.class == "darwin") {
  ${host.name} = self.darwinConfigurations.${host.name}.system;
  # A fresh activation needs setupLaunchAgents to run before sops-nix.
  sops-activation-order =
    let
      dag = import (inputs.home-manager.outPath + "/modules/lib/dag.nix") { inherit lib; };
      activation =
        self.darwinConfigurations.${host.name}.config.home-manager.users.${host.username}.home.activation;
      order = map (entry: entry.name) (dag.topoSort activation).result;
      index = name: lib.lists.findFirstIndex (entry: entry == name) null order;
    in
    assert index "setupLaunchAgents" < index "sops-nix";
    pkgs.runCommand "sops-activation-order" { } "touch $out";
}
// lib.optionalAttrs (host.class == "home") {
  home-manager = self.homeConfigurations.${host.name}.activationPackage;
}
