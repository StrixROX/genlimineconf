#!/usr/bin/env bash
set -euo pipefail

source "@LIB_DIR@/common.sh"
source "@LIB_DIR@/help.sh"
source "@CMD_DIR@/dir.sh"
source "@CMD_DIR@/entry.sh"
source "@CMD_DIR@/config.sh"

main() {
  local cmd="${1:-}"
  if [[ -z "$cmd" || "$cmd" == "-h" ]]; then
    usage_main
    return 0
  fi
  shift

  case "$cmd" in
    update)       with_lock -x cmd_update "$@" ;;
    add-dir)      with_lock -x cmd_add_dir "$@" ;;
    remove-dir)   with_lock -x cmd_remove_dir "$@" ;;
    list-dir)     with_lock -s cmd_list_dir "$@" ;;
    rename-dir)   with_lock -x cmd_rename_dir "$@" ;;
    add-entry)    with_lock -x cmd_add_entry "$@" ;;
    remove-entry) with_lock -x cmd_remove_entry "$@" ;;
    show-entry)   with_lock -s cmd_show_entry "$@" ;;
    rename-entry) with_lock -x cmd_rename_entry "$@" ;;
    show-options) with_lock -s cmd_show_options "$@" ;;
    *)
      echo "Unknown cmd: $cmd" >&2
      usage_main >&2
      return 1
      ;;
  esac
}

main "$@"
