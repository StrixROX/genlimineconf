#!/usr/bin/env bash
#
# Kernel post-remove hook for genlimineconf-snapper-plugin.
#
# Arguments passed to this script: $1 pkgname, $2 version.
#
PKGNAME="$1"
VERSION="$2"

genlimineconf="@BIN_DIR@/genlimineconf"

if [ ! -x "$genlimineconf" ]; then
  exit 0
fi

if ! command -v snapper 1>/dev/null 2>&1; then
  exit 0
fi

set -euo pipefail

SNAPSHOTS_DIR_NAME="Snapshots"

# Remove snapshot entries from limine that boot using this kernel version.
# You can still do manual rollbacks using snapper after booting
remove_related_snapshot_entries() {
  local entries
  entries="$(genlimineconf list-dir "$SNAPSHOTS_DIR_NAME")" || return 1

  local entry
  while IFS= read -r entry || [[ -n "$entry" ]]; do
    local entry_id
    entry_id="$(printf '%s\n' "$entry" | sed -E 's|^([0-9]+):.*$|\1|')"

    [[ -n "$entry_id" ]] || continue

    genlimineconf show-entry -i "$entry_id" | grep -qE "vmlinuz-${VERSION}" \
      && genlimineconf remove-entry -i "$entry_id" || continue
  done < <(printf '%s\n' "$entries")
}

remove_related_snapshot_entries
