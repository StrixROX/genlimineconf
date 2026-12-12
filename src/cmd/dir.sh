#!/usr/bin/env bash
set -euo pipefail

add_dir() {
  local is_kernel="$1"
  local parent_id="$2"
  local parent_name="$3"
  local dir_name="$4"

  [[ -n "$DEBUG" ]] && {
    printf '[cmd::add_dir]\n  is_kernel_dir: %d\n  parent_id: %s\n  parent_name: %s\n  name: "%s"\n' \
    "$is_kernel" "${parent_id:-<none>}" "${parent_name:-<none>}" "$dir_name"
  }

  local parent_dir
  local new_id
  local new_dir

  parent_dir="$(get_dir "" "$parent_id" "$parent_name" "")" || return 1

  if [[ "$is_kernel" -eq 1 ]]; then
    local kernel_marker
    kernel_marker="$(find "$ENTRIES_DIR" -type f -name ".kernel" -print -quit)"

    if [[ -n "$kernel_marker" ]]; then
      local kernel_dir
      kernel_dir="$(get_name "$(dirname -- "$kernel_marker")")"
      printf 'Error: %s is already marked as KERNEL_DIR. Unmark or remove %s to add a new KERNEL_DIR\n' \
        "$kernel_dir" "$kernel_dir" >&2
      return 1
    fi
  fi

  new_id="$(get_new_id)"
  new_dir="${parent_dir}/${new_id}#${dir_name}"
  if [[ -e "$new_dir" ]]; then
    printf 'Error: directory %s with ID %d already exists\n' "$dir_name" "$new_id" >&2
    return 1
  fi

  mkdir -p "$new_dir"
  if [[ "$is_kernel" -eq 1 ]]; then
    touch "$new_dir/.kernel"
  fi

  update_max_id "$new_id"
}

remove_dir() {
  local is_id="$1"
  local parent_id="$2"
  local parent_name="$3"
  local target="$4"

  [[ -n "$DEBUG" ]] && {
    printf '[cmd::remove_dir]\n  is_id: %d\n  parent_id: %s\n  parent_name: %s\n  target: "%s"\n' \
      "$is_id" "${parent_id:-<none>}" "${parent_name:-<none>}" "$target"
  }

  local parent_dir
  local target_dir

  parent_dir="$(get_dir "" "$parent_id" "$parent_name" "")" || return 1

  if [[ "$is_id" -eq 1 ]]; then
    target_dir="$(get_dir "" "$target" "" "$parent_dir")" || return 1
  else
    target_dir="$(get_dir "" "" "$target" "$parent_dir")" || return 1
  fi

  rm -rf -- "$target_dir"
}

list_dir() {
  local is_id="$1"
  local parent_id="$2"
  local parent_name="$3"
  local target="$4"

  [[ -n "$DEBUG" ]] && {
    printf '[cmd::list_dir]\n  is_id: %d\n  parent_id: %s\n  parent_name: %s\n  target: "%s"\n' \
      "$is_id" "${parent_id:-<none>}" "${parent_name:-<none>}" "$target"
  }

  local parent_dir
  local target_dir

  parent_dir="$(get_dir "" "$parent_id" "$parent_name" "")" || return 1

  if [[ "$is_id" -eq 1 ]]; then
    target_dir="$(get_dir "" "$target" "" "$parent_dir")" || return 1
  else
    target_dir="$(get_dir "" "" "$target" "$parent_dir")" || return 1
  fi

  local node_id
  local node_name

  node_id="$(get_id "$target_dir" 2>/dev/null || true)"; node_id="${node_id:-?}"
  node_name="$(get_name "$target_dir" 2>/dev/null || true)"; node_name="${node_name:-?}"

  printf '%s:\t%s/\n' "$node_id" "$node_name"

  while IFS="\n" read -r entry; do
    node_id="$(get_id "$target_dir/$entry" 2>/dev/null || true)"; node_id="${node_id:-?}"
    node_name="$(get_name "$target_dir/$entry" 2>/dev/null || true)"; node_name="${node_name:-?}"

    [[ -d "$target_dir/$entry" ]] && { node_name="${node_name}/"; }

    printf '%s:\t  %s\n' "$node_id" "$node_name"
  done < <(ls -- "$target_dir")
}

rename_dir() {
  local is_id="$1"
  local parent_id="$2"
  local parent_name="$3"
  local old_target="$4"
  local new_name="$5"

  [[ -n "$DEBUG" ]] && {
    printf '[cmd::rename_dir]\n  is_id: %d\n  parent_id: %s\n  parent_name: %s\n  old: "%s"\n  new: "%s"\n' \
      "$is_id" "${parent_id:-<none>}" "${parent_name:-<none>}" "$old_target" "$new_name"
  }

  local parent_dir
  local target_dir
  local target_dir_id
  local target_dir_name
  local new_dir

  parent_dir="$(get_dir "" "$parent_id" "$parent_name" "")" || return 1

  target_dir=""
  if [[ "$is_id" -eq 1 ]]; then
    target_dir="$(get_dir "" "$old_target" "" "$parent_dir")" || return 1
  else
    target_dir="$(get_dir "" "" "$old_target" "$parent_dir")" || return 1
  fi

  target_dir_id="$(get_id "$target_dir")"
  target_dir_name="$(get_name "$target_dir")"

  new_dir="${parent_dir}/${target_dir_id}#${new_name}" || return 1

  if [[ -e "$new_dir" ]]; then
    printf 'Error: directory %s with ID %d already exists\n' "$target_dir_name" "$target_dir_id" >&2
    return 1
  fi

  mv -- "$target_dir" "$new_dir"
}

set_kernel_dir() {
  local is_id="$1"
  local parent_id="$2"
  local parent_name="$3"
  local target="$4"

  [[ -n "$DEBUG" ]] && {
    printf '[cmd::set_kernel_dir]\n  is_id: %d\n  parent_id: %s\n  parent_name: %s\n  target: "%s"\n' \
      "$is_id" "${parent_id:-<none>}" "${parent_name:-<none>}" "$target"
  }

  local parent_dir
  local target_dir
  local kernel_dir

  parent_dir="$(get_dir "" "$parent_id" "$parent_name" "")" || return 1

  if [[ "$is_id" -eq 1 ]]; then
    target_dir="$(get_dir "" "$target" "" "$parent_dir")" || return 1
  else
    target_dir="$(get_dir "" "" "$target" "$parent_dir")" || return 1
  fi

  kernel_dir="$(get_dir 1 "" "" "" 2>/dev/null || true)"
  if [[ -n "$kernel_dir" && "$target_dir" == "$kernel_dir" ]]; then
    printf 'Error: %s is already marked as KERNEL_DIR\n' "$(get_name "$target_dir")" >&2
    return 1
  fi

  if [[ -n "$kernel_dir" ]]; then
    rm -f -- "${kernel_dir}/.kernel"
  fi

  touch -- "${target_dir}/.kernel"
}
