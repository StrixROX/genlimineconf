#!/usr/bin/env bash

#
# Snapper plugins documentation: http://snapper.io/manpages/snapper.html#plugins
#

set -euo pipefail

###
#
# User-defined variables
#
###

DIR_NAME="Snapshots" # name of snapshots directory in genlimineconf
BOOT_PART_MOUNT="/boot" # where boot partition is mounted
KERNEL_DIR="" # (relative to BOOT_PART_MOUNT) where kernel and initramfs image are stored. See `get_entry_data()` function below.
KERNEL_CMDLINE="rw quiet loglevel=3" # kernel command line args to be passed to snapshot entries other than subvol. `See get_entry_data()` function below.

###

ACTION="${1:-}"
SUBVOLUME="${2:-}"
SNAP_ID="${4:-}"

[[ -x "@BIN_DIR@/genlimineconf" ]] || exit 0

# Only act on the root subvolume
[[ "$SUBVOLUME" != "/" ]] && exit 0

log_info() {
  local msg="$1"
  printf 'Info: %s\n' "$msg"
  logger -t "genlimineconf-snapper-plugin" -p info "$msg"
}

log_err() {
  local msg="$1"
  printf 'Error: %s\n' "$msg" >&2
  logger -t "genlimineconf-snapper-plugin" -p err "$msg"
}

log_dbg() {
  local msg="$1"
  printf 'Debug: %s\n' "$msg"
  logger -t "genlimineconf-snapper-plugin" -p debug "$msg"
}

# Extract <field> text from snapshot metadata xml
get_metadata() {
  local xml="/.snapshots/$SNAP_ID/info.xml"
  local field="$1"

  if [[ ! -r "$xml" ]]; then
    log_err "get_metadata(): Unable to read metadata file for snapshot #$SNAP_ID. Skipping."
    return 1
  fi

  # return the value
  local value
  value=$(sed -n 's:.*<'"$field"'>\(.*\)</'"$field"'>.*:\1:p' "$xml" | head -n1)

  log_dbg "get_metadata(): Read snapshot #$SNAP_ID metadata '$field': '$value'"

  printf '%s\n' "$value"
}

# Configure this function as desired
get_entry_name() {
  local snap_date
  local entry_name

  snap_date="$(get_metadata "date")" || return 1
  entry_name="$SNAP_ID | $snap_date"

  log_dbg "get_entry_name(): Generated entry_name: '$entry_name'"

  printf '%s\n' "$entry_name"
} # The entry name should be idempotent

# Configure this function as desired
get_entry_data() {
  local kernel_version
  local kernel_file_path

  kernel_version="$(uname -r)"

  kernel_file_path="${BOOT_PART_MOUNT}${KERNEL_DIR}/vmlinuz-${kernel_version}"
  if [[ ! -e "$kernel_file_path" ]]; then
    log_err "get_entry_data(): Could not find kernel at '$kernel_file_path' while attempting to update Limine configuration for snapshot #$SNAP_ID. Skipping."
    exit 1
  fi
  local initramfs_file_path="${BOOT_PART_MOUNT}${KERNEL_DIR}/initramfs-${kernel_version}.img"
  if [[ ! -e "$initramfs_file_path" ]]; then
    log_err "get_entry_data(): Could not find initramfs at '$initramfs_file_path' while attempting to update Limine configuration for snapshot #$SNAP_ID. Skipping."
    exit 1
  fi

  # Start reading here
  local snap_desc
  snap_desc="$(get_metadata description)" || return 1

  local options
  options=(
    "comment: $snap_desc"
    "protocol: linux"
    "kernel_path: boot():${KERNEL_DIR}/vmlinuz-${kernel_version}"
    "module_path: boot():${KERNEL_DIR}/initramfs-${kernel_version}.img"
    "cmdline: $KERNEL_CMDLINE rootflags=subvol=.snapshots/$SNAP_ID/snapshot"
  )

  local entry_data
  entry_data="$(printf '%s\n' "${options[@]}")"

  log_dbg "get_entry_data(): Generated entry_data: '$entry_data'"

  printf '%s\n' "$entry_data"
}

case "$ACTION" in
  create-snapshot-post|modify-snapshot-post)
    local entry_name
    local entry_data

    entry_name="$(get_entry_name)" || return 1
    entry_data="$(get_entry_data)" || return 1

    if ! genlimineconf list-dir $DIR_NAME 1>/dev/null 2>&1; then
      genlimineconf add-dir "$DIR_NAME"
    fi

    genlimineconf add-entry -p "$DIR_NAME" "$entry_name" "$entry_data"
    ;;
  delete-snapshot-post)
    local entry_name
    entry_name="$(
      genlimineconf list-dir "$DIR_NAME" \
        | grep -e "^[0-9]+:\s*${SNAP_ID}\s*\|" \
        | head -n1 \
        | sed -e 's/^[0-9]+:\s*//'
    )"

    if [[ -n "$entry_name" ]]; then
      genlimineconf remove-entry -p "$DIR_NAME" "$entry_name"
    fi
    ;;
  *)
    exit 0
    ;;
esac
```
