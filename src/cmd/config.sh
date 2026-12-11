#!/usr/bin/env bash
set -euo pipefail

CONF_DIR="${CONF_DIR:-@CONF_DIR@}"

update_config() {
  local dry_run="$1"

  [[ -n "$DEBUG" ]] && {
    printf '[cmd::update_config]\n  dry_run: %d\n' "$dry_run"
  }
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
