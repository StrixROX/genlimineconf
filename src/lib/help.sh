#!/usr/bin/env bash
set -euo pipefail

usage_main() {
  cat <<'EOF'
Usage: genlimineconf [OPTIONS] SUBCOMMAND

Configuration manager for limine bootloader

OPTIONS:
  -h        Print this help message and exit

SUBCOMMANDS:
  init              Initialise genlimineconf
  update            Update limine configuration

  add-dir           Add a new directory. If neither -P nor -p is passed, directory is added at root level
  remove-dir        Remove a directory
  list-dir          List directory contents
  rename-dir        Rename a directory
  set-kernel-dir    Mark a directory as KERNEL_DIR

  add-entry         Add an entry. If neither -k, nor -P, nor -p is passed, entry is added at root level
  remove-entry      Remove an entry. If neither -k, nor -P, nor -p is passed, entry is removed from root level
  show-entry        Show entry info and content
  rename-entry      Rename an entry
  update-entry      Update locally assignable options for an entry

  show-options      List global Limine options defined in /etc/genlimineconf/global-options.conf
EOF
}

usage_init() {
  cat <<'EOF'
Usage: genlimineconf init [OPTIONS]

Use to initialise genlimineconf. Creates a default KERNEL_DIR (not created if it already exists), removes any existing entries from it, automatically adds entries for detected kernels, and updates limine.conf

OPTIONS:
  -h        Print this help message and exit
EOF
}

usage_update() {
  cat <<'EOF'
Usage: genlimineconf update [OPTIONS]

Update limine configuration

OPTIONS:
  -h        Print this help message and exit
  -n        Print limine configuration to stdout instead of writing to limine.conf
EOF
}

usage_add_dir() {
  cat <<'EOF'
Usage: genlimineconf add-dir [OPTIONS] [DIR_NAME]

Add a new directory. If neither -P nor -p is passed, directory is added at root level

POSITIONALS:
  DIR_NAME  Name of the directory. Required unless -k is passed, in which case it defaults to PRETTY_NAME in /etc/os-release. Not created if a directory with the same name already exists in the target scope (parent or root)

OPTIONS:
  -h        Print this help message and exit
  -k        Mark directory as KERNEL_DIR. Lets you easily reference the directory in some commands
  -P ID     Parent directory ID under which to add the directory (cannot be used with -p). If not found, directory is not added
  -p NAME   Root-level parent directory name under which to add the directory (cannot be used with -P). If not found, directory is not added
EOF
}

usage_remove_dir() {
  cat <<'EOF'
Usage: genlimineconf remove-dir [OPTIONS] DIR

Remove a directory

POSITIONALS:
  DIR       Directory ID if -i is passed; otherwise directory name (at root level unless -P or -p is passed)

OPTIONS:
  -h        Print this help message and exit
  -P ID     Parent directory ID containing the directory to remove (cannot be used with -p). If not found, directory is not removed
  -p NAME   Root-level parent directory name containing the directory to remove (cannot be used with -P). If not found, directory is not removed
  -i        Treat DIR as directory ID instead of a directory name
EOF
}

usage_list_dir() {
  cat <<'EOF'
Usage: genlimineconf list-dir [OPTIONS] [DIR]

List directory contents. If no arguments are passed, lists the root-level directories

POSITIONALS:
  DIR       Directory ID if -i is passed; otherwise directory name (at root level unless -P or -p is passed). Required, except when running without any options

OPTIONS:
  -h        Print this help message and exit
  -P ID     Parent directory ID containing the directory to list (cannot be used with -p). If not found, contents are not listed
  -p NAME   Root-level parent directory name containing the directory to list (cannot be used with -P). If not found, contents are not listed
  -i        Treat DIR as directory ID instead of a directory name
EOF
}

usage_rename_dir() {
  cat <<'EOF'
Usage: genlimineconf rename-dir [OPTIONS] DIR NEW_NAME

Rename a directory

POSITIONALS:
  DIR       Directory ID if -i is passed; otherwise directory name (at root level unless -P or -p is passed)
  NEW_NAME  New name for the directory

OPTIONS:
  -h        Print this help message and exit
  -P ID     Parent directory ID containing the directory to rename (cannot be used with -p). If not found, directory is not renamed
  -p NAME   Root-level parent directory name containing the directory to rename (cannot be used with -P). If not found, directory is not renamed
  -i        Treat DIR as directory ID instead of a directory name
EOF
}

usage_set_kernel_dir() {
  cat <<'EOF'
Usage: genlimineconf set-kernel-dir [OPTIONS] DIR

Mark a directory as KERNEL_DIR

POSITIONALS:
  DIR       Directory ID if -i is passed; otherwise directory name (at root level unless -P or -p is passed)

OPTIONS:
  -h        Print this help message and exit
  -P ID     Parent directory ID containing the directory (cannot be used with -p). If not found, KERNEL_DIR is not changed
  -p NAME   Root-level parent directory name containing the directory (cannot be used with -P). If not found, KERNEL_DIR is not changed
  -i        Treat DIR as directory ID instead of a directory name
EOF
}

usage_add_entry() {
  cat <<'EOF'
Usage: genlimineconf add-entry [OPTIONS] ENTRY_NAME ENTRY_DATA

Add an entry. If neither -k, nor -P, nor -p is passed, entry is added at root level

POSITIONALS:
  ENTRY_NAME  Name of the entry to add
  ENTRY_DATA  Newline-separated 'key: value' entry options as per Limine CONFIG.md (https://github.com/limine-bootloader/limine/blob/v12.x/CONFIG.md). Not validated by genlimineconf; must follow Limine locally assignable options rules

OPTIONS:
  -h        Print this help message and exit
  -k        Add entry to the directory marked as KERNEL_DIR (cannot be used with -P or -p). If not found, entry is not added
  -P ID     Parent directory ID under which to add the entry (cannot be used with -k or -p). If not found, entry is not added
  -p NAME   Root-level parent directory name under which to add the entry (cannot be used with -k or -P). If not found, entry is not added
EOF
#  -t NUM    Unix epoch timestamp when the hook was invoked. If passed, overwrites or adds only if the entry was last modified with a timestamp less than TIME
}

usage_remove_entry() {
  cat <<'EOF'
Usage: genlimineconf remove-entry [OPTIONS] ENTRY

Remove an entry. If neither -k, nor -P, nor -p is passed, entry is removed from root level

POSITIONALS:
  ENTRY     Entry ID if -i is passed; otherwise entry name (at root level unless -k, -P, or -p is passed)

OPTIONS:
  -h        Print this help message and exit
  -k        Remove entry from the directory marked as KERNEL_DIR (cannot be used with -P or -p). If not found, entry is not removed
  -P ID     Parent directory ID containing the entry to remove (cannot be used with -k or -p). If not found, entry is not removed
  -p NAME   Root-level parent directory name containing the entry to remove (cannot be used with -k or -P). If not found, entry is not removed
  -i        Treat ENTRY as entry ID instead of an entry name
EOF
#  -t NUM    Unix epoch timestamp when the hook was invoked. If passed, removes only if the entry was last modified with a timestamp less than TIME
}

usage_show_entry() {
  cat <<'EOF'
Usage: genlimineconf show-entry [OPTIONS] ENTRY

Show entry info and content

POSITIONALS:
  ENTRY     Entry ID if -i is passed; otherwise entry name (at root level unless -k, -P, or -p is passed)

OPTIONS:
  -h        Print this help message and exit
  -k        List entry details from the directory marked as KERNEL_DIR (cannot be used with -P or -p)
  -P ID     Parent directory ID containing the entry (cannot be used with -k or -p)
  -p NAME   Root-level parent directory name containing the entry (cannot be used with -k or -p)
  -i        Treat ENTRY as entry ID instead of an entry name
EOF
}

usage_rename_entry() {
  cat <<'EOF'
Usage: genlimineconf rename-entry [OPTIONS] ENTRY NEW_NAME

Rename an entry

POSITIONALS:
  ENTRY     Entry ID if -i is passed; otherwise entry name (at root level unless -k, -P, or -p is passed)
  NEW_NAME  New name for the entry

OPTIONS:
  -h        Print this help message and exit
  -k        Look up entry inside the directory marked as KERNEL_DIR (cannot be used with -P or -p)
  -P ID     Parent directory ID containing the entry to rename (cannot be used with -k or -p). If not found, entry is not renamed
  -p NAME   Root-level parent directory name containing the entry to rename (cannot be used with -k or -p). If not found, entry is not renamed
  -i        Treat ENTRY as entry ID instead of an entry name
EOF
#  -t NUM    Unix epoch timestamp when the hook was invoked. If passed, renames only if the entry was last modified with a timestamp less than TIME
}

usage_modify_entry_data() {
  cat <<'EOF'
Usage: genlimineconf update-entry [OPTIONS] ENTRY NEW_DATA

Update locally assignable options for an entry

POSITIONALS:
  ENTRY     Entry ID if -i is passed; otherwise entry name (at root level unless -k, -P, or -p is passed)
  NEW_DATA  Newline-separated 'key: value' entry options as per Limine CONFIG.md (https://github.com/limine-bootloader/limine/blob/v12.x/CONFIG.md). Not validated by genlimineconf; must follow Limine locally assignable options rules

OPTIONS:
  -h        Print this help message and exit
  -k        Look up entry inside the directory marked as KERNEL_DIR (cannot be used with -P or -p). If not found, entry is not updated
  -P ID     Parent directory ID containing the entry to update (cannot be used with -k or -p). If not found, entry is not updated
  -p NAME   Root-level parent directory name containing the entry to update (cannot be used with -k or -P). If not found, entry is not updated
  -i        Treat ENTRY as entry ID instead of an entry name
EOF
}

usage_show_options() {
  cat <<'EOF'
Usage: genlimineconf show-options [OPTIONS]

List global Limine options defined in /etc/genlimineconf/global-options.conf

OPTIONS:
  -h        Print this help message and exit
EOF
}
