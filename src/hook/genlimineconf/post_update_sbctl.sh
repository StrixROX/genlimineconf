#!/usr/bin/env bash
set -euo pipefail

# Note: This hook uses sbctl to check Secure Boot status and sign
# the Limine EFI binary.

[[ -r "@CONF_DIR@/secure-boot-options" ]] || {
  printf 'Secure boot hook config file not found: @CONF_DIR@/secure-boot-options. Skipping\n'
  exit 0
}

source "@CONF_DIR@/secure-boot-options"

# Set all variables to run the hook; leave empty to skip.
LIMINE_EFI_BINARY="${LIMINE_EFI_BINARY:-}" # (output)
LIMINE_CONF_PATH="${LIMINE_CONF_PATH:-}"

# Note: we can't re-sign the EFI binary after enrolling limine.conf
# hash as it causes an "incorrect digest" error. So, a fresh Limine
# EFI binary is needed each time to enroll the new config and sign.
# This should be located at LIMINE_EFI_SRC.

LIMINE_EFI_SRC="${LIMINE_EFI_SRC:-}" # (input)

# Note: when using protocol `linux` with Limine, Limine uses the
# BLAKE2b checksum in limine.conf file to validate the kernel and
# initramfs files, so there is no need for signing them.

# Note: if trying to use UKIs or EFI-stub kernels (not yet supported)
# you should first sign the respective EFI file, add it to limine.conf
# with its checksum (post-signing), enroll the config file and sign the
# Limine EFI binary.

[[ -z "$LIMINE_EFI_BINARY" || -z "$LIMINE_CONF_PATH" || -z "$LIMINE_EFI_SRC" ]] && {
  printf 'Secure boot hook config variables not defined. Skipping\n'
  exit 0
}

sb_or_setup_active() {
  local status_json
  status_json="$(sbctl status --json)" || {
    printf 'Error: unable to read secure boot status\n' >&2
    return 2
  }

  if grep -qEi '"(secure_boot|setup_mode)"[[:space:]]*:[[:space:]]*(true|"enabled")' <<< "$status_json"; then
    return 0
  fi

  return 1
}

run_hook() {
  local cmd
  for cmd in sbctl limine b2sum; do
    if ! command -v "$cmd" 1>/dev/null 2>&1; then
      printf 'Error: required command not found: %s\n' "$cmd" >&2
      return 1
    fi
  done

  local rc=0
  sb_or_setup_active || rc="$?"
  if [[ ! "$rc" -eq 0 ]]; then
    [[ "$rc" -eq 2 ]] && return 1

    printf 'Info: Secure Boot is off and Setup Mode is off; skipping Limine config enrollment and signing\n' >&2
    return 0
  fi

  [[ -r "$LIMINE_CONF_PATH" && -f "$LIMINE_CONF_PATH" ]] || {
    printf 'Error: Limine config file missing or unreadable: %s\n' "$LIMINE_CONF_PATH" >&2
    return 1
  }

  [[ -r "$LIMINE_EFI_SRC" && -f "$LIMINE_EFI_SRC" ]] || {
    printf 'Error: Limine source EFI binary missing or unreadable: %s\n' "$LIMINE_EFI_SRC" >&2
    return 1
  }

  local efi_dest_dir
  efi_dest_dir="$(dirname -- "$LIMINE_EFI_BINARY")"
  [[ -d "$efi_dest_dir" ]] || {
    printf 'Error: Limine EFI binary destination directory does not exist: %s\n' "$efi_dest_dir" >&2
    return 1
  }

  local conf_hash
  conf_hash=$(b2sum "$LIMINE_CONF_PATH") || rc="$?"
  if [[ "$rc" -ne 0 || -z "$conf_hash" ]]; then
    printf 'Error: unable to compute BLAKE2b hash for Limine config file: %s\n' "$LIMINE_CONF_PATH" >&2
    return 1
  fi
  conf_hash="${conf_hash%%[[:space:]]*}"

  local has_old=0
  if [[ -f "$LIMINE_EFI_BINARY" ]]; then
    mv -f -- "$LIMINE_EFI_BINARY" "$LIMINE_EFI_BINARY.old"

    trap "mv -f -- \"${LIMINE_EFI_BINARY}.old\" \"${LIMINE_EFI_BINARY}\"" INT RETURN EXIT

    has_old=1
  fi

  cp -- "$LIMINE_EFI_SRC" "$LIMINE_EFI_BINARY"

  limine enroll-config "$LIMINE_EFI_BINARY" "$conf_hash"
  printf 'Limine config enrolled successfully: %s\n' "$LIMINE_CONF_PATH"

  sbctl sign -s "$LIMINE_EFI_BINARY"
  printf 'Limine EFI binary signed successfully: %s\n' "$LIMINE_EFI_BINARY"

  trap - INT RETURN EXIT

  [[ "$has_old" -eq 1 ]] && rm -f "$LIMINE_EFI_BINARY.old"

  # This is run purely for logging purposes
  # so the user can confirm the status of all the files
  sbctl verify || true
}

run_hook || exit "$?"
