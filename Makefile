CC ?= cc
PKG_CONFIG ?= pkg-config
PREFIX ?= /usr/local
HPLIP_HOME ?= $(PREFIX)/share/hplip
PRINT_PLUGIN_DIR ?= $(HPLIP_HOME)/prnt/plugins
SCAN_PLUGIN_DIR ?= $(HPLIP_HOME)/scan/plugins
HPLIP_PLUGIN_VERSION ?= 3.23.12

CFLAGS ?= -O2 -g
CFLAGS += -fPIC -Wall -Wextra -Werror
LDFLAGS ?=

JBIG_CFLAGS := $(shell $(PKG_CONFIG) --cflags jbig 2>/dev/null)
JBIG_LIBS := $(shell $(PKG_CONFIG) --libs jbig 2>/dev/null)
ifeq ($(strip $(JBIG_LIBS)),)
JBIG_LIBS := -ljbig
endif

SRC := src/lj_plugin.c
TEST_SRC := tests/test_lj_plugin.c
BUILD_DIR := build
PLUGIN := $(BUILD_DIR)/lj.so
TEST_BIN := $(BUILD_DIR)/test_lj_plugin

.PHONY: all test clean install install-m1132 setup-cups-m1132

all: $(PLUGIN)

$(BUILD_DIR):
	mkdir -p $(BUILD_DIR)

$(PLUGIN): $(SRC) src/hplip_lj_plugin.h | $(BUILD_DIR)
	$(CC) $(CFLAGS) $(JBIG_CFLAGS) -shared -o $@ $(SRC) $(LDFLAGS) $(JBIG_LIBS)

$(TEST_BIN): $(TEST_SRC) src/hplip_lj_plugin.h $(PLUGIN) | $(BUILD_DIR)
	$(CC) $(CFLAGS) -o $@ $(TEST_SRC) -ldl

test: $(TEST_BIN)
	$(TEST_BIN) $(PLUGIN)

install: $(PLUGIN)
	install -d "$(DESTDIR)$(PRINT_PLUGIN_DIR)"
	install -m 0755 "$(PLUGIN)" "$(DESTDIR)$(PRINT_PLUGIN_DIR)/lj.so"

install-m1132: $(PLUGIN)
	./scripts/install-m1132.sh --version "$(HPLIP_PLUGIN_VERSION)" --hplip-home "$(DESTDIR)$(HPLIP_HOME)" --accept-hp-license

setup-cups-m1132:
	./scripts/setup-cups-m1132.sh --queue M1132

clean:
	rm -rf $(BUILD_DIR)
