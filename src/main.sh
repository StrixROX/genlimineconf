#!/usr/bin/env bash
set -euo pipefail

DEBUG="${DEBUG:-}"

LIB_DIR="${LIB_DIR:-@LIB_DIR@}"
CLI_DIR="${CLI_DIR:-@CLI_DIR@}"

source "$LIB_DIR/common.sh"
source "$LIB_DIR/help.sh"
source "$CLI_DIR/dir.sh"
source "$CLI_DIR/entry.sh"
source "$CLI_DIR/config.sh"

main() {
  if [[ "${EUID:-$(id -u)}" -ne 0 ]]; then
    printf 'Error: genlimineconf must be run as root or via sudo.\n' >&2
    return 1
  fi

  local cmd="${1:-}"
  if [[ -z "$cmd" || "$cmd" == "-h" ]]; then
    usage_main
    return 0
  fi
  shift

  case "$cmd" in
    init)            with_lock -x cli_init "$@" ;;
    update)          with_lock -x cli_update "$@" ;;
    add-dir)         with_lock -x cli_add_dir "$@" ;;
    remove-dir)      with_lock -x cli_remove_dir "$@" ;;
    list-dir)        with_lock -s cli_list_dir "$@" ;;
    rename-dir)      with_lock -x cli_rename_dir "$@" ;;
    set-kernel-dir)  with_lock -x cli_set_kernel_dir "$@" ;;
    add-entry)       with_lock -x cli_add_entry "$@" ;;
    remove-entry)    with_lock -x cli_remove_entry "$@" ;;
    show-entry)      with_lock -s cli_show_entry "$@" ;;
    rename-entry)    with_lock -x cli_rename_entry "$@" ;;
    update-entry)    with_lock -x cli_update_entry "$@" ;;
    show-options)    with_lock -s cli_show_options "$@" ;;
    *)
      printf 'Unknown cmd: %s\n' "$cmd" >&2
      usage_main >&2
      return 1
      ;;
  esac
}

main "$@"
