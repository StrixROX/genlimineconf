#!/usr/bin/env bash

sync_and_sign_limine_efi() {
  local src="$1"
  local dest="$2"
  local hook="$3"

  [[ -z "$src" || -z "$dest" ]] && return 0

  if [[ ! -f "$src" || ! -r "$src" ]]; then
    printf 'Error: Limine EFI source binary is missing/unreadable: %s\n' "$src" >&2
    return 1
  fi

  local src_hash="" rc=0
  src_hash="$(sha256sum "$src")" || rc="$?"
  if [[ "$rc" -ne 0 || -z "$src_hash" ]]; then
    printf 'Error: unable to compute SHA-256 hash for Limine EFI source binary: %s\n' "$src" >&2
    return 1
  fi
  src_hash="${src_hash%%[[:space:]]*}"

  local pre_sha_file="${dest}.pre.sha256"
  local pre_hash=""
  if [[ -f "$pre_sha_file" && -r "$pre_sha_file" ]]; then
    pre_hash="$(<"$pre_sha_file")"
    pre_hash="${pre_hash%%[[:space:]]*}"
  fi

  if [[ -e "$dest" && -n "$pre_hash" && "$src_hash" == "$pre_hash" ]]; then
    return 0
  fi

  if [[ -e "$dest" ]]; then
    cp -p -- "$dest" "${dest}.bkp" || return 1
    printf 'Created backup of existing Limine EFI destination binary: %s\n' "$dest.bkp"
  fi

  cp -p -- "$src" "$dest" || return 1
  printf '%s\n' "$src_hash" > "$pre_sha_file" || return 1
  printf 'Updated Limine EFI binary and recorded SHA-256: %s -> %s\n' "$src" "$dest"

  if [[ -n "$hook" && -x "$hook" ]]; then
    "$hook" || return 1
  fi
}

xi() {
  # User-defined paths for Limine EFI binary sync and signing.
  # Leave either empty to skip the sync and post-update hook steps.
  local LIMINE_EFI_BINARY_SRC=""
  local LIMINE_EFI_BINARY_DEST=""
  local glc_sb_hook="@POST_HOOKS_DIR@/70-secure-boot"

  xbps-install "$@" || return "$?"
  sync_and_sign_limine_efi "$LIMINE_EFI_BINARY_SRC" "$LIMINE_EFI_BINARY_DEST" "$glc_sb_hook"
}
