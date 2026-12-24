{
  lib,
  pkgs,
  ...
}:

{
  # The Rex plugin stores the leaf path it was installed with. Keep that path
  # stable across Home Manager generations.
  home.file.".local/bin/leaf".source = lib.getExe pkgs.leaf;

  # `leaf rex install` writes the plugin into Rex's config. It is safe to run
  # again after a version change, and a missing Rex install must not fail the
  # Home Manager activation.
  home.activation.leaf-rex = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    if [ -x "$HOME/.local/bin/leaf" ] && [ -x "${lib.getExe pkgs.rex}" ]; then
      LEAF_REX="${lib.getExe pkgs.rex}" "$HOME/.local/bin/leaf" rex install >/dev/null || true
    fi
  '';
}
