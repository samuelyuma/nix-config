# Linux Host

The `linux` host runs standalone Home Manager on GNU/Linux (including Ubuntu VPS setups and other distributions). It does not use
NixOS or nix-darwin. System services such as Docker and Tailscale
stay under the distribution and the official installers; user tooling,
dotfiles, agent configuration, and skills come from this flake.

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

## Before You Start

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

## Step 1: Provision Ubuntu With Ansible And Clone The Repository

Your Mac already has `~/nix-config`. Run [ansible/playbook.yml](../ansible/playbook.yml)
from your Mac to set up `yumx` (with `/usr/bin/zsh`, password-prompted `sudo`,
and systemd linger), upgrade packages, harden SSH (`00-hardening.conf`), enable
`unattended-upgrades`, add 4 GB swap, install Docker Engine (plus a weekly prune
timer and `DOCKER-USER` firewall), install Chromium runtime libraries for
`agent-browser`, install Tailscale from its signed `apt` repo, enable Tailscale
SSH, configure UFW (blocking public port 22), install pinned Determinate Nix,
and write `/etc/nix/nix.custom.conf`:

1. Copy the inventory template on your Mac, then edit `ansible/inventory.yml`
   to replace `<your-vps-public-ip>` with your real VPS public IPv4 address:

   ```console
   cp ansible/inventory.example.yml ansible/inventory.yml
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

2. Check `ssh_public_key_file` in [ansible/group_vars/all.yml](../ansible/group_vars/all.yml)
   and make sure it points to your SSH public key on your Mac (`~/.ssh/id_ed25519.pub`).

3. Generate a one-time Tailscale auth key in the Tailscale admin console
   (**Settings -> Keys -> Generate auth key**), then run the playbook from your
   Mac (pass `-K` and enter `yumx`'s `sudo` password):

   ```console
   nix shell nixpkgs#ansible -c ansible-playbook \
     -i ansible/inventory.yml \
     ansible/playbook.yml \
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
   nix shell nixpkgs#ansible -c ansible-playbook \
     -i ansible/inventory.yml \
     ansible/playbook.yml \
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

## Step 2: Create And Authorize The VPS Age Key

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

## Step 3: First Home Manager Activation

On the VPS from `~/nix-config`, run the pinned Home Manager CLI exposed by the
flake, then reload your shell:

```console
nix run .#home-manager -- switch --flake .#linux
exec zsh -l
nxc path
```

`nxc` points at `~/nix-config` and uses the `linux` Home Manager configuration for
`apply`, `build`, `check`, and `rollback`.

## Step 4: Post-Activation Tooling, Auth, And Verification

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

   `modules/home/vcs/git.nix` already configures your Git identity and the
   sops-backed GitHub credential helper. Check `opencode` providers/keys if your
   workflow uses them.

3. **Verify terminal, Docker, and agentic tools**:

   ```console
   starship --version
   docker run --rm hello-world
   docker compose version
   docker buildx version
   opencode --version
   codex --version
   agent-browser --version
   rtk --version
   ```

   Home Manager creates `~/.docker/cli-plugins/docker-compose` and
   `~/.docker/cli-plugins/docker-buildx`, so the Nix Compose and Buildx binaries
   are found by the Nix Docker CLI.

## Agent Workflow Parity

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

`agent-browser` is a CLI plus skill, not an MCP server.

## Resource Limits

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

  The first activation compiles the custom `rtk` package. Expect it to take a
  while on 2 vCPU.

## Updating

```console
cd ~/nix-config
nxc update
nxc check
nxc apply
```

- `nxc update` updates all flake inputs.
- `nxc check` formats, lints, evaluates the flake, and builds the Home Manager
  activation package.
- `nxc apply` runs `nh home switch` for `linux`. On the VPS, `NXC_SYNC_SKILLS=0`
  is set in `hosts/linux/default.nix` so `nxc apply` applies the committed
  `flake.lock` state from your Mac without dirtying `flake.lock` on the VPS.
- `nh clean` runs weekly (`--keep-since 7d --keep 3`), and `/etc/nix/nix.custom.conf`
  triggers daemon GC when free disk drops below `5G`.
- Re-run `agent-browser install` after a major agent-browser update if Chrome
  needs to be refreshed.

## Troubleshooting

| Symptom | Check |
| --- | --- |
| `nxc: repository not found` | Clone at `~/nix-config` or set `NXC_REPO`. |
| sops cannot decrypt | `~/.config/sops/age/keys.txt` exists, the VPS public key is in `.sops.yaml`, and `sops updatekeys` ran on the Mac. |
| Docker permission denied | Log out and back in after `usermod -aG docker`. |
| Ports are not reachable | Bind the published port to loopback or the Tailscale address; Docker bypasses UFW. |
| Browser crashes or the host swaps heavily | Close extra threads and keep one browser session. |

## Security Notes

- Deny public inbound traffic. Use Tailscale SSH for access.
- `yumx` requires a `sudo` password (no `NOPASSWD:ALL`), Tailscale installs from
  its signed `apt` repo, Determinate Nix is pinned in
  [ansible/group_vars/all.yml](../ansible/group_vars/all.yml), and
  `docker-user-firewall.service` blocks new public inbound traffic in
  `DOCKER-USER`.
- Treat authorization codes and age keys as passwords.
- Never commit plaintext secrets or copy a private age key between hosts.
- Still bind Docker published ports on loopback or the tailnet (`127.0.0.1:8080:8080`)
  as defense-in-depth.

### Remaining Hardening Options

- **Agent isolation**: `yumx` still belongs to the `docker` group while Codex
  runs with `approval_policy = "never"` and `danger-full-access`. If you later
  run agents on untrusted repos, move `opencode`/`codex` to a separate
  unprivileged user without `docker` group access.
- **GitHub token scope**: Use a fine-grained, repo-scoped, 90-day PAT for
  `github/personal_access_token`.
