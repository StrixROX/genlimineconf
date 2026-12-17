#!/usr/bin/env bash
set -euo pipefail

add_entry() {
  local is_kernel="$1"
  local parent_id="$2"
  local parent_name="$3"
  #local t_updated="$4"
  local entry_name="$5"
  local entry_data="$6"

  [[ -n "$DEBUG" ]] && {
    printf '[cmd::add_entry]\n  is_kernel_dir: %d\n  parent_id: %s\n  parent_name: %s\n  t_updated: %s\n  name: "%s"\n  data:\n%s\n' \
      "$is_kernel" "${parent_id:-<none>}" "${parent_name:-<none>}" "${t_updated:-<none>}" "$entry_name" "$entry_data"
  }

  local parent_dir
  local new_entry
  local new_id

  parent_dir="$(get_dir "$is_kernel" "$parent_id" "$parent_name" "")" || return 1

  new_id="$(get_new_id)"
  new_entry="${parent_dir}/${new_id}#${entry_name}"
  if [[ -e "$new_entry" ]]; then
    printf 'Error: entry %s with ID %d already exists\n' "$entry_name" "$new_id" >&2
    return 1
  fi

  local entry_data_clean
  entry_data_clean="$(trim_whitespaces "$entry_data")"

  if [[ -z "$entry_data_clean" ]]; then
    printf 'Error: entry data is empty or contains only whitespaces\n' >&2
    return 1
  fi

  touch -- "$new_entry"
  printf '%s' "$entry_data_clean" > "$new_entry"

  update_max_id "$new_id"
}

remove_entry() {
  local is_id="$1"
  local is_kernel="$2"
  local parent_id="$3"
  local parent_name="$4"
  #local t_updated="$5"
  local target="$6"

  [[ -n "$DEBUG" ]] && {
    printf '[cmd::remove_entry]\n  is_id: %d\n  is_kernel_dir: %d\n  parent_id: %s\n  parent_name: %s\n  t_updated: %s\n  target: "%s"\n' \
      "$is_id" "$is_kernel" "${parent_id:-<none>}" "${parent_name:-<none>}" "${t_updated:-<none>}" "$target"
  }

  local parent_dir
  local target_entry

  parent_dir="$(get_dir "$is_kernel" "$parent_id" "$parent_name" "")" || return 1

  if [[ "$is_id" -eq 1 ]]; then
    target_entry="$(get_entry "$target" "" "$parent_dir")" || return 1
  else
    target_entry="$(get_entry "" "$target" "$parent_dir")" || return 1
  fi

  rm -f -- "$target_entry"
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

  parent_dir="$(get_dir "$is_kernel" "$parent_id" "$parent_name" "")" || return 1

  if [[ "$is_id" -eq 1 ]]; then
    target_entry="$(get_entry "$target" "" "$parent_dir")" || return 1
  else
    target_entry="$(get_entry "" "$target" "$parent_dir")" || return 1
  fi

  local entry_name
  local entry_id
  local parent_id
  local entry_data

  entry_name="$(get_name "$target_entry" 2>/dev/null || true)"
  entry_id="$(get_id "$target_entry" 2>/dev/null || true)"
  parent_id="$(get_id "$(dirname -- "$target_entry")" 2>/dev/null || true)"
  entry_data="$(cat -- "$target_entry" 2>/dev/null || true)"

  printf '# name: %s\n# id: %s\n# parent_id: %s\n# entry_data:\n\n%s\n' \
    "${entry_name:-?}" "${entry_id:-?}" "${parent_id:-?}" "${entry_data:-?}"
}

rename_entry() {
  local is_id="$1"
  local is_kernel="$2"
  local parent_id="$3"
  local parent_name="$4"
  #local t_updated="$5"
  local old_target="$6"
  local new_name="$7"

  [[ -n "$DEBUG" ]] && {
    printf '[cmd::rename_entry]\n  is_id: %d\n  is_kernel_dir: %d\n  parent_id: %s\n  parent_name: %s\n  t_updated: %s\n  old: "%s"\n  new: "%s"\n' \
      "$is_id" "$is_kernel" "${parent_id:-<none>}" "${parent_name:-<none>}" "${t_updated:-<none>}" "$old_target" "$new_name"
  }

  local parent_dir
  local target_entry
  local target_entry_id
  local target_entry_name
  local new_entry

  parent_dir="$(get_dir "$is_kernel" "$parent_id" "$parent_name" "")" || return 1

  if [[ "$is_id" -eq 1 ]]; then
    target_entry="$(get_entry "$old_target" "" "$parent_dir")" || return 1
  else
    target_entry="$(get_entry "" "$old_target" "$parent_dir")" || return 1
  fi

  target_entry_id="$(get_id "$target_dir")" || return 1
  target_entry_name="$(get_name "$target_dir")" || return 1

  new_entry="${parent_dir}/${target_entry_id}#${new_name}"
  if [[ -e "$new_entry" ]]; then
    printf 'Error: entry %s with ID %d already exists\n' "$target_entry_id" "$target_entry_name" >&2
    return 1
  fi

  mv -- "$target_entry" "$new_entry"
}

modify_entry_data() {
  local is_id="$1"
  local is_kernel="$2"
  local parent_id="$3"
  local parent_name="$4"
  local target="$5"
  local new_data="$6"

  [[ -n "${DEBUG:-}" ]] && {
    printf '[cmd::modify_entry_data]\n  is_id: %d\n  is_kernel_dir: %d\n  parent_id: %s\n  parent_name: %s\n  target: "%s"\n  new_data:\n%s\n' \
      "$is_id" "$is_kernel" "${parent_id:-<none>}" "${parent_name:-<none>}" "$target" "$new_data"
  }

  local parent_dir
  local target_entry

  parent_dir="$(get_dir "$is_kernel" "$parent_id" "$parent_name" "")" || return 1

  if [[ "$is_id" -eq 1 ]]; then
    target_entry="$(get_entry "$target" "" "$parent_dir")" || return 1
  else
    target_entry="$(get_entry "" "$target" "$parent_dir")" || return 1
  fi

  local new_data_clean
  new_data_clean="$(trim_whitespaces "$new_data")"

  if [[ -z "$new_data_clean" ]]; then
    printf 'Error: new data is empty or contains only whitespaces\n' >&2
    return 1
  fi

  printf '%s' "$new_data_clean" > "$target_entry"
}
