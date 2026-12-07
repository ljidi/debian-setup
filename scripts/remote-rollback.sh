#!/usr/bin/env bash
set -euo pipefail

REPOSITORY_ARCHIVE="https://github.com/ljidi/debian-setup/archive/refs/heads/main.tar.gz"

if [[ ! -r /etc/os-release ]]; then
  printf 'Cannot identify the operating system: /etc/os-release is unavailable.\n' >&2
  exit 1
fi

. /etc/os-release
if [[ "${ID:-}" != "debian" && " ${ID_LIKE:-} " != *" debian "* ]]; then
  printf 'This rollback supports Debian-based systems only.\n' >&2
  exit 1
fi

if ! command -v apt-get >/dev/null 2>&1; then
  printf 'apt-get is required but was not found.\n' >&2
  exit 1
fi

if (( EUID == 0 )); then
  SUDO=()
elif command -v sudo >/dev/null 2>&1; then
  SUDO=(sudo)
else
  printf 'Run as root or install sudo to install the download prerequisites.\n' >&2
  exit 1
fi

printf '%s\n' "Installing download prerequisites..."
"${SUDO[@]}" apt-get update
"${SUDO[@]}" apt-get install --yes --no-install-recommends \
  ca-certificates curl tar wget

work_dir="$(mktemp -d "${TMPDIR:-/tmp}/debian-setup.XXXXXX")"
trap 'rm -rf -- "$work_dir"' EXIT

archive_path="$work_dir/repository.tar.gz"
curl --fail --location --silent --show-error \
  --output "$archive_path" "$REPOSITORY_ARCHIVE"

tar --extract --gzip --file "$archive_path" --directory "$work_dir"

repository_dirs=("$work_dir"/debian-setup-*)
if [[ ${#repository_dirs[@]} -ne 1 || ! -f "${repository_dirs[0]}/scripts/rollback.sh" ]]; then
  printf 'The downloaded archive does not contain the expected rollback script.\n' >&2
  exit 1
fi

repository_dir="${repository_dirs[0]}"
chmod +x "$repository_dir"/scripts/*.sh
"$repository_dir/scripts/rollback.sh" "$@"
