#!/usr/bin/env bash
#
# Kernel post-remove hook for genlimineconf.
#
# Arguments passed to this script: $1 pkgname, $2 version.
#
PKGNAME="$1"
VERSION="$2"

genlimineconf="@BIN_DIR@/genlimineconf"

if [ ! -x "$genlimineconf" ]; then
  exit 0
fi

default_os_name() {
  if [[ -r /etc/os-release ]]; then
    sed -n 's/^NAME=["'\'']\?\([^"'\'']*\)["'\'']\?$/\1/p' /etc/os-release | head -n1
  else
    printf 'Linux\n'
  fi
}

entry_name="$(default_os_name) ${VERSION}" || exit 1

${genlimineconf} remove-entry -k "${entry_name}"
