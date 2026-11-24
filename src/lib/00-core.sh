#!/usr/bin/env bash

get_limine_conf_path() {
  #
  # Finds "limine.conf" and returns the path
  # of parent dir
  #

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

  local search_paths=("${efi_paths[@]}" "${universal_paths[@]}")

  local path
  for path in "${search_paths[@]}"; do
    if [ -f "$path/$filename" ]; then
      echo "$path"
      return 0
    fi
  done

  >&2 echo "Error: Not found: limine.conf"
  return 1
}

get_root_part_uuid() {
  #
  # Get UUID of root partition, "/"
  #

  local root_part_uuid="$(findmnt -n -o UUID / 2>/dev/null)"

  if [ -z "$root_part_uuid" ]; then
    root_part_uuid="$(cat /etc/fstab | grep -i "\s/\s" | awk '{ for (i=1; i<=NF; i++) if ($i ~ /^UUID=/) { sub(/^UUID=/, "", $i); print $i } }')"
  fi

  echo "$root_part_uuid"
}

