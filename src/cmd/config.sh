#!/usr/bin/env bash

CONF_DIR="${CONF_DIR:-@CONF_DIR@}"

get_global_options() {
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
