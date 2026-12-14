#!/usr/bin/env bash
set -euo pipefail

# Set both paths to run the hook; leave empty to skip.
LIMINE_EFI_BINARY=""
LIMINE_CONF_PATH=""

run_hook() {
  if [[ -z "$LIMINE_EFI_BINARY" || -z "$LIMINE_CONF_PATH" ]]; then
    printf 'Warn: LIMINE_EFI_BINARY or LIMINE_CONF_PATH is not set; skipping.\n' >&2
    exit 0
  fi

  if ! command -v sbctl >/dev/null 2>&1; then
    printf 'Error: sbctl not found; cannot sign "%s".\n' "$LIMINE_EFI_BINARY" >&2
    exit 1
  fi

  if ! command -v limine >/dev/null 2>&1; then
    printf 'Error: limine CLI not found; cannot run "limine enroll-config".\n' >&2
    exit 1
  fi

  if [[ ! -r "$LIMINE_CONF_PATH" ]]; then
    printf 'Error: Config file is not readable: %s\n' "$LIMINE_CONF_PATH" >&2
    exit 1
  fi

  if [[ ! -f "$LIMINE_EFI_BINARY" || ! -r "$LIMINE_EFI_BINARY" || ! -w "$LIMINE_EFI_BINARY" ]]; then
    printf 'Error: EFI binary is missing or not readable/writable: %s\n' "$LIMINE_EFI_BINARY" >&2
    exit 1
  fi

  local conf_hash _
  read -r conf_hash _ < <(b2sum "$LIMINE_CONF_PATH")
  if [[ -z "$conf_hash" ]]; then
    printf 'Error: Failed to compute BLAKE2b hash for %s\n' "$LIMINE_CONF_PATH" >&2
    exit 1
  fi

  limine enroll-config "$LIMINE_EFI_BINARY" "$conf_hash"
  sbctl sign -s "$LIMINE_EFI_BINARY"
  sbctl verify || true
}

run_hook
