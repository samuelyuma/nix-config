# Linux Hosts

This repository supports two GNU/Linux setup paths:

- The **full `linux` host** runs standalone Home Manager on GNU/Linux,
  including Ubuntu VPS setups and other distributions. It provides the full
  user environment: agent tooling, editor, secrets, Docker CLI plugins, and
  shell styling. System services such as Docker and Tailscale stay under the
  distribution and the official installers.
- **Shell-only hosts** are lightweight Ubuntu VPS hosts managed by Ansible.
  They receive only zsh, zinit, plugins, completion, and Starship. They do not
  install Nix.

## Shell-Only Hosts

Shell-only hosts need the terminal styling without the full Home Manager
profile. [ansible/playbooks/shell.yml](../ansible/playbooks/shell.yml) uses the
`shell` role in [ansible/roles/shell/](../ansible/roles/shell/) and applies
only:

- apt packages: `curl`, `fzf`, `git`, `zsh`, and `zoxide`
- `/usr/bin/zsh` as the login shell for `shell_user`
- zinit cloned into `~/.local/share/zinit`
- zsh plugins, completion, autosuggestions, fzf-tab, and syntax highlighting
- the pinned Starship binary in `~/.local/bin/starship`
- `~/.zshrc` and `~/.config/starship.toml`

They do not get Nix, Home Manager, Docker, Tailscale, UFW, SSH hardening,
agents, skills, secrets, Atuin, direnv, or the repository aliases. Only the apt
and login-shell tasks use `sudo`; the file and plugin tasks run as the SSH
user.

### Shared Shell Config

[modules/shared/shell/default.nix](../modules/shared/shell/default.nix) is the
single source for Starship settings and portable zsh history, plugin, and
zoxide settings. Home Manager uses the same values for its native zsh and
Starship options. The flake package `shell-bundle` renders `zshrc` and
`starship.toml` into `ansible/roles/shell/files/`. `nix flake check` runs
`shell-bundle-check` and fails when those checked-in files differ from the
source.

Target hosts receive only the rendered plain files. They do not need Nix.

### Setup

1. Copy [ansible/shell-inventory.example.yml](../ansible/shell-inventory.example.yml)
   to `ansible/shell-inventory.yml` and edit the hosts. This file is
   git-ignored. Keep the `shell` group and set `ansible_host`, `ansible_user`,
   and `ansible_python_interpreter` for each host. Uncomment
   `ansible_become_exe: sudo.ws` on Ubuntu 25.10+ / 26.04.

2. From the `ansible/` directory, run the playbook on your Mac:

   ```console
   cd ansible
   nix shell nixpkgs#ansible -c ansible-playbook \
     -i shell-inventory.yml \
     playbooks/shell.yml -K
   ```

3. Log in again as the configured user to pick up the login shell and zsh
   configuration. By default `shell_user` is `ansible_user_id` from
   [ansible/group_vars/shell.yml](../ansible/group_vars/shell.yml). Override it
   with `-e shell_user=<name>` when the SSH user differs from the account that
   should receive the shell files.

### Tags

The `shell` role keeps these tags:

| Tag | Tasks |
| --- | --- |
| `packages` | Install apt shell packages and refresh the apt cache. |
| `shell` | Set the user's login shell to `/usr/bin/zsh`. |
| `config` | Create user directories and install `zshrc` and `starship.toml`. |
| `plugins` | Clone zinit and create its directory. |
| `starship` | Download the pinned Starship archive, verify its checksum, unpack, and link it. |

Run selected tags when needed:

```console
cd ansible
nix shell nixpkgs#ansible -c ansible-playbook \
  -i shell-inventory.yml \
  playbooks/shell.yml -K --tags config --limit host-2
```

### Updating Shell-Only Hosts

- Refresh dotfiles only: run the playbook with `--tags config`.
- Change shared zsh or Starship behavior: edit `modules/shared/shell/`, then
  regenerate the checked-in bundle:

  ```console
  nxc sync-shell-bundle
  ```

  (Without `nxc`, run `nix build .#shell-bundle` and copy `result/zshrc` and
  `result/starship.toml` into `ansible/roles/shell/files/`.)
  Then run `nxc check` and apply the playbook with `--tags config`.
- Update Starship: change `starship_version` and target `sha256` entries
  together in
  [ansible/roles/shell/defaults/main.yml](../ansible/roles/shell/defaults/main.yml),
  then run the playbook with `--tags starship`.
- Do not edit `ansible/roles/shell/files/` by hand. Those files are generated
  from the shared source.

## Full Linux Host

| Item | Value |
| --- | --- |
| Host name | `linux` |
| System | `x86_64-linux` |
| User | `yumx` |
| Home | `/home/yumx` |
| Repository | `/home/yumx/nix-config` |
| Activation | `nxc apply` (Home Manager) |
| Remote access | Tailscale direct, Tailscale SSH |

The current sizing target is 2 vCPU, 4 GB RAM, and 60 GB disk. That is enough
for one coding agent plus one browser session at a time. Use 8 GB RAM first if
the workload grows; disk is the second upgrade.

### Before You Start

Prepare these on your Mac and VPS provider before running Ansible:

1. **Create or check your SSH key on your Mac**:

   ```console
   ls -la ~/.ssh/id_ed25519.pub || ssh-keygen -t ed25519
   cat ~/.ssh/id_ed25519.pub
   ```

2. **Create the Ubuntu LTS `x86_64` VPS** and paste `~/.ssh/id_ed25519.pub` into
   your provider's SSH key field (or add it via the provider web console into
   `~/.ssh/authorized_keys` for `ubuntu` or `root`).

3. **Test SSH as `ubuntu` (or `root`) from your Mac** using the VPS public IPv4
   address:

   ```console
   ssh ubuntu@<your-vps-public-ip>
   ```

4. **Create the `yumx` user once on the VPS** (while logged in as `ubuntu` or `root`):

   ```console
   sudo adduser yumx
   sudo usermod -aG sudo yumx
   sudo loginctl enable-linger yumx
   sudo install -d -m 700 -o yumx -g yumx /home/yumx/.ssh
   sudo cp ~/.ssh/authorized_keys /home/yumx/.ssh/authorized_keys
   sudo chown yumx:yumx /home/yumx/.ssh/authorized_keys
   sudo chmod 600 /home/yumx/.ssh/authorized_keys
   exit
   ```

5. **Verify SSH and `sudo` as `yumx` from your Mac** before running Ansible:

   ```console
   ssh -t yumx@<your-vps-public-ip> "sudo id"
   ```

6. **Collect your Tailscale and GitHub accounts**:
   - A Tailscale account with your client devices in the same tailnet.
   - A GitHub account that can read `samuelyuma/nix-config`.

The VPS age key does not exist yet. Generate it on the VPS after Nix is
installed, then add its public key to `.sops.yaml` on the Mac. Do not reuse the
Mac age key.

### Step 1: Provision Ubuntu With Ansible And Clone The Repository

Your Mac already has `~/nix-config`. Run
[ansible/playbooks/linux.yml](../ansible/playbooks/linux.yml), which runs the
`vps` role in [ansible/roles/vps/](../ansible/roles/vps/), to set up `yumx`
(with `/usr/bin/zsh`, password-prompted `sudo`, and systemd linger), upgrade
packages, harden SSH (`00-hardening.conf`), enable `unattended-upgrades`, add
4 GB swap, install Docker Engine (plus a weekly prune timer and `DOCKER-USER`
firewall), install Chromium runtime libraries for `agent-browser`, install
Tailscale from its signed `apt` repo, enable Tailscale SSH, configure UFW
(blocking public port 22), install pinned Determinate Nix, and write
`/etc/nix/nix.custom.conf`.

Run the Ansible commands from the `ansible/` directory so Ansible loads
[ansible/ansible.cfg](../ansible/ansible.cfg).

1. Copy the inventory template on your Mac, then edit `ansible/inventory.yml`
   to replace `<your-vps-public-ip>` with your real VPS public IPv4 address:

   ```console
   cd ansible
   cp inventory.example.yml inventory.yml
   ```

   Example `ansible/inventory.yml` for the first run:

   ```yaml
   all:
     hosts:
       vps:
         ansible_host: <your-vps-public-ip>
         ansible_user: yumx
         ansible_become_exe: sudo.ws
         ansible_python_interpreter: /usr/bin/python3
   ```

   `ansible_become_exe: sudo.ws` avoids the `sudo-rs` prompt timeout on Ubuntu
   25.10+ / 26.04. Remove that line on Ubuntu 24.04 LTS.

2. Check `ssh_public_key_file` in [ansible/roles/vps/defaults/main.yml](../ansible/roles/vps/defaults/main.yml)
   and make sure it points to your SSH public key on your Mac (`~/.ssh/id_ed25519.pub`).

3. Generate a one-time Tailscale auth key in the Tailscale admin console
   (**Settings -> Keys -> Generate auth key**), then run the playbook from your
   Mac (pass `-K` and enter `yumx`'s `sudo` password):

   ```console
   cd ansible
   nix shell nixpkgs#ansible -c ansible-playbook \
     -i inventory.yml \
     playbooks/linux.yml \
     -K \
     -e tailscale_auth_key=tskey-auth-...
   ```

   If you omit `-e tailscale_auth_key=...`, the playbook installs Tailscale and
   stops before enabling UFW so you can run `sudo tailscale up --ssh` on the VPS
   first without locking yourself out.

4. After Tailscale connects, update `ansible_host` in `ansible/inventory.yml` on
   your Mac to your VPS Tailscale name (from `tailscale status`):

   ```yaml
   all:
     hosts:
       vps:
         ansible_host: <vps-tailscale-name>
         ansible_user: yumx
         ansible_become_exe: sudo.ws
         ansible_python_interpreter: /usr/bin/python3
   ```

   Future Ansible runs use the same command without `-e tailscale_auth_key=...`:

   ```console
   cd ansible
   nix shell nixpkgs#ansible -c ansible-playbook \
     -i inventory.yml \
     playbooks/linux.yml \
     -K
   ```

5. Connect to the VPS over Tailscale SSH as `yumx` (if `zsh-newuser-install`
   prompts on first login, press **`q`** so Home Manager can create `~/.zshrc`
   cleanly) and clone `nix-config` onto the VPS:

   ```console
   ssh yumx@<vps-tailscale-name>
   git clone https://github.com/samuelyuma/nix-config.git ~/nix-config
   ```

   If the repository is private, clone with `gh` instead:

   ```console
   nix shell nixpkgs#gh -c gh auth login
   nix shell nixpkgs#gh -c gh repo clone samuelyuma/nix-config ~/nix-config
   ```

   Continue to [Step 2: Create And Authorize The VPS Age Key](#step-2-create-and-authorize-the-vps-age-key).

### Step 2: Create And Authorize The VPS Age Key

The key must exist before the first Home Manager activation because sops-nix
renders the MCP and Git credentials during activation.

On the VPS:

```console
mkdir -p ~/.config/sops/age
nix shell nixpkgs#age -c age-keygen -o ~/.config/sops/age/keys.txt
nix shell nixpkgs#age -c age-keygen -y ~/.config/sops/age/keys.txt
```

The second command prints the `age1...` public key. On the Mac:

1. Add the `age1...` public key to the `age` list in `.sops.yaml`.
2. Run `sops updatekeys secrets/secrets.yaml`.
3. Commit and push the updated `.sops.yaml` and `secrets/secrets.yaml`.
4. Pull the changes on the VPS (`cd ~/nix-config && git pull`).

Never open, decrypt, or edit `secrets/secrets.yaml` by hand. Never copy the Mac
private age key to the VPS.

### Step 3: First Home Manager Activation

On the VPS from `~/nix-config`, run the pinned Home Manager CLI exposed by the
flake, then reload your shell:

```console
nix run .#home-manager -- switch --flake .#linux
exec zsh -l
nxc path
```

`nxc` points at `~/nix-config` and uses the `linux` Home Manager configuration for
`apply`, `build`, `check`, and `rollback`.

### Step 4: Post-Activation Tooling, Auth, And Verification

Complete these on the VPS after `exec zsh -l`:

1. **Install browser runtime** for `agent-browser` (downloads Chrome for
   Testing; Ansible already installed the system `apt` libraries):

   ```console
   agent-browser install
   ```

   Run one browser session at a time on 4 GB.

2. **Authenticate CLI tools** as needed:

   ```console
   gh auth login
   codex login
   ```

   `modules/home/vcs/default.nix` already configures your Git identity and the
   sops-backed GitHub credential helper. Check `opencode`
   providers/keys if your workflow uses them.

3. **Verify terminal, Docker, and agentic tools**:

   ```console
   starship --version
   docker run --rm hello-world
   docker compose version
   docker buildx version
   agy --version
   opencode --version
   codex --version
   agent-browser --version
   ```

   Home Manager creates `~/.docker/cli-plugins/docker-compose` and
   `~/.docker/cli-plugins/docker-buildx`, so the Nix Compose and Buildx binaries
   are found by the Nix Docker CLI.

### Agent Workflow Parity

The same skill sources, agent instructions, and MCP server definitions are used
on both hosts.

| Item | Location |
| --- | --- |
| OpenCode skills | `~/.config/opencode/skills` |
| Codex skills | `~/.codex/skills` |
| Antigravity skills | `~/.gemini/config/skills` |
| OpenCode instructions | `~/.config/opencode/AGENTS.md` |
| Codex instructions | `~/.codex/AGENTS.md` |
| Antigravity instructions | `~/.gemini/config/AGENTS.md` |
| OpenCode MCP | `~/.config/opencode/opencode.jsonc` |
| Codex MCP | `~/.codex/config.toml` |
| Antigravity MCP | `~/.gemini/config/mcp_config.json` |

The three MCP files are sops templates. They only decrypt after the VPS age key
is added to `.sops.yaml` and `sops updatekeys` has run on the Mac.

`agent-browser` is a CLI, not an MCP server.

### Resource Limits

Use these defaults on the 4 GB host:

- Run one agent thread with a browser at a time.
- Collect Nix garbage periodically:

  ```console
  sudo nix-collect-garbage --delete-older-than 14d
  nix store optimise
  ```

- Prune Docker build cache and unused images:

  ```console
  docker image prune -af
  docker builder prune -af
  ```

  Avoid `docker system prune --volumes` unless you have checked that no named
  volume holds data you need.

- If a build runs out of memory, limit it:

  ```console
  nix build .#homeConfigurations.linux.activationPackage --max-jobs 1 --cores 2
  ```

## Updating

### Full Linux Host

```console
cd ~/nix-config
nxc update
nxc check
nxc apply
```

- `nxc update` updates all flake inputs.
- `nxc check` formats, lints, evaluates the flake, and builds the Home Manager
  activation package. It also runs the `shell-bundle-check` that keeps the
  Ansible shell files in sync.
- `nxc apply` runs `nh home switch` for `linux`.
- `nh clean` runs weekly (`--keep-since 7d --keep 3`), and `/etc/nix/nix.custom.conf`
  triggers daemon GC when free disk drops below `5G`.
- Re-run `agent-browser install` after a major agent-browser update if Chrome
  needs to be refreshed.

### Shell-Only Hosts

Shell-only hosts do not use `nxc update` or Home Manager. Update their files
and tools from your Mac with the Ansible playbook. See
[Updating Shell-Only Hosts](#updating-shell-only-hosts) for the dotfile,
Starship, and shared-source steps.

### Optional: ExcaliDash

[ansible/playbooks/excalidash.yml](../ansible/playbooks/excalidash.yml) deploys
ExcaliDash with Docker Compose and exposes it privately over HTTPS using
Tailscale Serve. It is separate from
[ansible/playbooks/linux.yml](../ansible/playbooks/linux.yml), so new VPS hosts
do not receive it unless you opt them in.

1. Enable **MagicDNS** and **HTTPS Certificates** in the Tailscale admin
   console (**DNS** tab).
2. Add the target host to the `excalidash` group in your git-ignored
   `ansible/inventory.yml`:

   ```yaml
   all:
     hosts:
       vps:
         ansible_host: <vps-tailscale-name>
         ansible_user: yumx
         ansible_become_exe: sudo.ws
         ansible_python_interpreter: /usr/bin/python3
     children:
       excalidash:
         hosts:
           vps:
   ```

3. Run the playbook from `ansible/`:

   ```console
   cd ansible
   nix shell nixpkgs#ansible -c ansible-playbook \
     -i inventory.yml \
     playbooks/excalidash.yml \
     -K \
     --limit vps
   ```

4. Open the `https://<vps-tailscale-name>.<tailnet>.ts.net` URL printed by
   Ansible.

The role binds ExcaliDash to `127.0.0.1` (default port `6767`), keeps SQLite
data in a Docker volume, and generates `JWT_SECRET` and `CSRF_SECRET` once in
`/opt/excalidash/.env` on the VPS. Pass `-e excalidash_update=true` to pull
newer images and recreate the containers.

## Troubleshooting

| Host | Symptom | Check |
| --- | --- | --- |
| Full | `nxc: repository not found` | Clone at `~/nix-config` or set `NXC_REPO`. |
| Full | sops cannot decrypt | `~/.config/sops/age/keys.txt` exists, the VPS public key is in `.sops.yaml`, and `sops updatekeys` ran on the Mac. |
| Full | Docker permission denied | Log out and back in after `usermod -aG docker`. |
| Full | Ports are not reachable | Bind the published port to loopback or the Tailscale address; Docker bypasses UFW. |
| Full | Browser crashes or the host swaps heavily | Close extra threads and keep one browser session. |
| Both | `ansible-playbook` cannot find role `shell` or `vps` | Run Ansible from the `ansible/` directory or set `ANSIBLE_CONFIG=ansible/ansible.cfg`. |
| Both | `sudo` prompt times out or fails on Ubuntu 25.10+ / 26.04 | Use `ansible_become_exe: sudo.ws` in the inventory file. |
| Shell-only | Prompt or files look old after a source change | Run the playbook with `--tags config`, then log in again. |
| Shell-only | `shell-bundle-check` fails | Regenerate `ansible/roles/shell/files/` from `nix build .#shell-bundle` and commit the result. |
| Shell-only | Shell styling did not change after running the playbook | Run the playbook with `--tags config`; target hosts do not use Home Manager. |

## Security Notes

### Full Linux Host

- Deny public inbound traffic. Use Tailscale SSH for access.
- `yumx` requires a `sudo` password (no `NOPASSWD:ALL`), Tailscale installs from
  its signed `apt` repo, Determinate Nix is pinned in
  [ansible/roles/vps/defaults/main.yml](../ansible/roles/vps/defaults/main.yml), and
  `docker-user-firewall.service` blocks new public inbound traffic in
  `DOCKER-USER`.
- Treat authorization codes and age keys as passwords.
- Never commit plaintext secrets or copy a private age key between hosts.
- Still bind Docker published ports on loopback or the tailnet (`127.0.0.1:8080:8080`)
  as defense-in-depth.

### Shell-Only Hosts

- The shell playbook does not harden SSH or configure a firewall. Apply your own
  SSH and firewall policy to these hosts.
- The role runs mostly as the SSH user. Only apt package installation and
  changing the login shell use `sudo`.
- Starship downloads use a pinned version and SHA-256 checksum. The zsh and
  Starship files are generated from repository source and overwrite local edits
  on the target.
- These hosts do not receive secrets, agents, Docker, or Tailscale from this
  repository.

### Remaining Hardening Options (Full Linux Host)

- **Agent isolation**: `yumx` still belongs to the `docker` group, while Codex
  uses `approval_policy = "on-request"` and `sandbox_mode = "workspace-write"`.
  If you later run agents on untrusted repos, move `opencode`/`codex` to a
  separate unprivileged user without `docker` group access.
- **GitHub token scope**: Use a fine-grained, repo-scoped, 90-day PAT for
  `github/personal_access_token`.
