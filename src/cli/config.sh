#!/usr/bin/env bash
set -euo pipefail

CMD_DIR="${CMD_DIR:-@CMD_DIR@}"

source "$LIB_DIR/hook.sh"
source "$CMD_DIR/config.sh"

cli_init() {
  local OPTIND=1 opt
  while getopts ":h" opt; do
    case "$opt" in
      h) usage_init; return 0 ;;
      \?|:) usage_init >&2; return 1 ;;
    esac
  done
  shift $((OPTIND - 1))

  [[ $# -eq 0 ]] || { usage_init >&2; return 1; }

  init_config
}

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

  if [[ "$dry_run" -eq 0 ]]; then 
    hook_pre_update || return 1
  fi

  update_config "$dry_run" || return 1

  if [[ "$dry_run" -eq 0 ]]; then
    hook_post_update || return 1
  fi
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

  show_options
}
