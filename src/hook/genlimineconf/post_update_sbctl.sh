#!/usr/bin/env bash
set -euo pipefail

# Note: This hook uses sbctl to check Secure Boot status and sign
# the Limine EFI binary,

# Set both paths to run the hook; leave empty to skip.
LIMINE_EFI_BINARY=""
LIMINE_CONF_PATH=""

# Note: when using protocol `linux` with Limine, Limine uses the
# BLAKE2b checksum in limine.conf file to validate the kernel and
# initramfs files, so there is no need for signing them.

# Note: if trying to use UKIs or EFI-stub kernels (not yet supported)
# you should first sign the respective EFI file, add it to limine.conf
# with its checksum (post-signing), enroll the config file and sign the
# Limine EFI binary.

[[ -z "$LIMINE_EFI_BINARY" || -z "$LIMINE_CONF_PATH" ]] && {
  printf 'Skipping\n'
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
    if ! command -v "$cmd" >/dev/null 2>&1; then
      printf 'Error: required command not found: %s\n' "$cmd" >&2
      return 1
    fi
  done

  if ! sb_or_setup_active; then
    [[ "$?" -eq 2 ]] && return 1

    printf 'Info: Secure Boot is off and Setup Mode is off; skipping Limine config enrollment and signing\n' >&2
    return 0
  fi

  if [[ ! -f "$LIMINE_CONF_PATH" ]]; then
    printf 'Error: Limine config file not found: %s\n' "$LIMINE_CONF_PATH" >&2
    return 1
  elif [[ ! -r "$LIMINE_CONF_PATH" ]]; then
    printf 'Error: unable to read Limine config file: %s\n' "$LIMINE_CONF_PATH" >&2
    return 1
  fi

  if [[ ! -f "$LIMINE_EFI_BINARY" || ! -r "$LIMINE_EFI_BINARY" || ! -w "$LIMINE_EFI_BINARY" ]]; then
    printf 'Error: EFI binary is missing or not readable/writable: %s\n' "$LIMINE_EFI_BINARY" >&2
    return 1
  fi

  local conf_hash rc=0
  conf_hash=$(b2sum "$LIMINE_CONF_PATH") || rc="$?"
  if [[ "$rc" -ne 0 || -z "$conf_hash" ]]; then
    printf 'Error: unable to compute BLAKE2b hash for Limine config file: %s\n' "$LIMINE_CONF_PATH" >&2
    return 1
  fi
  conf_hash="${conf_hash%%[[:space:]]*}"

  limine enroll-config "$LIMINE_EFI_BINARY" "$conf_hash"
  printf 'Limine config enrolled successfully: %s\n' "$LIMINE_CONF_PATH"

  sbctl sign -s "$LIMINE_EFI_BINARY"
  printf 'Limine EFI binary signed successfully: %s\n' "$LIMINE_EFI_BINARY"

  # This is run purely for logging purposes
  # so the user can confirm the status of all the files
  sbctl verify || true
}

run_hook || exit "$?"
