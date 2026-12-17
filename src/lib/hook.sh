#!/usr/bin/env bash

PRE_HOOKS_DIR="${PRE_HOOKS_DIR:-@PRE_HOOKS_DIR@}"
POST_HOOKS_DIR="${POST_HOOKS_DIR:-@POST_HOOKS_DIR@}"

run_hooks() {
  local type="$1"
  local dir="$2"

  if [[ ! -d "$dir" ]]; then
    return 0
  fi

  local old_nullglob
  old_nullglob=$(shopt -p nullglob)
  shopt -s nullglob

  local scripts
  LC_ALL=C scripts=("$dir"/*)

  [[ "$old_nullglob" == *" -s "* ]] && shopt -s nullglob || shopt -u nullglob

  local script
  local status=0
  local exit_code=0
  for script in "${scripts[@]}"; do
    if [[ -f "$script" && -x "$script" ]]; then
      printf '[genlimineconf/%s] Running %s\n' "$type" "$script" >&2

      exit_code=0
      "$script" || exit_code=$?
      if [[ "$exit_code" -ne 0 ]]; then
        printf 'Error: hook failed with exit code %d: %s\n' "$exit_code" "$script" >&2
        status=1
      fi
    fi
  done

  return "$status"
}

hook_pre_update() {
  run_hooks "pre-update" "$PRE_HOOKS_DIR"
}

hook_post_update() {
  run_hooks "post-update" "$POST_HOOKS_DIR"
}
