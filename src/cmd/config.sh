#!/usr/bin/env bash
set -euo pipefail

cmd_update() {
  local OPTIND=1 opt
  while getopts ":h" opt; do
    case "$opt" in
      h) usage_update; return 0 ;;
      \?|:) usage_update >&2; return 1 ;;
    esac
  done
  shift $((OPTIND - 1))

  [[ $# -eq 0 ]] || { usage_update >&2; return 1; }

  printf '[App::update]\n'
}

cmd_show_options() {
  local OPTIND=1 opt
  while getopts ":h" opt; do
    case "$opt" in
      h) usage_show_options; return 0 ;;
      \?|:) usage_show_options >&2; return 1 ;;
    esac
  done
  shift $((OPTIND - 1))

  [[ $# -eq 0 ]] || { usage_show_options >&2; return 1; }
  printf '[App::show_options]\n'
}
