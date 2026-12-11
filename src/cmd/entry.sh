#!/usr/bin/env bash
set -euo pipefail

add_entry() {
  local is_kernel="$1"
  local parent_id="$2"
  local parent_name="$3"
  local t_updated="$4"
  local entry_name="$5"
  local entry_data="$6"

  [[ -n "$DEBUG" ]] && {
    printf '[cmd::add_entry]\n  is_kernel_dir: %d\n  parent_id: %s\n  parent_name: %s\n  t_updated: %s\n  name: "%s"\n  data:\n%s\n' \
      "$is_kernel" "${parent_id:-<none>}" "${parent_name:-<none>}" "${t_updated:-<none>}" "$entry_name" "$entry_data"
  }

  local parent_dir
  local new_entry
  local new_id

  parent_dir="$(get_dir "$is_kernel" "$parent_id" "$parent_name" "")"
  [[ "$?" -eq 0 ]] || return 1

  if get_entry "" "$entry_name" "$parent_dir" 1>/dev/null 2>&1; then
    printf 'Error: entry %s already exists' "$entry_name" >&2
    return 1
  fi

  new_id="$(get_new_id)"
  new_entry="${parent_dir}/${new_id}#${entry_name}"

  touch -- "$new_entry"
  printf '%s' "$entry_data" > "$new_entry"

  update_max_id "$new_id"
}

remove_entry() {
  local is_id="$1"
  local is_kernel="$2"
  local parent_id="$3"
  local parent_name="$4"
  local t_updated="$5"
  local target="$6"

  [[ -n "$DEBUG" ]] && {
    printf '[cmd::remove_entry]\n  is_id: %d\n  is_kernel_dir: %d\n  parent_id: %s\n  parent_name: %s\n  t_updated: %s\n  target: "%s"\n' \
      "$is_id" "$is_kernel" "${parent_id:-<none>}" "${parent_name:-<none>}" "${t_updated:-<none>}" "$target"
  }

  local parent_dir
  local target_entry

  parent_dir="$(get_dir "$is_kernel" "$parent_id" "$parent_name" "")"
  [[ "$?" -eq 0 ]] || return 1

  if [[ "$is_id" -eq 1 ]]; then
    target_entry="$(get_entry "$target" "" "$parent_dir")"
  else
    target_entry="$(get_entry "" "$target" "$parent_dir")"
  fi
  [[ "$?" -eq 0 ]] || return 1

  rm -f "$target_entry"
}

show_entry() {
  local is_id="$1"
  local is_kernel="$2"
  local parent_id="$3"
  local parent_name="$4"
  local target="$5"

  [[ -n "$DEBUG" ]] && {
    printf '[cmd::show_entry]\n  is_id: %d\n  is_kernel_dir: %d\n  parent_id: %s\n  parent_name: %s\n  target: "%s"\n' \
      "$is_id" "$is_kernel" "${parent_id:-<none>}" "${parent_name:-<none>}" "$target"
  }

  local parent_dir
  local target_entry

  parent_dir="$(get_dir "$is_kernel" "$parent_id" "$parent_name" "")"
  [[ "$?" -eq 0 ]] || return 1

  if [[ "$is_id" -eq 1 ]]; then
    target_entry="$(get_entry "$target" "" "$parent_dir")"
  else
    target_entry="$(get_entry "" "$target" "$parent_dir")"
  fi

  [[ "$?" -eq 0 ]] || return 1

  local base_name
  local entry_id
  local entry_name
  local parent_id

  base_name="$(basename -- "$target_entry")"
  entry_id="$(get_id "$target_entry" || true)"
  entry_name="${base_name#*\#}"
  parent_id="$(get_id "$(dirname -- "$target_entry")" || true)"
  printf '%s [id: %s] [parent_id: %s]\n\n' "$entry_name" "${entry_id:-?}" "${parent_id:-?}"

  cat -- "$target_entry"
}

rename_entry() {
  local is_id="$1"
  local is_kernel="$2"
  local parent_id="$3"
  local parent_name="$4"
  local t_updated="$5"
  local old_target="$6"
  local new_name="$7"

  [[ -n "$DEBUG" ]] && {
    printf '[cmd::rename_entry]\n  is_id: %d\n  is_kernel_dir: %d\n  parent_id: %s\n  parent_name: %s\n  t_updated: %s\n  old: "%s"\n  new: "%s"\n' \
      "$is_id" "$is_kernel" "${parent_id:-<none>}" "${parent_name:-<none>}" "${t_updated:-<none>}" "$old_target" "$new_name"
  }

  local parent_dir
  local target_entry
  local new_entry

  parent_dir="$(get_dir "$is_kernel" "$parent_id" "$parent_name" "")"
  [[ "$?" -eq 0 ]] || return 1

  if [[ "$is_id" -eq 1 ]]; then
    target_entry="$(get_entry "$old_target" "" "$parent_dir")"
  else
    target_entry="$(get_entry "" "$old_target" "$parent_dir")"
  fi
  [[ "$?" -eq 0 ]] || return 1

  new_entry="${target_entry%#*}#${new_name}"

  if [[ -f "$new_entry" ]]; then
    printf 'Error: entry %s already exists' "$new_name"
    return 1
  fi

  mv "$target_entry" "$new_entry"
}
