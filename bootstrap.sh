#!/usr/bin/env bash
# Rebuild this machine on top of a fresh Omarchy install.
set -euo pipefail
cd "$(dirname "$0")"

# Full upgrade with the install, as Arch requires (no partial upgrades).
sudo pacman -Syu --needed --noconfirm git ansible

if [[ ! -f vars/local.yml ]]; then
  read -rp "Dotfiles repo URL (blank to skip): " dotfiles_repo
  read -rp "NAS server address (blank to skip): " nas_server
  nas_export=""
  [[ -n $nas_server ]] && read -rp "NAS export path: " nas_export
  read -rp "Homelab DNS server, e.g. a Pi-hole (blank to skip): " homelab_dns_server
  homelab_domain=""
  [[ -n $homelab_dns_server ]] && read -rp "Homelab domain it answers for: " homelab_domain
  cat > vars/local.yml <<VARS
dotfiles_repo: "$dotfiles_repo"
nas_server: "$nas_server"
nas_export: "$nas_export"
homelab_dns_server: "$homelab_dns_server"
homelab_domain: "$homelab_domain"
VARS
fi

# AUR packages need yay, which can't run under Ansible's become, so install
# them here while sudo can prompt in this terminal.
mapfile -t aur < <(python3 -c 'import yaml; print("\n".join(yaml.safe_load(open("roles/packages/defaults/main.yml")).get("aur_packages") or []))')
((${#aur[@]})) && omarchy pkg aur add "${aur[@]}"

ansible-playbook site.yml --ask-become-pass "$@"
