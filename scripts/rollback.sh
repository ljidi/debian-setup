#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd -- "$SCRIPT_DIR/.." && pwd)"

if ! command -v ansible-playbook >/dev/null 2>&1; then
  printf 'ansible-playbook is required; install Ansible before running rollback.\n' >&2
  exit 1
fi

if (( EUID == 0 )); then
  ansible_command=(ansible-playbook)
else
  sudo -v
  ansible_command=(sudo env "HOME=$HOME" ansible-playbook)
fi

cd "$PROJECT_ROOT"
"${ansible_command[@]}" \
  -i localhost, \
  ansible/rollback.yml
