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

hash_file_b2sum() {
  local local_file="$1"

  if [[ ! -f "$local_file" || ! -r "$local_file" ]]; then
    printf 'Error: file missing or unreadable for b2sum: %s\n' "$local_file" >&2
    return 1
  fi

  local digest _
  read -r digest _ < <(b2sum -- "$local_file")
  if [[ -z "$digest" ]]; then
    printf 'Error: failed to compute b2sum for: %s\n' "$local_file" >&2
    return 1
  fi

  printf '%s\n' "$digest"
}

resolve_limine_path() {
  local limine_path="$1"
  limine_path="$(trim_whitespaces "$limine_path" | sed -E 's|#[a-z0-9]{128}$||')"

  local limine_path_regex='^([a-z]+)\(([^)]*)\):/(.*)$'

  local resource arg path
  if [[ "$limine_path" =~ $limine_path_regex ]]; then
    resource="${BASH_REMATCH[1]}"
    arg="${BASH_REMATCH[2]}"
    path="${BASH_REMATCH[3]}"
  else
    printf 'Error: unable parse Limine URI %s\n' "$limine_path" >&2
    return 1
  fi

  local limine_conf
  limine_conf="$(get_limine_conf_path 2>/dev/null || true)"

  local conf_mp="" boot_disk=""
  if [[ -n "$limine_conf" && -e "$limine_conf" ]]; then
    local conf_source
    read -r conf_source conf_mp _ < <(findmnt -nro SOURCE,TARGET --target "$limine_conf" 2>/dev/null || true)
    if [[ -b "$conf_source" ]]; then
      local pkname
      pkname="$(lsblk -nro PKNAME "$conf_source" 2>/dev/null || true)"
      boot_disk="${pkname:+/dev/$pkname}"
      [[ -z "$boot_disk" ]] && boot_disk="$conf_source"
    fi
  fi

  local resource_path="" target_dev=""
  case "$resource" in
    boot)
      if [[ -z "$arg" ]]; then
        resource_path="$conf_mp"
      elif [[ "$arg" =~ ^[0-9]+$ && "$arg" -ge 1 && -b "$boot_disk" ]]; then
        target_dev="$(lsblk -nro TYPE,PATH "$boot_disk" 2>/dev/null | sed -nE 's|^(part)[[:space:]]+(.*)$|\2|p' | sed -n "${arg}p")"
        [[ -n "$target_dev" ]] && resource_path="$(findmnt -rn -S "$target_dev" -o TARGET 2>/dev/null | head -n1)"
      fi
      ;;
    hdd|odd)
      local disk_idx="" part_idx=""

      local arg_regex='^([0-9]+):([0-9]*)$'
      if [[ "$arg" =~ $arg_regex ]]; then
        disk_idx="${BASH_REMATCH[1]}"
        part_idx="${BASH_REMATCH[2]}"
      fi

      if [[ -n "$disk_idx" && "$disk_idx" -ge 1 ]]; then
        local disk_dev
        if [[ "$resource" == "hdd" ]]; then
          disk_dev="$(lsblk -dnro TYPE,PATH 2>/dev/null | sed -nE 's|^(disk)[[:space:]]+(.*)$|\2|p' | sed -n "${disk_idx}p")"
        else
          disk_dev="$(lsblk -dnro TYPE,PATH 2>/dev/null | sed -nE 's|^(rom)[[:space:]]+(.*)$|\2|p' | sed -n "${disk_idx}p")"
        fi

        if [[ -n "$disk_dev" ]]; then
          if [[ -z "$part_idx" || "$part_idx" -eq 0 ]]; then
            target_dev="$disk_dev"
          else
            target_dev="$(lsblk -lnro TYPE,PATH "$disk_dev" 2>/dev/null | sed -nE 's|^(part)[[:space:]]+(.*)$|\2|p' | sed -n "${part_idx}p")"
          fi

          [[ -n "$target_dev" ]] && resource_path="$(findmnt -rn -S "$target_dev" -o TARGET 2>/dev/null | head -n1)"
        fi
      fi
      ;;
    guid|uuid)
      if [[ -e "/dev/disk/by-partuuid/${arg,,}" ]]; then
        target_dev="$(readlink -f "/dev/disk/by-partuuid/${arg,,}")"
        resource_path="$(findmnt -rn -S "$target_dev" -o TARGET 2>/dev/null | head -n1)"
      elif [[ -e "/dev/disk/by-uuid/$arg" ]]; then
        target_dev="$(readlink -f "/dev/disk/by-uuid/$arg")"
        resource_path="$(findmnt -rn -S "$target_dev" -o TARGET 2>/dev/null | head -n1)"
      fi
      ;;
    fslabel)
      if [[ -e "/dev/disk/by-label/$arg" ]]; then
        target_dev="$(readlink -f "/dev/disk/by-label/$arg")"
        resource_path="$(findmnt -rn -S "$target_dev" -o TARGET 2>/dev/null | head -n1)"
      fi
      ;;
    *)
      printf 'Warn: unsupported Limine URI resource "%s" in "%s"\n' "$resource" "$limine_path" >&2
      return 1
      ;;
  esac

  if [[ -z "$resource_path" ]]; then
    printf 'Error: cannot determine resource for URI "%s"\n' "$limine_path" >&2
    return 1
  fi

  local full_path="${resource_path%/}/$path"
  if [[ ! -f "$full_path" ]]; then
    printf 'Error: file not found "%s" for URI "%s"\n' "$full_path" "$limine_path" >&2
    return 1
  fi

  printf '%s\n' "$full_path"
}

inject_b2sum_hashes() {
  local block="$1"
  local out=""

  local line_with_option_regex='^([[:space:]]*)([A-Za-z_]+):([[:space:]]*)(.+)$'
  local hashable_keys_regex='^(path|kernel_path|module_path|dtb_path|wallpaper|font_path)$'

  local line
  while IFS=$'\n' read -r line || [[ -n "$line" ]]; do
    # matches lines in format "[space]key:[space]value"
    if [[ "$line" =~ $line_with_option_regex ]]; then
      local lead="${BASH_REMATCH[1]}"
      local key="${BASH_REMATCH[2]}"
      local sep="${BASH_REMATCH[3]}"
      local val="${BASH_REMATCH[4]}"

      if [[ "$key" =~ $hashable_keys_regex ]]; then
        local limine_path="$val"

        local filepath
        filepath="$(resolve_limine_path "$limine_path")" || {
          printf 'Warn: unable to resolve file path %s. Skipping b2sum hash\n' "$limine_path" >&2
          out+="${line}"$'\n'
          continue
        }

        if [[ ! -f "$filepath" ]]; then
          printf 'Warn: file %s not found. Skipping b2sum hash\n' "$filepath" >&2
          out+="${line}"$'\n'
          continue
        fi

        local digest
        digest="$(b2sum -- "$filepath")" || {
          printf 'Warn: unable to evaluate BLAKE2b hash for %s. Skipping b2sum hash\n' "$filepath" >&2
          out+="${line}"$'\n'
          continue
        }
        digest="${digest%%[[:space:]]*}"

        out+="${lead}${key}:${sep}${limine_path}#${digest}"$'\n'

        continue
      fi
    fi
    out+="${line}"$'\n'
  done <<< "$block"

  # Strip trailing newline added during loop construction if input didn't end with one
  if [[ -n "$block" && "${block: -1}" != $'\n' && "${out: -1}" == $'\n' ]]; then
    out="${out%$'\n'}"
  fi

  printf '%s' "$out"
}
