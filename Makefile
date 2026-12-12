BIN_DIR         ?= /usr/local/bin
LIB_DIR         ?= /usr/libexec/genlimineconf/lib
CLI_DIR         ?= /usr/libexec/genlimineconf/cli
CMD_DIR         ?= /usr/libexec/genlimineconf/cmd
CONF_DIR        ?= /etc/genlimineconf
ENTRIES_DIR     ?= /var/lib/genlimineconf/-1\#root
DEFAULT_LIMINE_CONF_PATH ?= /boot/limine.conf
LOCK_FILE       ?= /run/lock/genlimineconf.lock

DESTDIR         ?=

-include config.mk

SUBST = sed -e 's|@LIB_DIR@|$(LIB_DIR)|g' \
            -e 's|@CLI_DIR@|$(CLI_DIR)|g' \
            -e 's|@CMD_DIR@|$(CMD_DIR)|g' \
            -e 's|@LOCK_FILE@|$(LOCK_FILE)|g' \
            -e 's|@ENTRIES_DIR@|$(ENTRIES_DIR)|g' \
            -e 's|@BIN_DIR@|$(BIN_DIR)|g' \
            -e 's|@CONF_DIR@|$(CONF_DIR)|g'

LIB_SRC := $(wildcard src/lib/*.sh)
LIB_OUT := $(patsubst src/lib/%,dist$(LIB_DIR)/%,$(LIB_SRC))

CLI_SRC := $(wildcard src/cli/*.sh)
CLI_OUT := $(patsubst src/cli/%,dist$(CLI_DIR)/%,$(CLI_SRC))

CMD_SRC := $(wildcard src/cmd/*.sh)
CMD_OUT := $(patsubst src/cmd/%,dist$(CMD_DIR)/%,$(CMD_SRC))

ENTRIES_OUT := dist$(ENTRIES_DIR)
MAIN_OUT    := dist$(BIN_DIR)/genlimineconf
CONF_OUT    := dist$(CONF_DIR)/global-options.conf

.PHONY: all clean install uninstall

all: $(MAIN_OUT) $(LIB_OUT) $(CLI_OUT) $(CMD_OUT) $(CONF_OUT) $(ENTRIES_OUT)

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

$(ENTRIES_OUT):
	install -d $@

$(CONF_OUT): static/global_options.conf.default
	@mkdir -p $(dir $@)
	$(SUBST) $< > $@
	chmod 644 $@

clean:
	rm -rf dist

install: all
	@if [ -d "$(DESTDIR)$(CONF_DIR)" ] && [ -n "$$(ls -A "$(DESTDIR)$(CONF_DIR)" 2>/dev/null)" ]; then \
		rm -f "$(CONF_OUT)"; \
		rmdir --ignore-fail-on-non-empty "dist$(CONF_DIR)" 2>/dev/null || true; \
	fi
	cp -rn dist/. "$(DESTDIR)/"

uninstall:
	rm -fv "$(DESTDIR)$(BIN_DIR)/genlimineconf"
	rm -rfv "$(DESTDIR)$(CLI_DIR)"
	rm -rfv "$(DESTDIR)$(CMD_DIR)"
	rm -rfv "$(DESTDIR)$(LIB_DIR)"
	rm -rfv "$(DESTDIR)$(ENTRIES_DIR)"
