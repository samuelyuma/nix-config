---
name: bump-opencode
description: Bump the pinned OpenCode CLI version and hashes in pkgs/opencode. Use when asked to update, upgrade, or bump OpenCode.
---

# Bump OpenCode

1. Get the target version. Ask the user if it was not given.
2. In `pkgs/opencode/default.nix`, set `version = "<new>"` and update `hash = lib.fakeHash;` for each platform in `sources` (`aarch64-darwin` and `x86_64-linux`).
3. Stage the package file, then run `nix build .#opencode` (or prefetch each tarball URL with `nix store prefetch-file`) to get the real `sha256-...` hash for each platform and update `sources`.
4. Run `nix build .#opencode` and `./result/bin/opencode --version`; confirm the new version.
5. Run `nix flake check`.
6. Do not activate. Tell the user to run `nxc apply`.

Do not write the version in README or docs.
