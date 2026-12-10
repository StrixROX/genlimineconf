#!/usr/bin/env bash
set -euo pipefail

LOCK_FILE="${LOCK_FILE:-@LOCK_FILE@}"

is_int() {
  [[ "${1:-}" =~ ^-?[0-9]+$ ]]
}

default_os_name() {
  if [[ -r /etc/os-release ]]; then
    sed -n 's/^NAME=["'\'']\?\([^"'\'']*\)["'\'']\?$/\1/p' /etc/os-release | head -n1
  fi
}

with_lock() {
  local mode="$1"
  shift
  local dir
  dir="$(dirname "$LOCK_FILE")"
  mkdir -p "$dir"
  (
    exec 9>"$LOCK_FILE"
    flock "$mode" -w 30 9
    "$@"
  )
}
