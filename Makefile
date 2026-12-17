PREFIX                    ?= /usr
BIN_DIR                   ?= $(PREFIX)/bin
LIB_DIR                   ?= $(PREFIX)/libexec/genlimineconf/lib
CLI_DIR                   ?= $(PREFIX)/libexec/genlimineconf/cli
CMD_DIR                   ?= $(PREFIX)/libexec/genlimineconf/cmd
SHARE_DIR                 ?= $(PREFIX)/share/genlimineconf
CONF_DIR                  ?= /etc/genlimineconf
ENTRIES_DIR               ?= /var/lib/genlimineconf/-1\#root
KERNELHOOK_DIR            ?= /etc/kernel.d

TEMPLATE_DIR              ?= $(CONF_DIR)/templates
PRE_HOOKS_DIR             ?= $(CONF_DIR)/hooks/pre-update
POST_HOOKS_DIR            ?= $(CONF_DIR)/hooks/post-update
KERNELHOOK_DIR_INSTALL    ?= $(KERNELHOOK_DIR)/post-install
KERNELHOOK_DIR_REMOVE     ?= $(KERNELHOOK_DIR)/post-remove
SNAPPER_PLUGIN_DIR        ?= /usr/lib/snapper/plugins

LOCK_FILE                 ?= /run/lock/genlimineconf.lock

DESTDIR                   ?=

-include config.mk

SUBST = sed -e 's|@BIN_DIR@|$(BIN_DIR)|g' \
            -e 's|@LIB_DIR@|$(LIB_DIR)|g' \
            -e 's|@CLI_DIR@|$(CLI_DIR)|g' \
            -e 's|@CMD_DIR@|$(CMD_DIR)|g' \
            -e 's|@CONF_DIR@|$(CONF_DIR)|g' \
            -e 's|@ENTRIES_DIR@|$(ENTRIES_DIR)|g' \
            -e 's|@PRE_HOOKS_DIR@|$(PRE_HOOKS_DIR)|g' \
            -e 's|@POST_HOOKS_DIR@|$(POST_HOOKS_DIR)|g' \
            -e 's|@TEMPLATE_DIR@|$(TEMPLATE_DIR)|g' \
            -e 's|@LOCK_FILE@|$(LOCK_FILE)|g' \

LIB_SRC := $(wildcard src/lib/*.sh)
LIB_OUT := $(patsubst src/lib/%,dist$(LIB_DIR)/%,$(LIB_SRC))

CLI_SRC := $(wildcard src/cli/*.sh)
CLI_OUT := $(patsubst src/cli/%,dist$(CLI_DIR)/%,$(CLI_SRC))

CMD_SRC := $(wildcard src/cmd/*.sh)
CMD_OUT := $(patsubst src/cmd/%,dist$(CMD_DIR)/%,$(CMD_SRC))

TEMPLATE_SRC := $(wildcard static/template/*.in)
TEMPLATE_OUT := $(patsubst static/template/%,dist$(TEMPLATE_DIR)/%,$(TEMPLATE_SRC))

ENTRIES_OUT := dist$(ENTRIES_DIR)

HOOK_INSTALL_OUT := dist$(KERNELHOOK_DIR_INSTALL)/70-genlimineconf
HOOK_REMOVE_OUT  := dist$(KERNELHOOK_DIR_REMOVE)/70-genlimineconf

PRE_HOOKS_OUT := dist$(PRE_HOOKS_DIR)
POST_HOOKS_OUT := dist$(POST_HOOKS_DIR)
CONF_OUT    := dist$(CONF_DIR)/global-options.conf
SB_CONF_OUT    := dist$(CONF_DIR)/secure-boot-options

MAIN_OUT    := dist$(BIN_DIR)/genlimineconf

# Copy of default templates and hooks
SHARE_TEMPLATE_OUT            := $(patsubst static/template/%,dist$(SHARE_DIR)/templates/%,$(TEMPLATE_SRC))
SHARE_HOOK_INSTALL_OUT        := dist$(SHARE_DIR)/hooks/kernel.d/post-install/70-genlimineconf
SHARE_HOOK_REMOVE_OUT         := dist$(SHARE_DIR)/hooks/kernel.d/post-remove/70-genlimineconf
SHARE_HOOK_REMOVE_SNAPCLEAN_OUT := dist$(SHARE_DIR)/hooks/kernel.d/post-remove/70-genlimineconf-snapper-plugin
SHARE_GLC_SB_HOOK_OUT         := dist$(SHARE_DIR)/hooks/genlimineconf/post-update/70-secure-boot
SHARE_SNAPPER_PLUGIN_OUT      := dist$(SHARE_DIR)/plugins/70-genlimineconf-snapper-plugin
SHARE_XBPS_WRAPPER_OUT        := dist$(SHARE_DIR)/xbps-install-wrapper

.PHONY: all clean install uninstall

all: $(MAIN_OUT) \
	$(LIB_OUT) $(CLI_OUT) $(CMD_OUT) $(ENTRIES_OUT) \
	$(HOOK_INSTALL_OUT) $(HOOK_REMOVE_OUT) \
	$(CONF_OUT) $(SB_CONF_OUT) $(TEMPLATE_OUT) $(PRE_HOOKS_OUT) $(POST_HOOKS_OUT) \
	$(SHARE_TEMPLATE_OUT) $(SHARE_HOOK_INSTALL_OUT) $(SHARE_HOOK_REMOVE_OUT) $(SHARE_HOOK_REMOVE_SNAPCLEAN_OUT) $(SHARE_GLC_SB_HOOK_OUT) $(SHARE_SNAPPER_PLUGIN_OUT) $(SHARE_XBPS_WRAPPER_OUT)

$(MAIN_OUT): src/main.sh
	@mkdir -p $(dir $@)
	$(SUBST) $< > $@
	chmod 755 $@

dist$(LIB_DIR)/%.sh: src/lib/%.sh
	@mkdir -p $(dir $@)
	$(SUBST) $< > $@
	chmod 644 $@

dist$(CLI_DIR)/%.sh: src/cli/%.sh
	@mkdir -p $(dir $@)
	$(SUBST) $< > $@
	chmod 644 $@

dist$(CMD_DIR)/%.sh: src/cmd/%.sh
	@mkdir -p $(dir $@)
	$(SUBST) $< > $@
	chmod 644 $@

dist$(TEMPLATE_DIR)/%.in: static/template/%.in
	@mkdir -p $(dir $@)
	$(SUBST) $< > $@
	chmod 644 $@

$(ENTRIES_OUT):
	install -d $@

$(PRE_HOOKS_OUT):
	install -d $@

$(POST_HOOKS_OUT):
	install -d $@

$(HOOK_INSTALL_OUT): src/hook/xbps/kernel/post_install.sh
	@mkdir -p $(dir $@)
	$(SUBST) $< > $@
	chmod 755 $@

$(HOOK_REMOVE_OUT): src/hook/xbps/kernel/post_remove.sh
	@mkdir -p $(dir $@)
	$(SUBST) $< > $@
	chmod 755 $@

$(CONF_OUT): static/global-options.conf.default
	@mkdir -p $(dir $@)
	$(SUBST) $< > $@
	chmod 644 $@

$(SB_CONF_OUT): static/secure-boot-options.default
	@mkdir -p $(dir $@)
	$(SUBST) $< > $@
	chmod 644 $@

dist$(SHARE_DIR)/templates/%.in: static/template/%.in
	@mkdir -p $(dir $@)
	$(SUBST) $< > $@
	chmod 644 $@

$(SHARE_HOOK_INSTALL_OUT): src/hook/xbps/kernel/post_install.sh
	@mkdir -p $(dir $@)
	$(SUBST) $< > $@
	chmod 755 $@

$(SHARE_HOOK_REMOVE_OUT): src/hook/xbps/kernel/post_remove.sh
	@mkdir -p $(dir $@)
	$(SUBST) $< > $@
	chmod 755 $@

$(SHARE_HOOK_REMOVE_SNAPCLEAN_OUT): src/hook/xbps/kernel/post_remove_snapshot_cleanup.sh
	@mkdir -p $(dir $@)
	$(SUBST) $< > $@
	chmod 755 $@

$(SHARE_GLC_SB_HOOK_OUT): src/hook/genlimineconf/post_update_sbctl.sh
	@mkdir -p $(dir $@)
	$(SUBST) $< > $@
	chmod 755 $@

$(SHARE_SNAPPER_PLUGIN_OUT): src/plugin/snapper/snapper_plugin.sh
	@mkdir -p $(dir $@)
	$(SUBST) $< > $@
	chmod 755 $@

$(SHARE_XBPS_WRAPPER_OUT): src/hook/xbps/post_install.sh
	@mkdir -p $(dir $@)
	$(SUBST) $< > $@
	chmod 644 $@

clean:
	rm -rf dist

install: all
	@mkdir -p "$(DESTDIR)"
	@if [ -d "dist" ]; then \
		conf_dir="$${CONF_DIR%/}"; \
		copy_missing() { \
			src_dir="$$1"; \
			dst_dir="$$2"; \
			mkdir -p "$$dst_dir"; \
			for item in "$$src_dir"/* "$$src_dir"/.[!.]* "$$src_dir"/..?*; do \
				[ -e "$$item" ] || continue; \
				name=$$(basename "$$item"); \
				target="$$dst_dir/$$name"; \
				if [ -d "$$item" ]; then \
					copy_missing "$$item" "$$target"; \
				elif [ ! -e "$$target" ]; then \
					cp -R "$$item" "$$target"; \
				fi; \
			done; \
		}; \
		for p in dist/* dist/.[!.]* dist/..?*; do \
			[ -e "$$p" ] || continue; \
			if [ "$$p" = "dist$$conf_dir" ]; then \
				copy_missing "$$p" "$(DESTDIR)$$conf_dir"; \
			else \
				cp -R "$$p" "$(DESTDIR)/"; \
			fi; \
		done; \
	fi

uninstall:
	rm -fv "$(DESTDIR)$(BIN_DIR)/genlimineconf"
	rm -rfv "$(DESTDIR)$(CLI_DIR)"
	rm -rfv "$(DESTDIR)$(CMD_DIR)"
	rm -rfv "$(DESTDIR)$(LIB_DIR)"
	rm -fv "$(DESTDIR)$(KERNELHOOK_DIR_INSTALL)/70-genlimineconf"
	rm -fv "$(DESTDIR)$(KERNELHOOK_DIR_REMOVE)/70-genlimineconf"
	rm -rfv "$(DESTDIR)$(SHARE_DIR)"
