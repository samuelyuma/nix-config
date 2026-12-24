# nix-config

Declarative configuration for macOS (`aarch64-darwin`) and Linux
(`x86_64-linux`), both for user `yumx`. The Mac uses nix-darwin and Home Manager;
Linux uses standalone Home Manager.

## Table of Contents

- [Overview](#overview)
- [Layout](#layout)
  - [Detailed Structure](docs/STRUCTURE.md)
- [Linux Host](#linux-host)
- [Shell Styling](#shell-styling)
- [Quick Start](#quick-start)
- [Checks](#checks)
- [Everyday Commands](#everyday-commands)
- [Daily Workflow](#daily-workflow)
- [Agent Skills](#agent-skills)
- [Updating](#updating)
  - [Updating Packages](#updating-packages)
  - [Removing a Homebrew Cask](#removing-a-homebrew-cask)
- [Secrets (sops-nix)](#secrets-sops-nix)
  - [Generating the Tokens](#generating-the-tokens)
  - [MCP Configuration](#mcp-configuration)
- [License](#license)

## Overview

- Nix-darwin manages the macOS system; Home Manager manages user packages and
  dotfiles.
- On Linux, the distribution manages the system and standalone Home Manager
  manages the user environment. Docker and Tailscale stay under their
  own installers.
- The flake uses the existing Determinate Nix installation on the Mac
  (`nix.enable = false`). Linux uses the Determinate Nix installer as well.
- Nix with `nix-command` and `flakes` is required; `direnv` is optional.
- `nxc` is the repository CLI. Home Manager installs it on both hosts, so it is
  available from any directory after the first activation. It selects the
  matching host configuration automatically.

## Layout

```text
nix-config/
├── ansible/             # VPS provisioning and shell-only host playbooks and roles
├── flake.nix            # flake inputs and outputs
├── flake.lock           # locked input revisions
├── flake/               # activation, dev shell, Git hooks, host wiring
├── hosts/
│   ├── darwin/          # macOS system entry point
│   └── linux/           # Linux standalone Home Manager entry point
├── modules/
│   ├── darwin/          # macOS system configuration and MCP rendering
│   ├── shared/          # agent paths, MCP, and shell definitions shared with Ansible
│   └── home/
│       ├── agents/      # agents, skills, instructions, and Linux MCP rendering
│       ├── editor/      # Neovim, theme, and language tooling
│       ├── nxc.nix      # nxc installation
│       ├── packages/    # common, workstation, macOS, and Linux user packages
│       ├── security/    # sops and age setup
│       ├── shell/       # zsh, starship, direnv, and CLI tools
│       ├── terminal/    # Herdr and Rex configuration (macOS)
│       └── vcs/         # Git and credentials
├── pkgs/                # custom packages (nxc, OpenCode, ...)
├── secrets/             # sops-encrypted secrets
├── docs/                # detailed project documentation
├── .agents/             # repository maintenance skills
├── AGENTS.md            # agent instructions
└── README.md            # project overview and commands
```

See [docs/STRUCTURE.md](docs/STRUCTURE.md) for the full tree and module map.

## Linux Host

The `linux` host runs standalone Home Manager on GNU/Linux. It provides the
same agent tooling, skills, instructions, and MCP servers as the Mac, plus
Docker CLI plugins.
Provisioning, Tailscale, Docker, and resource tuning are documented
in [docs/LINUX.md](docs/LINUX.md).

First activation on Linux:

```console
nix run .#home-manager -- switch --flake .#linux
exec zsh -l
nxc path
```

After that, use the same `nxc` workflow as on the Mac. `nxc apply` runs
`nh home switch` on Linux and `nix run .#activate` on the Mac.

## Shell Styling

For hosts that only need shell styling, use the Ansible shell playbook instead
of the full Linux host profile. The playbook installs zsh, zinit, fzf, zoxide,
and starship for the SSH user. It does not install Nix, Docker, Tailscale,
agents, or secrets. Atuin, direnv, and the repo aliases stay off these hosts.

Shell styling shares one source with Home Manager in `modules/shared/shell/`.
The flake package `shell-bundle` renders `zshrc` and `starship.toml` into
`ansible/roles/shell/files/`, and `nix flake check` fails if those files drift
from the source. Target hosts receive plain files, so they do not need Nix.
See [docs/LINUX.md](docs/LINUX.md#shell-only-hosts) for the full workflow.

Run the Ansible commands from the `ansible/` directory:

1. Copy the inventory template and fill in the hosts:

   ```console
   cd ansible
   cp shell-inventory.example.yml shell-inventory.yml
   ```

2. Run the playbook from the Mac:

   ```console
   cd ansible
   nix shell nixpkgs#ansible -c ansible-playbook \
     -i shell-inventory.yml \
     playbooks/shell.yml -K
   ```

3. Refresh only the shared dotfiles on one host:

   ```console
   cd ansible
   nix shell nixpkgs#ansible -c ansible-playbook \
     -i shell-inventory.yml \
     playbooks/shell.yml -K --tags config --limit host-2
   ```

## Quick Start

macOS:

```console
nix develop
nix run .#activate
exec zsh -l
nxc path
nxc help
```

- `nix run .#activate` is only needed before `nxc` is installed. After that,
  use `nxc apply`.
- `nix develop` installs Git hooks: formatting and lint checks run before
  commits; the full flake check runs before pushes.

## Checks

Run the full suite from the repository root:

```console
nix fmt -- --ci
nix flake check
nix build .#darwinConfigurations.darwin.system
```

On Linux, the last command is:

```console
nix build .#homeConfigurations.linux.activationPackage
```

`nix flake check` runs formatting, `statix`, `deadnix`, the shell bundle drift
check, and the host build derivation for the current system. After `nxc` is
installed, `nxc check` runs `nix fmt -- --ci` and `nix flake check` from any
directory. The Mac checks do not build the Linux activation package; run
`nxc check` on Linux to validate that path.

## Everyday Commands

`nxc` manages this repository and does not replace `nh` or any existing shell
alias.

From the repository root, `nxc` uses the current directory automatically. From
elsewhere, it uses `~/nix-config` by default. Set `NXC_REPO` to override either.

| Command | Description |
| --- | --- |
| `nxc apply` | Activate the configuration for the current host. |
| `nxc build` | Build without activating (`result` on macOS, temp dir on Linux). |
| `nxc check` | Run formatting and flake checks (lint, bundle check, and host build). |
| `nxc fmt` | Format the repository. |
| `nxc outdated` | Preview package changes from updating `nixpkgs`. |
| `nxc update` | Update all flake inputs. |
| `nxc sync-skills` | Update the personal agent-skills input. |
| `nxc sync-shell-bundle` | Regenerate Ansible shell files from `modules/shared/shell`. |
| `nxc search ripgrep` | Search nixpkgs packages. |
| `nxc options fonts` | Search NixOS, Home Manager, and nix-darwin options. |
| `nxc try ripgrep` | Open a temporary shell with packages from pinned nixpkgs. |
| `nxc rollback` | Roll back the previous generation. |
| `nxc edit packages` | Edit `modules/home/packages/default.nix`. |
| `nxc edit linux` | Edit `hosts/linux/default.nix`. |
| `nxc edit mcp` | Edit `modules/shared/agents.nix`. |
| `nxc path` | Print the repository path. |
| `nxc help` | Show all commands. |

Details:

- `nxc apply` updates the `personal-skills` input first, then uses
  `nix run .#activate` on the Mac and `nh home switch` on Linux. Set
  `NXC_SYNC_SKILLS=0` to apply the pinned revision instead.
- `nxc build` uses `nh` internally (`-o result` on macOS, temporary directory
  on Linux so no `result` GC root is left behind); `nh` is not installed
  separately on macOS.
- `nxc check` runs `nix fmt -- --ci` and `nix flake check`. `nxc fmt --ci`
  checks formatting, and `nxc update nixpkgs` updates one input; omit the name
  to update all inputs.
- `nxc outdated` previews input updates in a temporary lock file. If the updates
  change the host derivation, it builds both configurations as needed and runs
  `nix store diff-closures`.
  The comparison includes dependencies and can take time to build. Pass input
  names to narrow the preview, for example `nxc outdated nixpkgs`. The preview
  leaves `flake.lock` and the active configuration untouched. Packages with
  versions pinned in Nix source and Homebrew packages use separate update paths.
- `nxc try ripgrep --command rg --version` runs one command instead of opening
  a shell.
- `nxc edit` accepts `flake`, `hosts`, `packages`, `packages-common`,
  `packages-workstation`, `packages-darwin`, `packages-linux`, `agents`,
  `skills`, `editor`, `shell`, `nix` (or `nxc`), `mcp`, `ansible`, `darwin`,
  `linux`, or `readme`; other values are paths relative to the repository. With
  no target, it opens the repository root. The editor comes from `VISUAL`, then
  `EDITOR`, then `nvim` (flags such as `code --wait` are supported).
- `nxc rollback` uses `sudo darwin-rebuild --rollback` on the Mac and
  `home-manager switch --rollback` on Linux. Set `NXC_REPO` to override the
  repository path.
- Add permanent packages with `nxc edit packages-common`,
  `packages-workstation`, `packages-darwin`, or `packages-linux`; use `nxc try`
  for temporary tools.

## Daily Workflow

After the first activation, the normal loop is:

```mermaid
flowchart TD
    Edit["Edit config"] --> Fmt["nxc fmt"]
    Fmt --> Check["nxc check"]
    Check -->|pass| Build["nxc build"]
    Check -->|fail| Edit
    Build --> Apply["nxc apply"]
    Apply --> Reload["exec zsh -l"]
    Apply -->|bad generation| Rollback["nxc rollback"]
```

The same loop applies on Linux; `nxc apply` switches the Home Manager
generation there instead of the nix-darwin system.

## Agent Skills

- Skills are selected in [skills.nix](modules/home/agents/skills.nix) and
  installed into `~/.codex/skills`, `~/.config/opencode/skills`,
  `~/.gemini/config/skills`, and `~/.pi/agent/skills` during activation.
- Global instructions are rendered for OpenCode (`~/.config/opencode/AGENTS.md`),
  Codex (`~/.codex/AGENTS.md`), Antigravity
  (`~/.gemini/config/AGENTS.md`), and Pi (`~/.pi/agent/AGENTS.md`).
- Personal skills are maintained in
  [agent-skills](https://github.com/samuelyuma/agent-skills). Every skill under
  its `skills/` directory is enabled, so new skills are installed without
  editing `skills.nix`.
- The `personal-skills` flake input pins their published revision in
  `flake.lock`. `nxc apply` updates that input first, and `nxc sync-skills`
  updates it without applying. Set `NXC_SYNC_SKILLS=0` to skip the update.
- Other skill sources and selections are listed in `skills.nix`.
- The `ego-browser` skill comes from the pinned `ego-lite` input. Its macOS
  app and CLI are packaged in `pkgs/ego-lite/default.nix`.
- Repository maintenance skills live in `.agents/skills/`.

## Updating

### Updating Packages

- Nix-managed tools are declared in `modules/home/packages`.
- Update them by bumping the `nixpkgs` lock entry, never with the tool's own
  updater. For example, `bun upgrade` cannot work because the Nix store is
  read-only.
- Replace `<package>` with the tool to verify:

  ```console
  nxc update nixpkgs
  nxc apply
  exec zsh -l
  <package> --version
  ```

- If `nxc` is not installed yet, use `nix flake update nixpkgs` and
  `nix run .#activate` instead.
- The agent-browser CLI, MCP servers, and shell plugins come from the locked
  nixpkgs input. The agent-browser skill comes from its pinned upstream
  repository.
- The OpenCode CLI is pinned in `pkgs/opencode/default.nix`. Update its version
  and archive hash together, then activate. Its self-updater is disabled so Nix
  remains the version owner.
- The Ego Lite app is pinned in `pkgs/ego-lite/default.nix`. Update the version,
  DMG URL, and hash together, then activate instead of using its updater.
- The Rex app is pinned in `pkgs/rex/default.nix`. Update the version, DMG URL,
  and hash together, then activate instead of using its updater. The app is
  unfree, so the host allows its license by name.
- The Leaf CLI is pinned in `pkgs/leaf/default.nix`. Update the version and
  tarball hash together, then activate instead of using `leaf upgrade`.
- Home Manager registers Leaf with Rex during activation, so Leaf actions
  appear in Rex's command palette.

### Removing a Homebrew Cask

1. Delete the entry from the `casks` list in `modules/darwin/default.nix`.
2. Activate:

   ```console
   nxc apply
   ```

   With `onActivation.cleanup = "uninstall"`, brew removes any tracked cask
   missing from the list.

3. Delete leftovers that brew does not track, such as an app installed by hand:

   ```console
   sudo rm -rf "/Applications/<AppName>.app"
   ```

## Secrets (sops-nix)

- Secrets are injected from `secrets/secrets.yaml`, which stays encrypted in
  git.
- MCP secrets are declared once in `modules/shared/agents.nix` and rendered by
  `modules/darwin/mcp.nix` on macOS and `modules/home/agents/mcp.nix` on Linux.
  Git push/pull credentials are configured in `modules/home/vcs/default.nix`.
- Never open, decrypt, or edit `secrets/secrets.yaml` directly. Use `sops`.

First-time setup:

1. Run `age-keygen -o ~/.config/sops/age/keys.txt`.
2. Add the printed `age1...` public key to `.sops.yaml`.
3. Run `sops secrets/secrets.yaml`.

### Generating the Tokens

- Use separate credentials for each service so you can rotate or revoke them
  independently.

| Secret Key | Service | Purpose |
| --- | --- | --- |
| `context7/token` | Context7 MCP | Bearer token for `https://mcp.context7.com/mcp` |
| `stitch/api-key` | Stitch MCP | API key for `https://stitch.googleapis.com/mcp` |
| `github/personal_access_token` | Git push/pull | Fine-grained GitHub PAT (Contents: Read and write, Metadata: Read) |

- For the GitHub PAT, limit repository access to the repositories you work in.
  A 90-day expiry is recommended. If a selected repository is in an org with
  SAML enforcement, click **Configure SSO → Authorize** on the token, or org
  access fails silently.
- Replace the placeholders in `secrets/secrets.yaml`:

  ```yaml
  context7:
    token: <context7-token>
  stitch:
    api-key: <stitch-api-key>
  github:
    personal_access_token: github_pat_11...
  ```

- Apply with `nxc apply` (or `nix run .#activate` before `nxc` is installed).
- Set `githubGitCredentials = false` in `flake/hosts.nix` until
  `github/personal_access_token` is configured. Git then uses an in-memory
  cache because this git is built without osxkeychain support. Set the flag to
  `true` and activate to use the sops-rendered `~/.git-credentials`.
- To add another secret:
  1. Add a new key with `sops secrets/secrets.yaml`.
  2. Reference it as `config.sops.placeholder."<section>/<key>"`.
  3. Re-run activation.
- Rotate any token that ever appeared in plaintext configuration.

### MCP Configuration

- Shared agent paths, MCP secrets, and MCP server definitions for Codex,
  OpenCode, Antigravity, and Pi live in `modules/shared/agents.nix`.
- On macOS, `modules/darwin/mcp.nix` renders them during system activation
  (including `/etc/codex/config.toml`). On Linux, `modules/home/agents/mcp.nix`
  renders user-level configs (`~/.codex/config.toml`, OpenCode, Antigravity,
  Pi).
- sops-nix renders their configuration files during activation with
  ownership and permissions restricted to the configured user.
- Codex reads MCP defaults from `/etc/codex/config.toml`; `~/.codex/config.toml`
  remains available for user settings.
- See the [Codex configuration layers](https://learn.chatgpt.com/docs/config-file/config-basic)
  and [sops-nix templates](https://github.com/Mic92/sops-nix#templates).

When migrating from the previous MCP merger:

- Remove the block between `# BEGIN nix-config MCP servers` and
  `# END nix-config MCP servers` from `~/.codex/config.toml` once.
- Remove any separate definitions for the same managed server names (`nixos`,
  `sequential-thinking`, `context7`, and `stitch`).
- Remove obsolete `playwright` entries.
- On macOS, if `~/.codex/config.toml` is still a symlink to
  `/run/secrets/rendered/codex-config.toml`, remove it once. Codex writes
  project and hook trust to that file, so it must stay writable.
- User-level entries override system defaults; other Codex settings can remain
  in that file.

## License

[MIT](LICENSE).
