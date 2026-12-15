#!/usr/bin/env bash

#
# Snapper plugins documentation: http://snapper.io/manpages/snapper.html#plugins
#

set -euo pipefail

###
#
# User-defined variables
#
###

DIR_NAME="Snapshots" # name of snapshots directory in genlimineconf
ENTRY_TEMPLATE="@TEMPLATE_DIR@/snapshot-entry.in" # template for entry data. See parse_template() and get_entry_data() below

###

ACTION="${1:-}"
SUBVOLUME="${2:-}"
SNAP_ID="${4:-}"

[[ -x "@BIN_DIR@/genlimineconf" ]] || exit 0

# Only act on the root subvolume
[[ "$SUBVOLUME" == "/" ]] || exit 0

log_info() {
  local msg="$1"
  printf 'Info: %s\n' "$msg"
  logger -t "genlimineconf-snapper-plugin" -p info "$msg"
}

log_err() {
  local msg="$1"
  printf 'Error: %s\n' "$msg" >&2
  logger -t "genlimineconf-snapper-plugin" -p err "$msg"
}

log_dbg() {
  local msg="$1"
  printf 'Debug: %s\n' "$msg" >&2
  logger -t "genlimineconf-snapper-plugin" -p debug "$msg"
}

parse_template() {
  local template="$ENTRY_TEMPLATE"
  local version="$1"

  if [[ ! -f "$template" ]]; then
    printf 'Error: snapshot entry template %s not found. Create it and try again\n' >&2
    return 1
  fi

  local out
  out="$(sed -e "s|@VERSION@|${version}|g" "$template" 2>&1)"

  [[ "$?" -eq 0 ]] || {
    log_err "parse_template(): failed to parse ${template}: ${out}"
    return 1
  }

  printf '%s\n' "$out"

  log_dbg "parse_template(): parsed: $template"
}

# Extract <field> text from snapshot metadata xml
get_metadata() {
  local xml="/.snapshots/$SNAP_ID/info.xml"
  local field="$1"

  if [[ ! -r "$xml" ]]; then
    log_err "get_metadata(): Unable to read metadata file for snapshot #$SNAP_ID. Skipping."
    return 1
  fi

  # return the value
  local value
  value=$(sed -n 's:.*<'"$field"'>\(.*\)</'"$field"'>.*:\1:p' "$xml" | head -n1)

  log_dbg "get_metadata(): Read snapshot #$SNAP_ID metadata '$field': '$value'"

  printf '%s\n' "$value"
}

# Configure this function as desired
get_entry_name() {
  local snap_date
  local entry_name

  snap_date="$(get_metadata 'date')" || return 1
  entry_name="$SNAP_ID | $snap_date"

  log_dbg "get_entry_name(): Generated entry_name: '$entry_name'"

  printf '%s\n' "$entry_name"
} # The entry name must be idempotent

# Configure this function as desired
get_entry_data() {
  local kernel_version
  local snap_desc
  local parsed_template

  kernel_version="$(uname -r)"
  snap_desc="$(get_metadata 'description')" || return 1
  parsed_template=$(parse_template "$kernel_version") || return 1

  local entry_data
  entry_data="comment: ${snap_desc}"

  local line
  local is_cmdline_added=0
  while IFS= read -r line || [[ -n "$line" ]]; do
    entry_data+=$'\n'
    if [[ "$line" =~ ^cmdline* ]]; then
      # thank you gemini for tolerating me till the end
      # and props to regex101.com
      # i proudly present to thee this abomination
      # which is, in my humble opinion, the greatest
      # piece of regex i have ever written
      #
      # it just puts subvol=./snapshots/${SNAP_ID}/snapshot
      # into the cmdline without touching anything
      # else already there.
      entry_data+="$(printf '%s\n' "$line" | sed -E \
        -e "s|(subvol=)[^,[:space:]]*|\1.snapshots/${SNAP_ID}/snapshot|; t end" \
        -e "s|(rootflags=)([^,[:space:]]+)|\1subvol=.snapshots/${SNAP_ID}/snapshot,\2|; t end" \
        -e "s|(rootflags=)|\1subvol=.snapshots/${SNAP_ID}/snapshot|; t end" \
        -e "s|(^cmdline:)|\1 rootflags=subvol=.snapshots/${SNAP_ID}/snapshot|; t end" \
        -e ":end"
      )"
      is_cmdline_added=1
    else
      entry_data+="$line"
    fi

  done < <(printf '%s\n' "$parsed_template")

  if [[ "$is_cmdline_added" -eq 0 ]]; then
    entry_data+=$'\n'
    entry_data+="cmdline: rootflags=subvol=.snapshots/${SNAP_ID}/snapshot"
  fi

  log_dbg "get_entry_data(): Generated entry_data:\n$entry_data"

  printf '%s\n' "$entry_data"
}

case "$ACTION" in
  create-snapshot-post|modify-snapshot-post)
    entry_name="$(get_entry_name)" || return 1
    entry_data="$(get_entry_data)" || return 1

    if ! genlimineconf list-dir $DIR_NAME 1>/dev/null 2>&1; then
      genlimineconf add-dir "$DIR_NAME"
    fi

    genlimineconf add-entry -p "$DIR_NAME" "$entry_name" "$entry_data"
    ;;
  delete-snapshot-post)
    entry_name="$(
      genlimineconf list-dir "$DIR_NAME" \
        | sed -nE "s/^[0-9]+:[[:space:]]*(${SNAP_ID}[[:space:]]*\|.*$)/\1/p"
    )"

    if [[ -n "$entry_name" ]]; then
      genlimineconf remove-entry -p "$DIR_NAME" "$entry_name"
    fi
    ;;
  *)
    exit 0
    ;;
esac
