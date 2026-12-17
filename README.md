# genlimineconf

Bash-based [Limine](https://github.com/limine-bootloader/limine) configuration manager for [Void Linux](https://voidlinux.org/) with Secure Boot, Snapper and [Kernel hooks](https://docs.voidlinux.org/config/kernel.html#kernel-hooks) integration.

> Inspired by [Zesko/limine-entry-tool](https://gitlab.com/Zesko/limine-entry-tool); written in bash because I ~~can't compile~~ don't like Java

## Contents

- [Dependencies](#dependencies)
- [Installation](#installation)
  - [Using XBPS](#using-xbps)
  - [From source](#from-source)
  - [Via `xbps-src`](#via-xbps-src)
- [Usage](#usage)
  - [Basic usage](#basic-usage)
  - [Secure boot](#secure-boot)
  - [Snapper integration](#snapper-integration)
- [Commands](#commands)
- [Building](#building)
  - [Dependencies](#dependencies-1)
  - [Make targets](#make-targets)
- [Testing](#testing)

## Dependencies

```bash
limine     # of course
sbctl      # (optional) for secure boot integration via the post-update hook
snapper    # (optional) for automatic snapshot entries using snapper plugin
```

## Installation

### Using XBPS

> Yeah... haven't submitted a PR to the official repo for this yet...
> Try one of the other options below for now.

### From source

```bash
git clone https://github.com/StrixROX/genlimineconf.git
cd genlimineconf
make
sudo make install
```

To remove it from the system, run `sudo make uninstall` from the same directory. User-facing configuration files are stored in `/etc/genlimineconf/` and are not removed by `sudo make uninstall`.

### Via `xbps-src`

Each [release](https://github.com/StrixROX/genlimineconf/releases) ships a ready-to-use `srcpkg_template` file instead of a prebuilt `.xbps` package (since GitHub doesn't support Void runners) which can be used to create the XBPS package using `xbps-src` (refer [Building packages](https://docs.voidlinux.org/xbps/index.html#building-packages)).

> Note: Requires a [`void-packages`](https://github.com/void-linux/void-packages) checkout.

```bash
git clone --depth=1 https://github.com/void-linux/void-packages.git
cd void-packages
./xbps-src binary-bootstrap # bootstrap if not already done

curl -fsSLO "https://github.com/StrixROX/genlimineconf/releases/download/<tag>/srcpkg_template" # or download srcpkg_template file from the latest release
mkdir -p srcpkgs/genlimineconf
mv srcpkg_template srcpkgs/genlimineconf/template

./xbps-src pkg genlimineconf
```

This produces a `.xbps` package at `void-packages/hostdir/binpkgs/`. Index it into a local repository so `xbps-install` can see it and install:
```bash
mkdir -p ~/myrepository
cp void-packages/hostdir/binpkgs/genlimineconf-*.xbps ~/myrepository/
cd ~/myrepository
xbps-rindex -a ~/myrepository/genlimineconf-*.xbps
sudo xbps-install --repository=~/myrepository -u genlimineconf
```

Remove it normally using `xbps-remove`:
```bash
sudo xbps-remove genlimineconf
```

## Usage

### Basic usage

1. Install Limine bootloader. You can follow any of these guides: [Limine USAGE.md](https://github.com/Limine-Bootloader/Limine/blob/v12.x/USAGE.md), [Arch Wiki](https://wiki.archlinux.org/title/Limine#Deploying_the_boot_loader). Example (tested):
```bash
# For x64 UEFI systems
sudo xbps-install limine
mkdir -p /boot/EFI/BOOT
cp /usr/share/limine/BOOTX64.EFI /boot/EFI/BOOT/BOOTX64.EFI   # standalone Limine EFI binary
```

2. Create an empty `limine.conf` file. `genlimineconf` will look for `limine.conf` in one of
the [supported locations](https://github.com/Limine-Bootloader/Limine/blob/v12.x/CONFIG.md#location-of-the-config-file). Example:
```bash
touch -- /boot/EFI/BOOT/limine.conf
```

3. Initialise `genlimineconf`.
```bash
# Scans the boot partition for kernels (vmlinuz-*) and initramfs (initramfs-*.img) images,
# creates a kernel directory, and generates entries for each of them using the template
# defined in `/etc/genlimineconf/templates/kernel-entry.in`

sudo genlimineconf init
```

You can change how the kernel entries are created by modifying their template at `/etc/genlimineconf/templates/kernel-entry.in`. Note that this will only apply the new template to the new entries. To update the already created kernel entries, run `sudo genlimineconf init` again.

Similarly, global limine options (wallpaper, font etc.) are read from `/etc/genlimineconf/global-options.conf` which can be modified as well. Some default options are already provided. These, however, are read afresh every time the config is generated. So, instead of `init` just regenerate the config: `sudo genlimineconf update`.

`genlimineconf` also installs its `post-install` and `post-remove` [Kernel hooks](https://docs.voidlinux.org/config/kernel.html#kernel-hooks) that automatically update `limine.conf` after kernel updates triggered by `xbps-reconfigure`.

> Note: `genlimineconf` always backs up the existing `/path/to/limine.conf` as `/path/to/limine.conf.bak` before writing.

### Secure boot

`genlimineconf` supports user-defined `pre-update` and `post-update` hooks which are run before and after every write to the `limine.conf`, respectively. It ships with a secure boot `post-update` hook (`/usr/share/genlimineconf/hooks/post-update/70-secure-boot`) that can automatically enroll the Limine config hash into the Limine EFI binary, and sign it using `sbctl sign -s`.

> Note: before enabling the secure boot hook, ensure that secure boot is either already enabled or is in setup mode with `sbctl` keys already enrolled. The hook will simply enroll the config and sign the resulting Limine EFI binary.

1. To enable it, first fill in the `LIMINE_EFI_BINARY`, `LIMINE_CONF_PATH` and `LIMINE_EFI_SRC` variables defined in `/etc/genlimineconf/secure-boot-options`. Example:
```bash
LIMINE_EFI_BINARY="/boot/EFI/BOOT/BOOTX64.EFI" # (output)
LIMINE_CONF_PATH="/boot/EFI/BOOT/limine.conf"

LIMINE_EFI_SRC="/usr/share/limine/BOOTX64.EFI" # (input)
```

2. Then add the hook to your `post-update` hooks directory.
```bash
sudo mkdir -p /etc/genlimineconf/hooks/post-update

sudo ln -sf /usr/share/genlimineconf/hooks/post-update/70-secure-boot \
  /etc/genlimineconf/hooks/post-update/70-secure-boot

# or if you want to be fancy
sudo ln -sf {/usr/share,/etc}/genlimineconf/hooks/post-update/70-secure-boot
```

### Snapper integration

`genlimineconf` ships with a custom [snapper plugin](http://snapper.io/manpages/snapper.html#plugins) (`/usr/share/genlimineconf/plugins/70-genlimineconf-snapper-plugin`) that creates Limine entries after every snapshot is created/modified/deleted.

Moreover, another post-remove kernel hook (`/usr/share/genlimineconf/hooks/kernel/post-remove/70-genlimineconf-snapper-plugin`) is provided that can remove old snapshot entries from Limine config whose corresponding kernels are no longer installed.

1. To enable snapper integration, make sure `snapper` is installed and a config exists for `/` subvolume, entries will be updated in a `Snapshots` directory in Limine config automatically.

2. Then add the plugin to your snapper plugins directory.
```bash
sudo mkdir -p /usr/lib/snapper/plugins /etc/kernel.d/post-remove

sudo ln -sf /usr/share/genlimineconf/plugins/70-genlimineconf-snapper-plugin \
  /usr/lib/snapper/plugins/70-genlimineconf-snapper-plugin
# or
sudo ln -sf {/usr/share/genlimineconf,/usr/lib/snapper}/plugins/70-genlimineconf-snapper-plugin

sudo ln -sf /usr/share/genlimineconf/hooks/kernel.d/post-remove/70-genlimineconf-snapper-plugin \
  /etc/kernel.d/post-remove/70-genlimineconf-snapper-plugin
# or
sudo ln -sf {/usr/share/genlimineconf/hooks,/etc}/kernel.d/post-remove/70-genlimineconf-snapper-plugin
```

The snapshot entries themselves are created from the template `/etc/genlimineconf/templates/snapshot-entry.in` which can be configured, if needed. However, similar constraints apply to this as the kernel entry template: the new `snapshot-entry.in` will only be applied to the next snapshot entries; not the old ones. These constraints are mostly for safety so that any changes don't break previously working entries. In case you want to update the old entries, you will have to delete the old snapshot entries and create new entries for the same snapshots. Example:
```bash
# Before proceeding, note the snapshot ID and the entry ID for the
# entry as per your current Limine config

sudo genlimineconf remove-entry -i <entry-id>
sudo /usr/lib/snapper/plugins/70-genlimineconf-snapper-plugin "create-snapshot-post" "/" "" "<snapshot-id>"
```

> Note: `genlimineconf` does not handle snapshot management itself (such as automatic snapshots). Snapper configuration is left up to the user.

## Commands

`genlimineconf` stores the Limine config directory structure internally and generates the config based on its internal state. It exposes various subcommands to view and modify its internal state. You can ignore this completely under normal usage, however, in case of issues or special requirements (such as updating old snapshot entries with a new template), these can be useful.

> Note: any changes to `limine.conf` itself are ignored and only the internal state is used for generating and updating the config.

Run `genlimineconf -h` or `genlimineconf SUBCOMMAND -h` to get help. Example:
```bash
$ sudo genlimineconf -h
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
```

## Building

### Dependencies

```bash
# Build dependencies
make
sed

# Runtime dependencies
bash
coreutils
findutils
util-linux
grep
sed
```

### Make targets

```bash
make            # alias for `make all`
make all        # builds to dist/
make install    # installs dist/ onto the system (DESTDIR supported); does not touch /etc/genlimineconf directory
make uninstall  # removes installed files, except the /etc/genlimineconf directory or internal state data (/var/lib/genlimineconf/)
make clean      # removes dist/
```

## Testing

If you are testing the code, DO NOT test it on your active system.

> Note: `src/**/*.sh` are build templates, not runnable scripts - they contain literal `@VARNAME@` placeholders substituted by `make`. Sourcing them directly from `src/` gives you variables whose value is the literal string `@VARNAME@`, not a real path.

Run `make` first, then source or test against the compiled output instead. I recommend creating a `.env` as shown below, and sourcing it before testing.

```bash
export BIN_DIR=
export LIB_DIR=
export CLI_DIR=
export CMD_DIR=
export CONF_DIR=
export ENTRIES_DIR=
export TEMPLATE_DIR=
export PRE_HOOKS_DIR=
export POST_HOOKS_DIR=
export LOCK_FILE=
```

Example:
```bash
make
source .env
./dist/usr/bin/genlimineconf update -n
```
