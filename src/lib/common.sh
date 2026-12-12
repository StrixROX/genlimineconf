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
  else
    printf 'Linux\n'
  fi
}


default_os_pretty_name() {
  if [[ -r /etc/os-release ]]; then
    sed -n 's/^PRETTY_NAME=["'\'']\?\([^"'\'']*\)["'\'']\?$/\1/p' /etc/os-release | head -n1
  else
    printf 'Linux\n'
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

trim_whitespaces() {
  local str="$1"
  local trimmed=""

  local prev_extglob="$(shopt -p extglob)"

  shopt -s extglob
  trimmed="${str##+([[:space:]])}"
  trimmed="${trimmed%%+([[:space:]])}"

  [[ "$prev_extglob" == *" -s "* ]] && shopt -s extglob || shopt -u extglob

  [[ -n "$trimmed" ]] || return 1

  printf '%s\n' "$trimmed"
}

get_dir() {
  local kernel="${1:-0}"
  local dir_id="$2"
  local dir_name="$3"
  local parent_dir="${4:-$ENTRIES_DIR}"

  local target_dir="$ENTRIES_DIR"

  if [[ "$kernel" -eq 1 ]]; then
    local kernel_marker
    kernel_marker="$(find "$ENTRIES_DIR" -type f -name ".kernel" -print -quit)"

    [[ -n "$kernel_marker" ]] || {
      printf 'Error: KERNEL_DIR not found\n' >&2
      return 1
    }

    target_dir="$(dirname -- "$kernel_marker")"
  elif [[ -n "$dir_id" ]]; then
    target_dir="$(find "$parent_dir" -type d -name "${dir_id}#*" -print -quit)"

    [[ -n "$target_dir" ]] || {
      printf 'Error: directory ID "%s" not found\n' "$dir_id" >&2
      return 1
    }
  elif [[ -n "$dir_name" ]]; then
    target_dir="$(find "$parent_dir" -maxdepth 1 -type d -name "*#${dir_name}" -print)"

    [[ -n "$target_dir" ]] || {
      printf 'Error: directory "%s" not found\n' "$dir_name" >&2
      return 1
    }

    local n_matches
    n_matches="$(printf '%s\n' "$target_dir" | wc -l)"
    if [[ "$n_matches" -gt 1 ]]; then
      printf 'Error: multiple directories exist with name %s. Please use -i flag instead\n' "$dir_name" >&2
      return 1
    fi
  fi

  printf '%s\n' "$target_dir"
}

get_entry() {
  local entry_id="$1"
  local entry_name="$2"
  local parent_dir="${3:-$ENTRIES_DIR}"

  local target_entry=""

  if [[ -n "$entry_id" ]]; then
    target_entry="$(find "$parent_dir" -type f -name "${entry_id}#*" -print -quit)"

    [[ -n "$target_entry" ]] || {
      printf 'Error: entry ID %s not found\n' "$entry_id" >&2
      return 1
    }

  elif [[ -n "$entry_name" ]]; then
    target_entry="$(find "$parent_dir" -maxdepth 1 -type f -name "*#${entry_name}" -print)"

    [[ -n "$target_entry" ]] || {
      printf 'Error: entry "%s" not found\n' "$entry_name" >&2
      return 1
    }

    local n_matches
    n_matches="$(printf '%s\n' "$target_entry" | wc -l)"
    if [[ "$n_matches" -gt 1 ]]; then
      printf 'Error: multiple entries exist with name %s. Please use -i flag instead\n' "$entry_name" >&2
      return 1
    fi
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

get_name() {
  local target="$1"

  [[ -e "$target" ]] || {
    printf 'Error: unable to get name. %s does not exist\n' "$target" >&2
    return 1
  }

  local base_name
  local name

  base_name="$(basename -- "$target")"
  name="${base_name#*\#}"

  if [[ "$base_name" = "$name" ]]; then
    printf 'Error: unable to get name for %s\n' "$base_name" >&2
    return 1
  fi

  printf '%s\n' "$name"
}

get_id() {
  local target="$1"

  [[ -e "$target" ]] || {
    printf 'Error: unable to get id. %s does not exist\n' "$target" >&2
    return 1
  }

  local base_name
  local id

  base_name="$(basename -- "$target")"
  id="${base_name%%#*}"

  if [[ "$base_name" = "$id" ]]; then
    printf 'Error: unable to get id for %s\n' "$base_name" >&2
    return 1
  fi

  printf '%d\n' "$id"
}

get_limine_conf_path() {
  local filename='limine.conf'

  local universal_paths=(
    '/boot/limine'
    '/boot'
    '/limine'
    '/'
  )

  local efi_paths=(
    '/boot/efi/EFI/BOOT'
    '/boot/efi/EFI/limine'
    '/boot/EFI/BOOT'
    '/boot/EFI/limine'
    '/efi/EFI/BOOT'
    '/efi/EFI/limine'
    '/EFI/BOOT'
    '/EFI/limine'
  )

  local search_paths=("${universal_paths[@]}" "${efi_paths[@]}")
  local limine_conf=""

  local path
  for path in "${search_paths[@]}"; do
    local file="$path/$filename"
    if [[ -e "$file" ]]; then
      limine_conf="$file"
      break
    fi
  done

  if [[ -z "$limine_conf" ]]; then
    printf 'Error: unable to find limine.conf. Create an empty limine.conf as per your system configuration before trying again\n' >&2
    return 1
  fi

  printf '%s\n' "$limine_conf"
}
