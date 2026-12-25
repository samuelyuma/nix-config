{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:

let
  herdrHome = "${config.xdg.configHome}/herdr-app";
  src = inputs.herdr-powertools;

  syncScript = pkgs.writeShellScript "sync-herdr-powertools" ''
    set -eu

    herdr_home="${herdrHome}"
    src="${src}"
    mkdir -p "$herdr_home/layouts" "$herdr_home/mods"

    # Herdr does not hot-reload mods through symlinks, so copy real files.
    layout_dst="$herdr_home/layouts/herdr-powertools.json"
    if [ -L "$layout_dst" ]; then
      rm "$layout_dst"
    fi
    install -m 0644 "$src/layouts/herdr-powertools.json" "$layout_dst"

    for pkg_mods in "$src"/packages/*/mods; do
      [ -d "$pkg_mods" ] || continue
      for mod in "$pkg_mods"/*; do
        [ -d "$mod" ] || continue
        name="$(basename "$mod")"
        if [ "$name" = "spotify-mini" ]; then
          continue
        fi
        dst="$herdr_home/mods/$name"
        if [ -L "$dst" ]; then
          rm "$dst"
        fi
        mkdir -p "$dst"
        ${lib.getExe pkgs.rsync} -a --delete --chmod=u+w "$mod/" "$dst/"
      done
    done

    # Merge missing keys only so existing user bindings (such as cmd-p) stay intact.
    ${lib.getExe pkgs.python3} - "$src/keys.json" "$herdr_home/keys.json" <<'PY'
    import json
    import os
    import pathlib
    import sys
    import tempfile

    src_path = pathlib.Path(sys.argv[1])
    dst_path = pathlib.Path(sys.argv[2])

    cur = json.loads(dst_path.read_text()) if dst_path.exists() else {}
    new = json.loads(src_path.read_text())
    changed = False

    for sec, mapping in new.items():
        target = cur.setdefault(sec, {})
        for key, action in mapping.items():
            if "spotify-mini" in action:
                continue
            if key in target:
                continue
            target[key] = action
            changed = True

    if changed or not dst_path.exists():
        fd, tmp = tempfile.mkstemp(dir=dst_path.parent, prefix=".keys-", suffix=".tmp")
        try:
            with os.fdopen(fd, "w") as f:
                json.dump(cur, f, indent=2)
                f.write("\n")
            os.chmod(tmp, 0o644)
            os.replace(tmp, dst_path)
        except Exception:
            if os.path.exists(tmp):
                os.unlink(tmp)
            raise
    PY
  '';
in
{
  home.activation.herdr-powertools = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    run ${syncScript}
  '';
}
