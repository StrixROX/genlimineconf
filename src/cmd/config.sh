#!/usr/bin/env bash
set -euo pipefail

CONF_DIR="${CONF_DIR:-@CONF_DIR@}"

update_config() {
  local dry_run="$1"

  [[ -n "$DEBUG" ]] && {
    printf '[cmd::update_config]\n  dry_run: %d\n' "$dry_run"
  }

  if ! get_dir "1" "" "" "" "" 1>/dev/null 2>&1; then
    printf 'Error: KERNEL_DIR not found. A directory must be marked as the KERNEL_DIR' >&2
    return 1
  fi
}

show_options() {
  [[ -n "$DEBUG" ]] && {
    printf '[cmd::show_options]\n'
  }

  local conf_file="$CONF_DIR/global-options.conf"

  if [[ ! -e "$conf_file" ]]; then
    printf 'Error: global options file does not exist: %s\n' "$conf_file" >&2
    return 1
  fi

  if [[ ! -r "$conf_file" ]]; then
    printf 'Error: global options file is not readable: %s\n' "$conf_file" >&2
    return 1
  fi

  cat -- "$conf_file"
}
