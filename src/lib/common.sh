#!/usr/bin/env bash
set -euo pipefail

LOCK_FILE="${LOCK_FILE:-@LOCK_FILE@}"
ENTRIES_DIR="${ENTRIES_DIR:-@ENTRIES_DIR@}"

is_int() {
  [[ "${1:-}" =~ ^-?[0-9]+$ ]]
}

default_os_name() {
  if [[ -r /etc/os-release ]]; then
    sed -n 's/^NAME=["'\'']\?\([^"'\'']*\)["'\'']\?$/\1/p' /etc/os-release | head -n1
  fi
}

with_lock() {
  local mode="$1"
  shift
  local dir
  dir="$(dirname "$LOCK_FILE")"
  mkdir -p "$dir"
  (
    exec 9>"$LOCK_FILE"
    flock "$mode" -w 30 9
    "$@"
  )
}

get_dir() {
  local kernel="${1:-0}"
  local dir_id="$2"
  local dir_name="$3"
  local parent_dir="${4:-$ENTRIES_DIR}"

  local target_dir="$ENTRIES_DIR"

  if [[ "$kernel" -eq 1 ]]; then
    local kernel_file
    kernel_file="$(find "$ENTRIES_DIR" -type f -name ".kernel" -print -quit)"

    [[ -n "$kernel_file" ]] || {
      printf 'Error: KERNEL_DIR not found\n' >&2
      return 1
    }

    target_dir="$(dirname "$kernel_file")"
  elif [[ -n "$dir_id" ]]; then
    local id_file
    id_file="$(find "$parent_dir" -type f -name ".id_${dir_id}" -print -quit)"

    [[ -n "$id_file" ]] || {
      printf 'Error: directory ID %s not found\n' "$dir_id" >&2
      return 1
    }

    target_dir="$(dirname "$id_file")"
  elif [[ -n "$dir_name" ]]; then
    target_dir="$parent_dir/$dir_name"

    [[ -d "$target_dir" ]] || {
      printf 'Error: directory "%s" not found\n' "$dir_name" >&2
      return 1
    }
  fi

  printf '%s\n' "$target_dir"
}

get_entry() {
  local entry_id="$2"
  local entry_name="$3"
  local parent_dir="${4:-$ENTRIES_DIR}"

  local target_entry=""

  if [[ -n "$entry_id" ]]; then
    local entry_file
    entry_file="$(grep -rn --include='*' "^# ${id}" "$parent_dir")"

    [[ -f "$entry_file" ]] || {
      printf 'Error: entry ID %s not found\n' "$entry_id" >&2
      return 1
    }

    target_entry="$entry_file"
  elif [[ -n "$entry_name" ]]; then
    target_entry="$parent_dir/$entry_name"

    [[ -f "$target_dir" ]] || {
      printf 'Error: entry "%s" not found\n' "$entry_name" >&2
      return 1
    }
  fi

  printf '%s\n' "$target_entry"
}

get_new_id() {
  local max_id_file="$ENTRIES_DIR/.max_id"

  if [[ -f "$max_id_file" ]]; then
    local max_id
    local new_id

    max_id="$(cat "$max_id_file")"
    new_id="$((max_id + 1))"

    printf '%d\n' "$new_id"
  else
    printf '0' > "$max_id_file"
    printf '0'
  fi
}

update_max_id() {
  local max_id_file="$ENTRIES_DIR/.max_id"
  local new_id="$1"
  printf '%d' "$new_id" > "$max_id_file"
}

get_id() {
  local target="$1"

  local is_dir="0"

  if [[ -d "$target" ]]; then
    is_dir="1"
  fi

  local target_id=""
  if [[ "$is_dir" -eq 1 ]]; then
    local id_file
    id_file="$(find "$target" -type f -name ".id_*" -print -quit)"

    if [[ -n "$id_file" ]]; then
      local id_file_name
      id_file_name="$(basename $id_file)"

      target_id="${id_file_name#.id_}"
    fi
  else
    if [[ -f "$target" ]]; then
      { IFS= read -r _ target_id _; } < "$target"
    fi
  fi

  printf '%d\n' "$target_id"
}

clean_delete_history() {
  local delete_history="$ENTRIES_DIR/.delete_history"

  # TODO: complete
}

record_entry_delete() {
  local delete_history="$ENTRIES_DIR/.delete_history"
  local entry_id="$1"
  local t_updated="$2"

  printf '%d %d\n' "$entry_id" "$t_updated" >> "$delete_history"

  clean_delete_history
}

keep_entry_deleted() {
  local delete_history="$ENTRIES_DIR/.delete_history"
  local entry_id="$1"
  local t_updated="$2"

  local timestamp
  timestamp="$(awk -v id="$entry_id" '$1 == id && $2 != "" { print $2; exit }' "$delete_history")"

  if [[ -n "$timestamp" ]] && [[ "$timestamp" -gt "$t_updated" ]]; then
    return 0
  fi

  return 1
}
