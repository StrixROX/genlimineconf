#!/usr/bin/env bash
#
# Kernel post-install hook for genlimineconf.
#
# Arguments passed to this script: $1 pkgname, $2 version.
#
PKGNAME="$1"
VERSION="$2"

genlimineconf="@BIN_DIR@/genlimineconf"
template="@TEMPLATE_DIR@/kernel-hook-entry.in"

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

parse_template() {
  sed -e "s|@PKGNAME@|${PKGNAME}|g" \
      -e "s|@VERSION@|${VERSION}|g" "$template"
}

entry_name="$(default_os_name) ${VERSION}"
entry_data="$(parse_template)"

${genlimineconf} add-entry -k "${entry_name}" "${entry_data}"
