#!/usr/bin/env bash
set -euo pipefail

add_entry() {
  local is_kernel="$1"
  local parent_id="$2"
  local parent_name="$3"
  local t_updated="$4"
  local entry_name="$5"
  local entry_data="$6"

  printf '[App::add_entry]\n  is_kernel_dir: %d\n  parent_id: %s\n  parent_name: %s\n  t_updated: %s\n  name: "%s"\n  data:\n%s\n' \
    "$is_kernel" "${parent_id:-<none>}" "${parent_name:-<none>}" "${t_updated:-<none>}" "$entry_name" "$entry_data"
}

remove_entry() {
  local is_id="$1"
  local is_kernel="$2"
  local parent_id="$3"
  local parent_name="$4"
  local t_updated="$5"
  local target="$6"

  printf '[App::remove_entry]\n  is_id: %d\n  is_kernel_dir: %d\n  parent_id: %s\n  parent_name: %s\n  t_updated: %s\n  target: "%s"\n' \
    "$is_id" "$is_kernel" "${parent_id:-<none>}" "${parent_name:-<none>}" "${t_updated:-<none>}" "$target"
}

show_entry() {
  local is_id="$1"
  local is_kernel="$2"
  local parent_id="$3"
  local parent_name="$4"
  local target="$5"

  printf '[App::show_entry]\n  is_id: %d\n  is_kernel_dir: %d\n  parent_id: %s\n  parent_name: %s\n  target: "%s"\n' \
    "$is_id" "$is_kernel" "${parent_id:-<none>}" "${parent_name:-<none>}" "$target"
}

rename_entry() {
  local is_id="$1"
  local is_kernel="$2"
  local parent_id="$3"
  local parent_name="$4"
  local t_updated="$5"
  local old_target="$6"
  local new_name="$7"

  printf '[App::rename_entry]\n  is_id: %d\n  is_kernel_dir: %d\n  parent_id: %s\n  parent_name: %s\n  t_updated: %s\n  old: "%s"\n  new: "%s"\n' \
    "$is_id" "$is_kernel" "${parent_id:-<none>}" "${parent_name:-<none>}" "${t_updated:-<none>}" "$old_target" "$new_name"
}
