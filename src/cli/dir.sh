#!/usr/bin/env bash
set -euo pipefail

CMD_DIR="${CMD_DIR:-@CMD_DIR@}"

source "$CMD_DIR/dir.sh"

cli_add_dir() {
  local OPTIND=1 opt is_kernel=0 parent_id="" parent_name="" dir_name=""
  while getopts ":hkP:p:" opt; do
    case "$opt" in
      h) usage_add_dir; return 0 ;;
      k) is_kernel=1 ;;
      P) parent_id="$OPTARG" ;;
      p) parent_name="$OPTARG" ;;
      \?|:) usage_add_dir >&2; return 1 ;;
    esac
  done
  shift $((OPTIND - 1))

  [[ $# -le 1 ]] || { usage_add_dir >&2; return 1; }
  dir_name="${1:-}"

  if [[ -n "$parent_id" && -n "$parent_name" ]]; then
    usage_add_dir >&2
    return 1
  fi
  if [[ -n "$parent_id" ]] && ! is_int "$parent_id"; then
    usage_add_dir >&2
    return 1
  fi
  if [[ -z "$dir_name" && "$is_kernel" -eq 1 ]]; then
    dir_name="$(default_os_pretty_name)"
  fi
  [[ -n "$dir_name" ]] || { usage_add_dir >&2; return 1; }

  add_dir "$is_kernel" "$parent_id" "$parent_name" "$dir_name"
}

cli_remove_dir() {
  local OPTIND=1 opt is_id=0 parent_id="" parent_name="" target=""
  while getopts ":hiP:p:" opt; do
    case "$opt" in
      h) usage_remove_dir; return 0 ;;
      i) is_id=1 ;;
      P) parent_id="$OPTARG" ;;
      p) parent_name="$OPTARG" ;;
      \?|:) usage_remove_dir >&2; return 1 ;;
    esac
  done
  shift $((OPTIND - 1))

  [[ $# -le 1 ]] || { usage_remove_dir >&2; return 1; }
  target="${1:-}"

  if [[ -n "$parent_id" && -n "$parent_name" ]]; then
    usage_remove_dir >&2
    return 1
  fi
  if [[ -n "$parent_id" ]] && ! is_int "$parent_id"; then
    usage_remove_dir >&2
    return 1
  fi
  if [[ "$is_id" -eq 1 ]] && ! is_int "$target"; then
    usage_remove_dir >&2
    return 1
  fi
  [[ -n "$target" ]] || { usage_remove_dir >&2; return 1; }

  remove_dir "$is_id" "$parent_id" "$parent_name" "$target" || return "$?"
  cli_update || return "$?"
}

cli_list_dir() {
  local OPTIND=1 opt is_id=0 parent_id="" parent_name="" target="" has_opts=0
  while getopts ":hiP:p:" opt; do
    case "$opt" in
      h) usage_list_dir; return 0 ;;
      i) is_id=1 ;;
      P) parent_id="$OPTARG" ;;
      p) parent_name="$OPTARG" ;;
      \?|:) usage_list_dir >&2; return 1 ;;
    esac
  done
  shift $((OPTIND - 1))

  [[ $# -le 1 ]] || { usage_list_dir >&2; return 1; }
  target="${1:-}"

  if [[ "$is_id" -ne 0 || -n "$parent_id" || -n "$parent_name" ]]; then
    has_opts=1
  fi

  if [[ -n "$parent_id" && -n "$parent_name" ]]; then
    usage_list_dir >&2
    return 1
  fi
  if [[ -n "$parent_id" ]] && ! is_int "$parent_id"; then
    usage_list_dir >&2
    return 1
  fi
  if [[ "$is_id" -eq 1 ]] && ! is_int "$target"; then
    usage_list_dir >&2
    return 1
  fi
  [[ -n "$target" ]] || [[ -z "$target" && "$has_opts" -eq 0 ]] || {
    usage_list_dir >&2
    return 1
  }

  list_dir "$is_id" "$parent_id" "$parent_name" "$target"
}

cli_rename_dir() {
  local OPTIND=1 opt is_id=0 parent_id="" parent_name="" old_target="" new_name=""
  while getopts ":hiP:p:" opt; do
    case "$opt" in
      h) usage_rename_dir; return 0 ;;
      i) is_id=1 ;;
      P) parent_id="$OPTARG" ;;
      p) parent_name="$OPTARG" ;;
      \?|:) usage_rename_dir >&2; return 1 ;;
    esac
  done
  shift $((OPTIND - 1))

  [[ $# -eq 2 ]] || { usage_rename_dir >&2; return 1; }
  old_target="$1"
  new_name="$2"

  if [[ -n "$parent_id" && -n "$parent_name" ]]; then
    usage_rename_dir >&2
    return 1
  fi
  if [[ -n "$parent_id" ]] && ! is_int "$parent_id"; then
    usage_rename_dir >&2
    return 1
  fi
  if [[ "$is_id" -eq 1 ]] && ! is_int "$old_target"; then
    usage_rename_dir >&2
    return 1
  fi
  [[ -n "$new_name" ]] || { usage_rename_dir >&2; return 1; }

  rename_dir "$is_id" "$parent_id" "$parent_name" "$old_target" "$new_name" || return "$?"
  cli_update || return "$?"
}

cli_set_kernel_dir() {
  local OPTIND=1 opt is_id=0 parent_id="" parent_name="" target=""
  while getopts ":hiP:p:" opt; do
    case "$opt" in
      h) usage_set_kernel_dir; return 0 ;;
      i) is_id=1 ;;
      P) parent_id="$OPTARG" ;;
      p) parent_name="$OPTARG" ;;
      \?|:) usage_set_kernel_dir >&2; return 1 ;;
    esac
  done
  shift $((OPTIND - 1))

  [[ $# -eq 1 ]] || { usage_set_kernel_dir >&2; return 1; }
  target="$1"

  if [[ -n "$parent_id" && -n "$parent_name" ]]; then
    usage_set_kernel_dir >&2
    return 1
  fi
  if [[ -n "$parent_id" ]] && ! is_int "$parent_id"; then
    usage_set_kernel_dir >&2
    return 1
  fi
  if [[ "$is_id" -eq 1 ]] && ! is_int "$target"; then
    usage_set_kernel_dir >&2
    return 1
  fi
  [[ -n "$target" ]] || { usage_set_kernel_dir >&2; return 1; }

  set_kernel_dir "$is_id" "$parent_id" "$parent_name" "$target"
}
