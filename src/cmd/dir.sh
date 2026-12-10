#!/usr/bin/env bash
set -euo pipefail

add_dir() {
  local is_kernel="$1"
  local parent_id="$2"
  local parent_name="$3"
  local dir_name="$4"

  printf '[App::add_dir]\n  is_kernel_dir: %d\n  parent_id: %s\n  parent_name: %s\n  name: "%s"\n' \
    "$is_kernel" "${parent_id:-<none>}" "${parent_name:-<none>}" "$dir_name"
}

remove_dir() {
  local is_id="$1"
  local parent_id="$2"
  local parent_name="$3"
  local target="$4"

  printf '[App::remove_dir]\n  is_id: %d\n  parent_id: %s\n  parent_name: %s\n  target: "%s"\n' \
    "$is_id" "${parent_id:-<none>}" "${parent_name:-<none>}" "$target"
}

list_dir() {
  local is_id="$1"
  local parent_id="$2"
  local parent_name="$3"
  local target="$4"

  printf '[App::list_dir]\n  is_id: %d\n  parent_id: %s\n  parent_name: %s\n  target: "%s"\n' \
    "$is_id" "${parent_id:-<none>}" "${parent_name:-<none>}" "$target"
}

rename_dir() {
  local is_id="$1"
  local parent_id="$2"
  local parent_name="$3"
  local old_target="$4"
  local new_name="$5"

  printf '[App::rename_dir]\n  is_id: %d\n  parent_id: %s\n  parent_name: %s\n  old: "%s"\n  new: "%s"\n' \
    "$is_id" "${parent_id:-<none>}" "${parent_name:-<none>}" "$old_target" "$new_name"
}
