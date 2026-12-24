usage() {
  cat <<'EOF'
nxc - manage the nix-config flake

Usage:
  nxc <command> [arguments]

Commands:
  apply              Build and activate the configuration
  build              Build the configuration without activating
  check              Run formatting and flake checks (includes lint and host build)
  fmt [args...]      Format the repository
  outdated [input...] Preview package changes (defaults to nixpkgs)
  update [input...]  Update flake inputs (all inputs when omitted)
  sync-skills        Update the personal agent-skills input
  sync-shell-bundle  Regenerate Ansible shell files from modules/shared/shell
  search <query...>  Search nixpkgs packages
  options <query...> Search NixOS, Home Manager, and nix-darwin options
  try <pkg...>       Open a shell with packages from the pinned nixpkgs
  rollback           Roll back to the previous system generation
  edit [target]      Edit the repository or a named target
  path               Print the repository path
  help               Show this help

Environment:
  NXC_REPO           Override repository discovery (current directory, then default)
  NXC_SYNC_SKILLS    Set to 0 to skip syncing personal skills on apply
  VISUAL, EDITOR     Editor used by `nxc edit` (default: nvim)
EOF
}

find_repo() {
  local candidate expected_host
  expected_host="hosts/$host_name/default.nix"

  if [ -n "${NXC_REPO:-}" ]; then
    candidate="$NXC_REPO"
    if [ ! -f "$candidate/flake.nix" ] || [ ! -f "$candidate/$expected_host" ]; then
      printf 'nxc: NXC_REPO does not point to the nix-config flake: %s\n' "$candidate" >&2
      return 1
    fi
    printf '%s\n' "$candidate"
    return 0
  fi

  if [ -f "$PWD/flake.nix" ] && [ -f "$PWD/$expected_host" ]; then
    printf '%s\n' "$PWD"
    return 0
  fi

  if [ ! -d "$repo" ] || [ ! -f "$repo/flake.nix" ] || [ ! -f "$repo/$expected_host" ]; then
    printf 'nxc: repository not found at %s\n' "$repo" >&2
    printf 'nxc: set NXC_REPO to the repository path\n' >&2
    return 1
  fi
  printf '%s\n' "$repo"
}

warn_untracked() {
  local untracked
  if command -v git >/dev/null 2>&1 && git -C "$repo" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    untracked=$(git -C "$repo" status --porcelain 2>/dev/null | grep '^??' || true)
    if [ -n "$untracked" ]; then
      printf 'warning: untracked files in %s will not be visible to Nix flakes:\n%s\n' "$repo" "$untracked" >&2
      printf 'hint: run git add <file> to stage them\n' >&2
    fi
  fi
}

sync_personal_skills() {
  if [ "${NXC_SYNC_SKILLS:-1}" = "0" ]; then
    return 0
  fi
  if ! nix flake update personal-skills; then
    printf 'warning: could not update personal skills; using the pinned revision\n' >&2
  fi
}

host_build_target() {
  if [ "$is_linux" -eq 1 ]; then
    printf '.#homeConfigurations.%s.activationPackage\n' "$host_name"
  else
    printf '.#darwinConfigurations.%s.system\n' "$host_name"
  fi
}

cmd_apply() {
  warn_untracked
  sync_personal_skills
  if [ "$is_linux" -eq 1 ]; then
    exec nh home switch "$repo" -c "$host_name"
  fi
  exec nix run .#activate
}

cmd_build() {
  warn_untracked
  if [ "$is_linux" -eq 1 ]; then
    exec nh home build "$repo" -c "$host_name"
  fi
  exec nh darwin build . -H "$host_name" -o result
}

cmd_check() {
  warn_untracked
  # Fast fail on formatting before flake check runs hooks, bundle check, and host build.
  nix fmt -- --ci
  nix flake check
}

cmd_sync_shell_bundle() {
  local bundle_out
  bundle_out=$(nix build .#shell-bundle --no-link --print-out-paths)
  install -m 0644 "$bundle_out/zshrc" "$repo/ansible/roles/shell/files/zshrc"
  install -m 0644 "$bundle_out/starship.toml" "$repo/ansible/roles/shell/files/starship.toml"
  printf 'Updated ansible/roles/shell/files/ from %s\n' "$bundle_out"
}

cmd_outdated() {
  local temp_dir preview_lock target before_drv after_drv before after
  warn_untracked
  if [ "$#" -eq 0 ]; then
    set -- nixpkgs
  fi
  temp_dir=$(cd "${TMPDIR:-/tmp}" && pwd -P)
  # Use a temporary lock file so the preview does not modify flake.lock.
  preview_lock=$(mktemp "$temp_dir/nxc-outdated.XXXXXXXX")
  trap 'rm -f -- "$preview_lock"' EXIT
  nix flake update --output-lock-file "$preview_lock" -- "$@"
  if cmp -s flake.lock "$preview_lock"; then
    printf 'Selected inputs are up to date.\n'
    return 0
  fi

  target=$(host_build_target)
  printf 'Evaluating current and preview configurations...\n' >&2
  before_drv=$(nix eval "$target.drvPath" --raw --no-write-lock-file)
  after_drv=$(nix eval "$target.drvPath" --raw --no-write-lock-file \
    --reference-lock-file "$preview_lock")
  if [ "$before_drv" = "$after_drv" ]; then
    printf 'Selected inputs changed, but the host configuration is unchanged.\n'
    return 0
  fi

  printf 'Building current and preview configurations as needed...\n' >&2
  before=$(nix build "$before_drv^out" --no-link --print-out-paths)
  after=$(nix build "$after_drv^out" --no-link --print-out-paths)
  # Show package-level changes between the current and preview closures.
  nix store diff-closures "$before" "$after"
}

cmd_try() {
  if [ "$#" -eq 0 ]; then
    printf 'nxc: try requires at least one package name\n' >&2
    exit 1
  fi
  local packages=()
  local command_args=()
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --command)
        shift
        command_args=("$@")
        break
        ;;
      *)
        packages+=("nixpkgs#$1")
        shift
        ;;
    esac
  done
  if [ "${#packages[@]}" -eq 0 ]; then
    printf 'nxc: try requires at least one package name\n' >&2
    exit 1
  fi
  if [ "${#command_args[@]}" -gt 0 ]; then
    exec nix shell --inputs-from "$repo" "${packages[@]}" --command "${command_args[@]}"
  fi
  exec nix shell --inputs-from "$repo" "${packages[@]}"
}

cmd_edit() {
  local target="${1:-}"
  local path
  local -a editor_cmd
  case "$target" in
    "")
      path="$repo"
      ;;
    flake)
      path="$repo/flake.nix"
      ;;
    hosts)
      path="$repo/flake/hosts.nix"
      ;;
    packages)
      path="$repo/modules/home/packages/default.nix"
      ;;
    packages-common)
      path="$repo/modules/home/packages/common.nix"
      ;;
    packages-workstation)
      path="$repo/modules/home/packages/workstation.nix"
      ;;
    packages-darwin)
      path="$repo/modules/home/packages/darwin.nix"
      ;;
    packages-linux)
      path="$repo/modules/home/packages/linux.nix"
      ;;
    agents)
      path="$repo/modules/home/agents/default.nix"
      ;;
    skills)
      path="$repo/modules/home/agents/skills.nix"
      ;;
    editor)
      path="$repo/modules/home/editor/default.nix"
      ;;
    shell)
      path="$repo/modules/home/shell/default.nix"
      ;;
    nix | nxc)
      path="$repo/modules/home/nxc.nix"
      ;;
    mcp)
      path="$repo/modules/shared/agents.nix"
      ;;
    ansible)
      path="$repo/ansible"
      ;;
    darwin)
      path="$repo/modules/darwin/default.nix"
      ;;
    linux)
      path="$repo/hosts/linux/default.nix"
      ;;
    readme)
      path="$repo/README.md"
      ;;
    *)
      path="$repo/$target"
      ;;
  esac
  if [ ! -e "$path" ]; then
    printf 'nxc: no such path: %s\n' "$path" >&2
    exit 1
  fi
  read -r -a editor_cmd <<<"${VISUAL:-${EDITOR:-nvim}}"
  exec "${editor_cmd[@]}" "$path"
}

resolved_repo=$(find_repo) || exit 1
repo="$resolved_repo"

command="${1:-help}"
shift || true

case "$command" in
  apply)
    cd "$repo" || exit 1
    cmd_apply
    ;;
  build)
    cd "$repo" || exit 1
    cmd_build
    ;;
  check)
    cd "$repo" || exit 1
    cmd_check
    ;;
  fmt)
    cd "$repo" || exit 1
    if [ "$#" -eq 0 ]; then
      exec nix fmt
    fi
    exec nix fmt -- "$@"
    ;;
  outdated)
    cd "$repo" || exit 1
    cmd_outdated "$@"
    ;;
  update)
    cd "$repo" || exit 1
    if [ "$#" -eq 0 ]; then
      exec nix flake update
    fi
    exec nix flake update "$@"
    ;;
  sync-skills)
    cd "$repo" || exit 1
    exec nix flake update personal-skills
    ;;
  sync-shell-bundle)
    cd "$repo" || exit 1
    cmd_sync_shell_bundle
    ;;
  search)
    if [ "$#" -eq 0 ]; then
      printf 'nxc: search requires at least one query term\n' >&2
      exit 1
    fi
    exec nh search "$@"
    ;;
  options)
    if [ "$#" -eq 0 ]; then
      printf 'nxc: options requires at least one query term\n' >&2
      exit 1
    fi
    cd "$repo" || exit 1
    exec nix run --inputs-from "$repo" "nixpkgs#manix" -- "$@"
    ;;
  try)
    cd "$repo" || exit 1
    cmd_try "$@"
    ;;
  rollback)
    cd "$repo" || exit 1
    if [ "$is_linux" -eq 1 ]; then
      exec home-manager switch --rollback
    fi
    exec sudo darwin-rebuild --rollback
    ;;
  edit)
    cmd_edit "$@"
    ;;
  path)
    printf '%s\n' "$repo"
    ;;
  help | --help | -h)
    usage
    ;;
  *)
    printf 'nxc: unknown command: %s\n' "$command" >&2
    usage >&2
    exit 2
    ;;
esac
