# machine-setup

Rebuilds my laptop on top of a fresh [Omarchy](https://omarchy.org/) install.
Omarchy sets up the base system, desktop, services and firewall. This adds my
extra packages, dotfiles, tools, user services and NAS mount.

## Rebuild

On a fresh Omarchy install:

```bash
git clone https://github.com/stoicrogue/machine-setup.git ~/Projects/machine-setup
~/Projects/machine-setup/bootstrap.sh
```

`bootstrap.sh` updates the system, installs Ansible, asks for the dotfiles repo
and NAS address (saved to `vars/local.yml`, which git ignores), and runs the
playbook. It asks for your sudo password once.

## Preview or re-run

```bash
ansible-playbook site.yml --check --diff --ask-become-pass
ansible-playbook site.yml --ask-become-pass
```

Running it again changes nothing unless something is missing. It only adds
things: it never removes or downgrades.

## What it does

| Role | What |
|---|---|
| packages | Installs the extras in `roles/packages/defaults/main.yml`. AUR-only ones (`aur_packages`) are installed by `bootstrap.sh`, and the playbook reports any that are missing |
| dotfiles | `chezmoi init --apply` from your dotfiles repo (skipped if already set up) |
| tools | `mise install` for the tools in your chezmoi-managed mise config |
| comfyui | Clones ComfyUI to `~/ComfyUI` and sets up its uv venv with ROCm PyTorch. Runs before dotfiles, because chezmoi adds files inside `~/ComfyUI` (the `comfyui` launcher, a README and starter workflows) |
| comfy_studio | Installs Comfy Studio, a small web UI for ComfyUI at http://127.0.0.1:8189, from `~/Projects/comfy-studio` (set `comfy_studio_repo` to clone it). Adds a user service and an app launcher entry; skipped if there is no checkout |
| services | Enables the user services in `roles/services/defaults/main.yml` |
| power | Adds a logind drop-in so closing the lid on AC power doesn't suspend (it still does on battery) |
| llm | Installs llama.cpp with the Vulkan backend, downloads Qwen3.6-35B-A3B (~22 GB, checksum-pinned) to `~/LLM/models`, and runs it as the `llama-server` user service at http://127.0.0.1:8080/v1 with a 64K context. Nothing loads at boot: a socket on the port starts the server on the first request (~10 s), and the model unloads again after 5 idle minutes so it doesn't hold memory ComfyUI needs. Also runs Gemma 4 26B-A4B with its image projector (~18 GB) as the `llama-vision` user service at http://127.0.0.1:8081/v1 (16K context, unloads after 2 idle minutes), and raises the GPU memory cap to 46 GiB (`ttm.pages_limit` in `/etc/limine-entry-tool.d/llm-gtt.conf`, after a reboot) so both models fit. Installs Hermes Agent (`~/.hermes`) and builds Hermes Desktop ("Hermes" in the app launcher), points it at Qwen, and sends its image analysis to Gemma (`auxiliary.vision`, thinking off: ~45 s per image). `--tags llm` runs just this; `--tags hermes` runs just the Hermes part, without sudo |
| tailscale | Installs Tailscale and starts `tailscaled`. Once you've signed in, shares Comfy Studio on the tailnet only (`tailscale serve`, http://<hostname>:8189), so your phone can reach it; Studio itself still listens on 127.0.0.1 |
| nas | Adds an NFS automount at `~/nas` to fstab. `--tags nas` runs just this |
| homelab_dns | Adds a systemd-resolved drop-in that sends one local domain's lookups to your own DNS server only (`homelab_dns_server`, `homelab_domain` in `vars/local.yml`), so local names don't fail when resolved switches to the router. `--tags dns` runs just this |
| reminders | Prints the manual steps below |

## Not automated, on purpose

- **Omarchy itself.** Install it from its ISO first. It also handles the
  firewall, Docker and the hardware-specific packages.
- **Disk layout, encryption, fstab entries for local disks, bootloader,
  snapshots.** These are tied to the hardware.
- **Secrets.** Restore your SSH key by hand, then log in to `gh`, `claude`
  and `codex`. Open your KeePassXC database by hand.
- **Steam.** Run `omarchy install gaming steam`. It enables multilib and picks
  the 32-bit graphics drivers for your GPU.
- **Fingerprint and dictation.** Run `omarchy setup security fingerprint` and
  `omarchy install dictation voxtype` yourself. Both are interactive.
- **ComfyUI models.** Checkpoints and LoRAs are large and come from Civitai,
  which needs an API key. Download them by hand into `~/ComfyUI/models/`.
- **Docker group.** Omarchy leaves you out of the `docker` group on purpose,
  because membership is equivalent to root. Use
  `omarchy setup security sudoless docker` if you want it.
- **Hostname, Wi-Fi, usernames and addresses.** Kept out so this repo can be
  public.
