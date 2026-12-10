#!/usr/bin/env bash
set -euo pipefail

CMD_DIR="${CMD_DIR:-@CMD_DIR@}"

source "$CMD_DIR/config.sh"

cli_update() {
  local OPTIND=1 opt dry_run=0
  while getopts ":hn" opt; do
    case "$opt" in
      h) usage_update; return 0 ;;
      n) dry_run=1 ;;
      \?|:) usage_update >&2; return 1 ;;
    esac
  done
  shift $((OPTIND - 1))

  [[ $# -eq 0 ]] || { usage_update >&2; return 1; }

  printf '[App::update]\n  dry_run: %d\n' "$dry_run"
}

cli_show_options() {
  local OPTIND=1 opt
  while getopts ":h" opt; do
    case "$opt" in
      h) usage_show_options; return 0 ;;
      \?|:) usage_show_options >&2; return 1 ;;
    esac
  done
  shift $((OPTIND - 1))

  [[ $# -eq 0 ]] || { usage_show_options >&2; return 1; }

  get_global_options
}
