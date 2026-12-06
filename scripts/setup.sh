#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd -- "$SCRIPT_DIR/.." && pwd)"
VM_NAME="debian-podman"
VM_USER="debian"
ADMIN_USER="forgejo-admin"
SSH_KEY="${HOME}/.ssh/debian-podman"

if (( EUID == 0 )); then
  ansible_command=(ansible-playbook)
else
  sudo -v
  ansible_command=(sudo env "HOME=$HOME" ansible-playbook)
fi

cd "$PROJECT_ROOT"

printf '%s\n' "Installing Ansible..."
bash "$SCRIPT_DIR/install-ansible.sh"

printf '%s\n' "Provisioning the local VM, Forgejo, and runner..."
"${ansible_command[@]}" \
  -i localhost, \
  ansible/create-debian-podman-vm.yml

if [[ ! -r "$SSH_KEY" ]]; then
  printf 'The VM SSH key is not readable: %s\n' "$SSH_KEY" >&2
  exit 1
fi

if (( EUID == 0 )); then
  virsh_command=(virsh)
else
  virsh_command=(sudo virsh)
fi

vm_ip="$("${virsh_command[@]}" --connect qemu:///system domifaddr "$VM_NAME" --source lease |
  awk '$3 == "ipv4" { sub(/\/.*/, "", $4); print $4; exit }')"

if [[ -z "$vm_ip" ]]; then
  printf 'Could not discover an IPv4 address for VM %s.\n' "$VM_NAME" >&2
  exit 1
fi

if ! admin_password="$(
  ssh \
    -i "$SSH_KEY" \
    -o BatchMode=yes \
    -o StrictHostKeyChecking=accept-new \
    -o ConnectTimeout=10 \
    "${VM_USER}@${vm_ip}" \
    'sudo -n cat /etc/forgejo/admin-password'
)"; then
  printf 'Could not read the Forgejo admin password from VM %s.\n' "$vm_ip" >&2
  exit 1
fi

if [[ -z "$admin_password" ]]; then
  printf 'The Forgejo admin password file on VM %s is empty.\n' "$vm_ip" >&2
  exit 1
fi

printf '\n%s\n' "Forgejo setup complete."
printf 'Forgejo URL:      http://%s:3000/\n' "$vm_ip"
printf 'Admin username:   %s\n' "$ADMIN_USER"
printf 'Admin password:   %s\n' "$admin_password"
