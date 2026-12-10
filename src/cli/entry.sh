#!/usr/bin/env bash
set -euo pipefail

CMD_DIR="${CMD_DIR:-@CMD_DIR@}"

source "$CMD_DIR/entry.sh"

cli_add_entry() {
  local OPTIND=1 opt is_kernel=0 parent_id="" parent_name="" t_updated="" entry_name="" entry_data=""
  while getopts ":hkP:p:t:" opt; do
    case "$opt" in
      h) usage_add_entry; return 0 ;;
      k) is_kernel=1 ;;
      P) parent_id="$OPTARG" ;;
      p) parent_name="$OPTARG" ;;
      t) t_updated="$OPTARG" ;;
      \?|:) usage_add_entry >&2; return 1 ;;
    esac
  done
  shift $((OPTIND - 1))

  [[ $# -eq 2 ]] || { usage_add_entry >&2; return 1; }
  entry_name="$1"
  entry_data="$2"

  if [[ -n "$parent_id" && -n "$parent_name" ]] ||
     [[ "$is_kernel" -eq 1 && ( -n "$parent_id" || -n "$parent_name" ) ]]; then
    usage_add_entry >&2
    return 1
  fi
  if [[ -n "$parent_id" ]] && ! is_int "$parent_id"; then
    usage_add_entry >&2
    return 1
  fi
  if [[ -n "$t_updated" ]] && ! is_int "$t_updated"; then
    usage_add_entry >&2
    return 1
  fi
  [[ -n "$entry_name" ]] || { usage_add_entry >&2; return 1; }

  printf '[App::add_entry]\n  is_kernel_dir: %d\n  parent_id: %s\n  parent_name: %s\n  t_updated: %s\n  name: "%s"\n  data:\n%s\n' \
    "$is_kernel" "${parent_id:-<none>}" "${parent_name:-<none>}" "${t_updated:-<none>}" "$entry_name" "$entry_data"
}

cli_remove_entry() {
  local OPTIND=1 opt is_id=0 is_kernel=0 parent_id="" parent_name="" t_updated="" target=""
  while getopts ":hikP:p:t:" opt; do
    case "$opt" in
      h) usage_remove_entry; return 0 ;;
      i) is_id=1 ;;
      k) is_kernel=1 ;;
      P) parent_id="$OPTARG" ;;
      p) parent_name="$OPTARG" ;;
      t) t_updated="$OPTARG" ;;
      \?|:) usage_remove_entry >&2; return 1 ;;
    esac
  done
  shift $((OPTIND - 1))

  [[ $# -le 1 ]] || { usage_remove_entry >&2; return 1; }
  target="${1:-}"

  if [[ -n "$parent_id" && -n "$parent_name" ]] ||
     [[ "$is_kernel" -eq 1 && ( -n "$parent_id" || -n "$parent_name" ) ]]; then
    usage_remove_entry >&2
    return 1
  fi
  if [[ -n "$parent_id" ]] && ! is_int "$parent_id"; then
    usage_remove_entry >&2
    return 1
  fi
  if [[ -n "$t_updated" ]] && ! is_int "$t_updated"; then
    usage_remove_entry >&2
    return 1
  fi
  if [[ "$is_id" -eq 1 ]] && ! is_int "$target"; then
    usage_remove_entry >&2
    return 1
  fi
  [[ -n "$target" ]] || { usage_remove_entry >&2; return 1; }

  printf '[App::remove_entry]\n  is_id: %d\n  is_kernel_dir: %d\n  parent_id: %s\n  parent_name: %s\n  t_updated: %s\n  target: "%s"\n' \
    "$is_id" "$is_kernel" "${parent_id:-<none>}" "${parent_name:-<none>}" "${t_updated:-<none>}" "$target"
}

cli_show_entry() {
  local OPTIND=1 opt is_id=0 is_kernel=0 parent_id="" parent_name="" target=""
  while getopts ":hikP:p:" opt; do
    case "$opt" in
      h) usage_show_entry; return 0 ;;
      i) is_id=1 ;;
      k) is_kernel=1 ;;
      P) parent_id="$OPTARG" ;;
      p) parent_name="$OPTARG" ;;
      \?|:) usage_show_entry >&2; return 1 ;;
    esac
  done
  shift $((OPTIND - 1))

  [[ $# -le 1 ]] || { usage_show_entry >&2; return 1; }
  target="${1:-}"

  if [[ -n "$parent_id" && -n "$parent_name" ]] ||
     [[ "$is_kernel" -eq 1 && ( -n "$parent_id" || -n "$parent_name" ) ]]; then
    usage_show_entry >&2
    return 1
  fi
  if [[ -n "$parent_id" ]] && ! is_int "$parent_id"; then
    usage_show_entry >&2
    return 1
  fi
  if [[ "$is_id" -eq 1 ]] && ! is_int "$target"; then
    usage_show_entry >&2
    return 1
  fi
  [[ -n "$target" ]] || { usage_show_entry >&2; return 1; }

  printf '[App::show_entry]\n  is_id: %d\n  is_kernel_dir: %d\n  parent_id: %s\n  parent_name: %s\n  target: "%s"\n' \
    "$is_id" "$is_kernel" "${parent_id:-<none>}" "${parent_name:-<none>}" "$target"
}

cli_rename_entry() {
  local OPTIND=1 opt is_id=0 is_kernel=0 parent_id="" parent_name="" t_updated="" old_target="" new_name=""
  while getopts ":hikP:p:t:" opt; do
    case "$opt" in
      h) usage_rename_entry; return 0 ;;
      i) is_id=1 ;;
      k) is_kernel=1 ;;
      P) parent_id="$OPTARG" ;;
      p) parent_name="$OPTARG" ;;
      t) t_updated="$OPTARG" ;;
      \?|:) usage_rename_entry >&2; return 1 ;;
    esac
  done
  shift $((OPTIND - 1))

  [[ $# -eq 2 ]] || { usage_rename_entry >&2; return 1; }
  old_target="$1"
  new_name="$2"

  if [[ -n "$parent_id" && -n "$parent_name" ]] ||
     [[ "$is_kernel" -eq 1 && ( -n "$parent_id" || -n "$parent_name" ) ]]; then
    usage_rename_entry >&2
    return 1
  fi
  if [[ -n "$parent_id" ]] && ! is_int "$parent_id"; then
    usage_rename_entry >&2
    return 1
  fi
  if [[ -n "$t_updated" ]] && ! is_int "$t_updated"; then
    usage_rename_entry >&2
    return 1
  fi
  if [[ "$is_id" -eq 1 ]] && ! is_int "$old_target"; then
    usage_rename_entry >&2
    return 1
  fi
  [[ -n "$new_name" ]] || { usage_rename_entry >&2; return 1; }

  printf '[App::rename_entry]\n  is_id: %d\n  is_kernel_dir: %d\n  parent_id: %s\n  parent_name: %s\n  t_updated: %s\n  old: "%s"\n  new: "%s"\n' \
    "$is_id" "$is_kernel" "${parent_id:-<none>}" "${parent_name:-<none>}" "${t_updated:-<none>}" "$old_target" "$new_name"
}
