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
  local new_dir
  local new_id

  parent_dir="$(get_dir "" "$parent_id" "$parent_name" "")"
  [[ "$?" -eq 0 ]] || return 1

  if [[ "$is_kernel" -eq 1 ]]; then
    local existing_kernel_dir
    existing_kernel_dir="$(find "$ENTRIES_DIR" -type f -name ".kernel" -print -quit)"

    if [[ -n "$existing_kernel_dir" ]]; then
      printf 'Error: KERNEL_DIR already exists\n' >&2
      return 1
    fi
  fi

  new_dir="$parent_dir/$dir_name"
  if [[ -e "$new_dir" ]]; then
    printf 'Error: Directory already exists\n' >&2
    return 1
  fi

  new_id="$(get_new_id)"

  mkdir -p "$new_dir"
  touch "$new_dir/.id_$new_id"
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

  parent_dir="$(get_dir "" "$parent_id" "$parent_name" "")"
  [[ "$?" -eq 0 ]] || return 1

  if [[ "$is_id" -eq 1 ]]; then
    target_dir="$(get_dir "" "$target" "" "$parent_dir")"
  else
    target_dir="$(get_dir "" "" "$target" "$parent_dir")"
  fi

  [[ "$?" -eq 0 ]] || return 1

  rm -rf "$target_dir"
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

  parent_dir="$(get_dir "" "$parent_id" "$parent_name" "")"
  [[ "$?" -eq 0 ]] || return 1

  if [[ "$is_id" -eq 1 ]]; then
    target_dir="$(get_dir "" "$target" "" "$parent_dir")"
  else
    target_dir="$(get_dir "" "" "$target" "$parent_dir")"
  fi

  [[ "$?" -eq 0 ]] || return 1

  local id

  id="$(get_id "$target_dir" 2>/dev/null || true)"
  printf '%s:\t%s/\n' "${id:-?}" "$(basename "$target_dir")"

  while IFS="\n" read -r entry; do
    id="$(get_id "$target_dir/$entry" 2>/dev/null || true)"
    [[ -f "$target_dir/$entry" ]] && {
      entry="${entry#*\#}"
    }
    printf '%s:\t  %s\n' "${id:-?}" "$entry"
  done < <(ls -p -- "$target_dir")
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
  local new_dir

  parent_dir="$(get_dir "" "$parent_id" "$parent_name" "")"
  [[ "$?" -eq 0 ]] || return 1

  new_dir="$parent_dir/$new_name"

  if [[ -d "$new_dir" ]]; then
    printf 'Error: directory %s already exists\n' "$new_name" >&2
    return 1
  fi

  target_dir=""
  if [[ "$is_id" -eq 1 ]]; then
    target_dir="$(get_dir "" "$old_target" "" "$parent_dir")"
  else
    target_dir="$(get_dir "" "" "$old_target" "$parent_dir")"
  fi

  [[ "$?" -eq 0 ]] || return 1

  mv "$target_dir" "$new_dir"
}
