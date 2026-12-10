#!/usr/bin/env bash
set -euo pipefail

usage_main() {
  cat <<'EOF'
Usage: genlimineconf SUBCOMMAND [OPTIONS] [ARGS...]

Subcommands:
  update        Update Limine configuration
  add-dir       Add a new directory
  remove-dir    Remove a directory
  list-dir      List directories and entries
  rename-dir    Rename a directory
  add-entry     Add a new entry
  remove-entry  Remove an entry
  show-entry    Show an entry
  rename-entry  Rename an entry
  show-options  Show Limine global options

Run 'genlimineconf SUBCOMMAND -h' for subcommand help.
EOF
}

usage_update() {
  cat <<'EOF'
Usage: genlimineconf update [OPTIONS]

Regenerate the Limine configuration from stored entries and config.

OPTIONS:
  -h        Print this help message and exit
  -n        Dry run; print intended changes without writing files
EOF
}

usage_add_dir() {
  cat <<'EOF'
Usage: genlimineconf add-dir [OPTIONS] [DIR_NAME]

Add a new directory. If neither -P nor -p is passed, directory is added at root level.

OPTIONS:
  -h        Print this help message and exit
  -k        Mark directory as KERNEL_DIR
  -P ID     Parent directory ID (cannot be used with -p)
  -p NAME   Root-level parent directory name (cannot be used with -P)
EOF
}

usage_remove_dir() {
  cat <<'EOF'
Usage: genlimineconf remove-dir [OPTIONS] [DIR_NAME]

Remove a directory by name or ID (-i).

OPTIONS:
  -h        Print this help message and exit
  -i        Treat target argument as integer directory ID
  -P ID     Parent directory ID (cannot be used with -p)
  -p NAME   Root-level parent directory name (cannot be used with -P)
EOF
}

usage_list_dir() {
  cat <<'EOF'
Usage: genlimineconf list-dir [OPTIONS] [DIR_NAME]

List directories and entries at root or under a target directory.

OPTIONS:
  -h        Print this help message and exit
  -i        Treat target argument as integer directory ID
EOF
}

usage_rename_dir() {
  cat <<'EOF'
Usage: genlimineconf rename-dir [OPTIONS] [OLD_NAME] NEW_NAME

Rename an existing directory.

OPTIONS:
  -h        Print this help message and exit
  -i        Treat first argument as integer directory ID
  -P ID     Parent directory ID (cannot be used with -p)
  -p NAME   Root-level parent directory name (cannot be used with -P)
EOF
}

usage_add_entry() {
  cat <<'EOF'
Usage: genlimineconf add-entry [OPTIONS] ENTRY_NAME ENTRY_DATA

Add a new entry with raw ENTRY_DATA lines.

OPTIONS:
  -h        Print this help message and exit
  -k        Use KERNEL_DIR as parent (cannot be used with -P or -p)
  -P ID     Parent directory ID (cannot be used with -p or -k)
  -p NAME   Root-level parent directory name (cannot be used with -P or -k)
  -t NUM    Set update timestamp (integer seconds)
EOF
}

usage_remove_entry() {
  cat <<'EOF'
Usage: genlimineconf remove-entry [OPTIONS] [ENTRY_NAME]

Remove an entry by name or ID (-i).

OPTIONS:
  -h        Print this help message and exit
  -i        Treat target argument as integer entry ID
  -P ID     Parent directory ID (cannot be used with -p)
  -p NAME   Root-level parent directory name (cannot be used with -P)
  -t NUM    Set update timestamp (integer seconds)
EOF
}

usage_show_entry() {
  cat <<'EOF'
Usage: genlimineconf show-entry [OPTIONS] [ENTRY_NAME]

Show an entry by name or ID (-i).

OPTIONS:
  -h        Print this help message and exit
  -i        Treat target argument as integer entry ID
  -P ID     Parent directory ID (cannot be used with -p)
  -p NAME   Root-level parent directory name (cannot be used with -P)
EOF
}

usage_rename_entry() {
  cat <<'EOF'
Usage: genlimineconf rename-entry [OPTIONS] [OLD_NAME] NEW_NAME

Rename an existing entry.

OPTIONS:
  -h        Print this help message and exit
  -i        Treat first argument as integer entry ID
  -P ID     Parent directory ID (cannot be used with -p)
  -p NAME   Root-level parent directory name (cannot be used with -P)
  -t NUM    Set update timestamp (integer seconds)
EOF
}

usage_show_options() {
  cat <<'EOF'
Usage: genlimineconf show-options [OPTIONS]

Show Limine configuration options.

OPTIONS:
  -h        Print this help message and exit
EOF
}
