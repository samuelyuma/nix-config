# Repository Structure

This page is the detailed map of the repository. For setup, commands, and
workflows, see the [README](../README.md).

## Full Tree

```text
nix-config/
├── ansible/
│   ├── ansible.cfg
│   ├── group_vars/
│   │   └── shell.yml
│   ├── inventory.example.yml
│   ├── playbooks/
│   │   ├── excalidash.yml
│   │   ├── linux.yml
│   │   └── shell.yml
│   ├── roles/
│   │   ├── excalidash/
│   │   │   ├── defaults/
│   │   │   │   └── main.yml
│   │   │   ├── tasks/
│   │   │   │   └── main.yml
│   │   │   └── templates/
│   │   │       └── docker-compose.yml.j2
│   │   ├── shell/
│   │   │   ├── defaults/
│   │   │   │   └── main.yml
│   │   │   ├── files/
│   │   │   │   ├── starship.toml
│   │   │   │   └── zshrc
│   │   │   └── tasks/
│   │   │       └── main.yml
│   │   └── vps/
│   │       ├── defaults/
│   │       │   └── main.yml
│   │       ├── files/
│   │       │   ├── 00-hardening.conf
│   │       │   ├── 20auto-upgrades
│   │       │   ├── docker-prune.service
│   │       │   ├── docker-prune.timer
│   │       │   └── nix.custom.conf
│   │       ├── handlers/
│   │       │   └── main.yml
│   │       ├── tasks/
│   │       │   ├── docker.yml
│   │       │   ├── main.yml
│   │       │   ├── nix.yml
│   │       │   ├── packages.yml
│   │       │   ├── reboot.yml
│   │       │   ├── ssh.yml
│   │       │   ├── swap.yml
│   │       │   ├── tailscale.yml
│   │       │   └── user.yml
│   │       └── templates/
│   │           └── docker-user-firewall.service.j2
│   └── shell-inventory.example.yml
├── flake.nix
├── flake.lock
├── flake/
│   ├── activate.nix
│   ├── checks.nix
│   ├── devshell.nix
│   ├── git-hooks.nix
│   ├── hosts.nix
│   └── nixpkgs.nix
├── hosts/
│   ├── darwin/
│   │   └── default.nix
│   └── linux/
│       └── default.nix
├── modules/
│   ├── darwin/
│   │   ├── default.nix
│   │   └── mcp.nix
│   ├── shared/
│   │   ├── agents.nix
│   │   └── shell/
│   │       ├── bundle.nix
│   │       ├── default.nix
│   │       └── starship.toml
│   └── home/
│       ├── default.nix
│       ├── nxc.nix
│       ├── agents/
│       │   ├── default.nix
│       │   ├── global-agents.md
│       │   ├── instructions.nix
│       │   ├── mcp.nix
│       │   ├── opencode.nix
│       │   └── skills.nix
│       ├── editor/
│       │   ├── default.nix
│       │   ├── languages.nix
│       │   ├── lib.nix
│       │   ├── lua/
│       │   │   ├── diagnostic-jump.lua
│       │   │   ├── lsp-capabilities.lua
│       │   │   ├── lsp-on-attach.lua
│       │   │   ├── search-current-buffer.lua
│       │   │   └── search-open-files.lua
│       │   ├── testing.nix
│       │   └── theme.nix
│       ├── packages/
│       │   ├── common.nix
│       │   ├── darwin.nix
│       │   ├── default.nix
│       │   ├── linux.nix
│       │   └── workstation.nix
│       ├── security/
│       │   └── default.nix
│       ├── shell/
│       │   ├── darwin.nix
│       │   ├── default.nix
│       │   └── linux.nix
│       ├── terminal/
│       │   ├── default.nix
│       │   └── rex.nix
│       └── vcs/
│           └── default.nix
├── pkgs/
│   ├── default.nix
│   ├── ego-lite/
│   │   └── default.nix
│   ├── leaf/
│   │   └── default.nix
│   ├── nxc/
│   │   ├── default.nix
│   │   └── nxc.sh
│   ├── opencode/
│   │   └── default.nix
│   └── rex/
│       └── default.nix
├── secrets/
│   └── secrets.yaml
├── docs/
│   ├── STRUCTURE.md
│   └── LINUX.md
├── .agents/
│   └── skills/
│       ├── add-skill-source/
│       │   └── SKILL.md
│       ├── add-sops-secret/
│       │   └── SKILL.md
│       └── bump-opencode/
│           └── SKILL.md
├── .envrc
├── .sops.yaml
├── AGENTS.md
├── LICENSE
└── README.md
```

Skill sources live in `flake.nix`, and `modules/home/agents/skills.nix` selects
the skills to install.

## Directory Guide

| Path | Contents | Purpose |
| --- | --- | --- |
| `ansible/` | Ansible config, inventories, `linux`, `shell`, and opt-in `excalidash` playbooks, and their roles | Provision the personal VPS, deploy optional services, and apply shell styling on shell-only hosts. |
| `flake.nix` | Inputs, packages, checks, overlay, and host-driven `darwinConfigurations` / `homeConfigurations` | Main evaluation entry point. |
| `flake.lock` | Locked input revisions | Reproducible builds. |
| `flake/` | `activate.nix`, `checks.nix`, `devshell.nix`, `git-hooks.nix`, `hosts.nix`, `nixpkgs.nix` | Activation app, checks, development shell, Git hooks, host registry, and shared nixpkgs setup. |
| `hosts/darwin/` | `default.nix` | macOS host entry that imports system modules and shares `flake/nixpkgs.nix`. |
| `hosts/linux/` | `default.nix` | Linux host entry using standalone Home Manager. |
| `modules/darwin/` | `default.nix`, `mcp.nix` | System configuration, Homebrew, fonts, and macOS MCP rendering. |
| `modules/shared/` | `agents.nix`, `shell/` | Shared agent paths, MCP config, secrets list, and shell definitions. |
| `modules/home/` | Domain modules | User environment managed by Home Manager. |
| `modules/home/agents/` | OpenCode, skills, instructions, and Linux MCP rendering | Agent tooling, instruction sources, and MCP configurations. |
| `modules/home/editor/` | Neovim/nixvim modules, theme, and Lua snippets | Editor, colors, languages, formatting, and tests. |
| `modules/home/nxc.nix` | `nxc.nix` | Builds and installs a host-specific `nxc` CLI. |
| `modules/home/packages/` | `common.nix`, `workstation.nix`, `darwin.nix`, `linux.nix`, `default.nix` | User packages partitioned by host role and operating system. |
| `modules/home/security/` | `default.nix` | sops-nix and age key configuration. |
| `modules/home/shell/` | `default.nix`, `darwin.nix`, `linux.nix` | Home Manager shell setup plus platform-specific zsh settings. |
| `modules/home/terminal/` | `default.nix`, `discord-presence.nix`, `discord-presence.mjs`, `herdr-powertools.nix`, `rex.nix` | Herdr terminal setup, Discord Rich Presence daemon, Power Tools layout sync, and Rex configuration. |
| `modules/home/vcs/` | `default.nix` | Git settings and credential helper. |
| `pkgs/` | `default.nix` overlay and custom derivations | Packages added to `pkgs` via the flake overlay. |
| `secrets/` | `secrets.yaml` | sops-encrypted secrets; never commit plaintext. |
| `docs/` | Project documentation | Detailed references and the Linux setup guide. |
| `.agents/skills/` | Repository maintenance skills | Repeatable maintenance workflows. |
| `AGENTS.md` | Repository instructions for agents | Scope, checks, and boundaries. |
| `README.md` | Project overview | Setup, commands, and workflows. |

## Module Map

| Module | Responsibility |
| --- | --- |
| `modules/darwin/default.nix` | macOS host configuration, Homebrew casks, and fonts. |
| `modules/darwin/mcp.nix` | System-level MCP rendering on macOS (`/etc/codex/config.toml`, OpenCode, Antigravity). |
| `modules/shared/agents.nix` | Shared agent directory paths, MCP secret names, and MCP template builders. |
| `modules/shared/shell/default.nix` | Shared Starship settings and portable zsh values used by Home Manager and the Ansible bundle. |
| `modules/shared/shell/bundle.nix` | Flake package that renders `zshrc` and `starship.toml` for shell-only hosts. |
| `modules/home/default.nix` | Imports every Home Manager domain. |
| `modules/home/nxc.nix` | Builds and installs `nxc` parameterized for the current host. |
| `modules/home/agents/default.nix` | Imports OpenCode, instructions, skill configuration, and Linux MCP rendering. |
| `modules/home/agents/mcp.nix` | User-level MCP rendering on Linux (`~/.codex/config.toml`, OpenCode, Antigravity). |
| `modules/home/agents/opencode.nix` | OpenCode CLI configuration. |
| `modules/home/agents/instructions.nix` | Renders global `AGENTS.md` files for OpenCode, Codex, and Antigravity. |
| `modules/home/agents/skills.nix` | Skill sources and agent targets. |
| `modules/home/editor/default.nix` | Nixvim core configuration and keymaps. |
| `modules/home/editor/theme.nix` | Single source of nixvim palette and highlight overrides. |
| `modules/home/editor/languages.nix` | LSP, completion, formatting, Tree-sitter, and `gr` which-key group. |
| `modules/home/editor/lib.nix` | Keymap helpers (`mkMap`, `raw`, `telescope`, `neotest`). |
| `modules/home/editor/lua/` | Multi-statement Lua snippets loaded by the editor modules with `builtins.readFile`. |
| `modules/home/editor/testing.nix` | Neotest adapters, test keymaps, and `<leader>t` which-key group. |
| `modules/home/packages/default.nix` | Role- and platform-aware package loader. |
| `modules/home/packages/common.nix` | Packages common to both macOS and Linux. |
| `modules/home/packages/workstation.nix` | Cross-platform developer toolchains (`role == "workstation"`) and `DOTNET_ROOT`. |
| `modules/home/packages/darwin.nix` | Packages specific to macOS (`mactop`, `mole-cleaner`, `leaf`). |
| `modules/home/packages/linux.nix` | Packages specific to Linux (`bottom`). |
| `modules/home/security/default.nix` | sops-nix, age key, and related packages. |
| `modules/home/shell/default.nix` | Home Manager zsh, Starship, Atuin, direnv, fzf, zoxide, shared POSIX paths, and aliases. |
| `modules/home/shell/darwin.nix` | macOS-specific zsh settings and Homebrew paths. |
| `modules/home/shell/linux.nix` | Linux-specific zsh paths and Starship prompt overrides. |
| `modules/home/terminal/default.nix` | Enables `herdr-core` (`hc`) on both hosts; enables Herdr and agent integrations on Linux; enables Herdr Desktop (with mutable settings) and Rex on macOS. |
| `modules/home/terminal/discord-presence.nix` | Runs a macOS `launchd` background agent (`discord-presence.mjs`) that sends Herdr Desktop and `hc` agent status to Discord IPC. |
| `modules/home/terminal/herdr-powertools.nix` | Copies the pinned `herdr-powertools` layout and mods (excluding `spotify-mini`) into `~/.config/herdr-app` and merges missing key bindings on macOS. |
| `modules/home/terminal/rex.nix` | Registers the Leaf plugin with Rex and keeps its Leaf path stable. |
| `modules/home/vcs/default.nix` | Git settings and the sops-backed credential helper. |

## How Modules Are Wired

`flake.nix` imports `flake/hosts.nix`, `flake/nixpkgs.nix`, and
`flake/checks.nix`. It applies the `pkgs/default.nix` overlay so custom packages
appear directly on `pkgs`, and generates `darwinConfigurations` and
`homeConfigurations` dynamically from `flake/hosts.nix`.

On macOS, `hosts/darwin/default.nix` imports `modules/darwin` and wires Home
Manager to `modules/home`. On Linux, `hosts/linux/default.nix` configures
standalone Home Manager with `modules/home` directly.

`modules/home/default.nix` imports each user domain.
`modules/home/packages/default.nix` imports `common.nix`, `workstation.nix` (when
`host.role == "workstation"`), `darwin.nix` (macOS), and `linux.nix` (Linux).
`modules/home/shell/default.nix` does the same for `darwin.nix` and `linux.nix`.
Both `modules/home/shell/default.nix` and the Ansible bundle read shared shell
values from `modules/shared/shell/default.nix`.

## Where to Make Changes

| Change | Edit |
| --- | --- |
| Add a shared user package | `modules/home/packages/common.nix` |
| Add a workstation toolchain package | `modules/home/packages/workstation.nix` |
| Add a macOS-only user package | `modules/home/packages/darwin.nix` |
| Add a Linux-only user package | `modules/home/packages/linux.nix` |
| Add a shared shell setting | `modules/shared/shell/default.nix` |
| Add a Home Manager-only shell setting | `modules/home/shell/default.nix` |
| Add a macOS shell setting | `modules/home/shell/darwin.nix` |
| Add a Linux shell setting | `modules/home/shell/linux.nix` |
| Update the Ansible shell bundle | Run `nxc sync-shell-bundle` and commit `ansible/roles/shell/files/`. |
| Change shell-only host packages | `ansible/roles/shell/` and `ansible/playbooks/shell.yml` |
| Change personal VPS provisioning | `ansible/roles/vps/` (tagged files in `tasks/`) and `ansible/playbooks/linux.yml` |
| Deploy optional ExcaliDash on a chosen VPS | `ansible/roles/excalidash/` and `ansible/playbooks/excalidash.yml` |
| Change editor colours | `modules/home/editor/theme.nix` |
| Add an editor Lua snippet | `modules/home/editor/lua/` and load it with `builtins.readFile` |
| Add a Home Manager module | Create it under `modules/home/<domain>/` and import it from that domain's `default.nix`. |
| Add a macOS system module | Create it under `modules/darwin/` and import it from `modules/darwin/default.nix`. |
| Add a custom package | Create it under `pkgs/<name>/` and expose it in `pkgs/default.nix`. |
| Change allowed unfree packages | `flake/nixpkgs.nix` |
| Change agent paths, MCP servers, or MCP secrets | `modules/shared/agents.nix` |
| Add an agent skill source | `flake.nix` and `modules/home/agents/skills.nix` |
| Add a secret | Follow the sops workflow, then reference `config.sops.placeholder."<section>/<key>"`. |
| Change host values or add a host | `flake/hosts.nix` |
| Change Linux host settings | `hosts/linux/default.nix` |
| Change CLI behavior | `pkgs/nxc/nxc.sh` (Nix wrapper in `pkgs/nxc/default.nix`) |
| Update project docs | `README.md` or `docs/` |
