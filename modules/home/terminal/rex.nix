{
  inputs,
  lib,
  host,
  ...
}:

let
  leaf = inputs.self.packages.${host.system}.leaf;
  rex = inputs.self.packages.${host.system}.rex;
in
{
  # The Rex plugin stores the leaf path it was installed with. Keep that path
  # stable across Home Manager generations.
  home.file.".local/bin/leaf".source = lib.getExe leaf;

  # `leaf rex install` writes the plugin into Rex's config. It is safe to run
  # again after a version change, and a missing Rex install must not fail the
  # Home Manager activation.
  home.activation.leaf-rex = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    if [ -x "$HOME/.local/bin/leaf" ] && [ -x "${lib.getExe rex}" ]; then
      LEAF_REX="${lib.getExe rex}" "$HOME/.local/bin/leaf" rex install >/dev/null || true
    fi
  '';
}
