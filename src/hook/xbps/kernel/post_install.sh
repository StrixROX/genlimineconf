#!/usr/bin/env bash
#
# Kernel post-install hook for genlimineconf.
#
# Arguments passed to this script: $1 pkgname, $2 version.
#
PKGNAME="$1"
VERSION="$2"

genlimineconf="@BIN_DIR@/genlimineconf"
template="@TEMPLATE_DIR@/kernel-entry.in"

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
  if [[ ! -f "$template" ]]; then
    printf 'Error: unable to generate kernel entry. Kernel entry template %s not found. Create it and try again\n' >&2
    return 1
  fi

  sed -e "s|@VERSION@|${VERSION}|g" "$template"
}

entry_name="$(default_os_name) ${VERSION}" || exit 1
entry_data="$(parse_template)" || exit 1

if ! ${genlimineconf} show-entry -k "${entry_name}" 1>/dev/null 2>&1; then
  ${genlimineconf} add-entry -k "${entry_name}" "${entry_data}"
else
  ${genlimineconf} update-entry -k "${entry_name}" "${entry_data}"
fi

