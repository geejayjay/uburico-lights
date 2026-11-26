# Makefile - uburico-lights / ORICO CF56Pro (5-bay NAS)
#
# Targets:
#   make              build everything (module + daemon + test tool)
#   make module       kernel module only
#   make daemon       userspace daemon only
#   make test-tool    test CLI only
#   make clean        remove all build artifacts
#   make load         insmod the freshly built module
#   make unload       rmmod the module
#   make status       show module state, LED sysfs nodes, daemon state
#   make install      install module (via DKMS if present) + daemon +
#                     config + systemd unit + modules-load.d entry
#   make uninstall    remove installed files (leaves /etc/cf56pro-led.conf)
#   make enable       systemd enable + start
#   make disable      systemd stop + disable
#   make restart      restart the daemon (apply config changes)
#   make logs         tail the daemon log

KDIR   ?= /lib/modules/$(shell uname -r)/build
KVER   ?= $(shell uname -r)
SRCDIR := $(CURDIR)

# Use sudo only when not already root (stock Proxmox has no sudo)
SUDO   := $(shell [ "$$(id -u)" -eq 0 ] || echo sudo)

DKMS_NAME   := orico-cf56pro-leds
DKMS_VER    := $(shell sed -n 's/^MODULE_VERSION("\(.*\)");/\1/p' orico_cf56pro_leds.c)
DKMS_SRC    := /usr/src/$(DKMS_NAME)-$(DKMS_VER)
MODULE      := orico_cf56pro_leds
DAEMON_SRC  := cf56pro-ledd.c
DAEMON_BIN  := cf56pro-ledd
TEST_SRC    := cf56pro_led_test.c
TEST_BIN    := cf56pro_led_test

CC          ?= gcc
CFLAGS      := -O2 -Wall -Wextra -std=c11 \
               -D_POSIX_C_SOURCE=200809L \
               -D_DEFAULT_SOURCE

INSTALL_SBIN    := /usr/local/sbin
INSTALL_SHARE   := /usr/share/cf56pro-led
INSTALL_MODULES := /lib/modules/$(KVER)/extra
INSTALL_SYSTEMD := /etc/systemd/system
INSTALL_MODLOAD := /etc/modules-load.d/cf56pro-leds.conf
INSTALL_CONFIG  := /etc/cf56pro-led.conf

.PHONY: all module daemon test-tool clean \
        load unload status \
        install install-module install-dkms uninstall enable disable restart logs

all: module daemon test-tool

module:
	$(MAKE) -C $(KDIR) M=$(SRCDIR) modules

daemon: $(DAEMON_BIN)
$(DAEMON_BIN): $(DAEMON_SRC)
	$(CC) $(CFLAGS) -o $@ $<

test-tool: $(TEST_BIN)
$(TEST_BIN): $(TEST_SRC)
	$(CC) $(CFLAGS) -o $@ $<

clean:
	$(MAKE) -C $(KDIR) M=$(SRCDIR) clean
	rm -f $(DAEMON_BIN) $(TEST_BIN)

load: module
	@echo "Loading $(MODULE).ko ..."
	$(SUDO) insmod $(MODULE).ko
	@echo "Done. Check: dmesg | tail -20"

unload:
	@$(SUDO) rmmod $(MODULE) 2>/dev/null && echo "$(MODULE) unloaded" \
	  || echo "$(MODULE) was not loaded"

status:
	@echo "=== lsmod ==="
	@lsmod | grep cf56pro || echo "  (module not loaded)"
	@echo ""
	@echo "=== /sys/class/leds/cf56pro* ==="
	@ls /sys/class/leds/ 2>/dev/null | grep cf56pro || echo "  (no cf56pro LEDs found)"
	@echo ""
	@echo "=== dkms ==="
	@dkms status $(DKMS_NAME) 2>/dev/null || echo "  (dkms not installed)"
	@echo ""
	@echo "=== daemon ==="
	@systemctl is-active cf56pro-ledd 2>/dev/null || echo "  (not managed by systemd)"
	@echo ""
	@echo "=== dmesg (last 15 lines) ==="
	@dmesg | tail -15

# Kernel module: use DKMS when available so the module is rebuilt
# automatically on every kernel update.  Without DKMS the module is only
# installed for the running kernel and must be reinstalled after updates.
install-module:
	@if command -v dkms >/dev/null 2>&1; then \
	    $(MAKE) --no-print-directory install-dkms; \
	else \
	    echo "--- dkms not found: installing for $(KVER) only ---"; \
	    echo "    WARNING: rerun 'make install' after every kernel update,"; \
	    echo "    or install dkms (apt install dkms) and rerun."; \
	    $(MAKE) --no-print-directory module && \
	    $(SUDO) mkdir -p $(INSTALL_MODULES) && \
	    $(SUDO) install -m 644 $(MODULE).ko $(INSTALL_MODULES)/$(MODULE).ko && \
	    $(SUDO) depmod -a $(KVER); \
	fi
	@echo "--- Auto-loading module on boot ($(INSTALL_MODLOAD)) ---"
	echo '$(MODULE)' | $(SUDO) tee $(INSTALL_MODLOAD) >/dev/null
	@echo "--- Loading kernel module ---"
	-$(SUDO) modprobe $(MODULE)

install-dkms:
	@echo "--- Installing kernel module via DKMS ($(DKMS_NAME)/$(DKMS_VER)) ---"
	-$(SUDO) dkms remove $(DKMS_NAME)/$(DKMS_VER) --all 2>/dev/null
	$(SUDO) rm -rf $(DKMS_SRC)
	$(SUDO) install -d $(DKMS_SRC)
	$(SUDO) install -m 644 $(MODULE).c Kbuild $(DKMS_SRC)/
	sed 's/@VERSION@/$(DKMS_VER)/' dkms.conf | $(SUDO) tee $(DKMS_SRC)/dkms.conf >/dev/null
	@# remove copies left by older non-DKMS installs (they shadow nothing
	@# for new kernels and only cause confusion)
	$(SUDO) rm -f /lib/modules/*/extra/$(MODULE).ko
	$(SUDO) dkms add $(DKMS_NAME)/$(DKMS_VER)
	$(SUDO) dkms install $(DKMS_NAME)/$(DKMS_VER) -k $(KVER)

install: install-module daemon
	@echo "--- Installing daemon ---"
	$(SUDO) install -D -m 755 $(DAEMON_BIN) $(INSTALL_SBIN)/$(DAEMON_BIN)

	@echo "--- Installing default config ---"
	$(SUDO) install -d $(INSTALL_SHARE)
	$(SUDO) install -m 644 cf56pro-led.conf $(INSTALL_SHARE)/cf56pro-led.conf.default

	@if [ ! -f $(INSTALL_CONFIG) ]; then \
	    echo "--- Installing config to $(INSTALL_CONFIG) ---"; \
	    $(SUDO) install -m 644 cf56pro-led.conf $(INSTALL_CONFIG); \
	else \
	    echo "--- $(INSTALL_CONFIG) already exists, not overwriting ---"; \
	    echo "    (default is at $(INSTALL_SHARE)/cf56pro-led.conf.default)"; \
	fi

	@echo "--- Installing systemd unit ---"
	$(SUDO) install -m 644 cf56pro-ledd.service $(INSTALL_SYSTEMD)/cf56pro-ledd.service
	$(SUDO) systemctl daemon-reload

	@echo ""
	@echo "Installation complete."
	@echo ""
	@echo "Enable and start daemon:"
	@echo "  make enable"

uninstall:
	-$(SUDO) systemctl stop    cf56pro-ledd 2>/dev/null
	-$(SUDO) systemctl disable cf56pro-ledd 2>/dev/null
	$(SUDO) rm -f $(INSTALL_SYSTEMD)/cf56pro-ledd.service
	$(SUDO) systemctl daemon-reload
	$(SUDO) rm -f $(INSTALL_SBIN)/$(DAEMON_BIN)
	-$(SUDO) rmmod $(MODULE) 2>/dev/null
	-$(SUDO) dkms remove $(DKMS_NAME)/$(DKMS_VER) --all 2>/dev/null
	$(SUDO) rm -rf $(DKMS_SRC)
	$(SUDO) rm -f /lib/modules/*/extra/$(MODULE).ko
	$(SUDO) rm -f $(INSTALL_MODLOAD)
	$(SUDO) depmod -a $(KVER)
	$(SUDO) rm -rf $(INSTALL_SHARE)
	@echo ""
	@echo "Uninstalled. $(INSTALL_CONFIG) was left in place."
	@echo "Remove manually if desired: $(SUDO) rm $(INSTALL_CONFIG)"

enable:
	$(SUDO) systemctl enable --now cf56pro-ledd
	@echo "Daemon enabled and started."
	@echo "Logs: journalctl -u cf56pro-ledd -f"

disable:
	$(SUDO) systemctl stop    cf56pro-ledd
	$(SUDO) systemctl disable cf56pro-ledd
	@echo "Daemon stopped and disabled."

restart:
	$(SUDO) systemctl restart cf56pro-ledd
	@echo "Daemon restarted. Logs: journalctl -u cf56pro-ledd -f"

logs:
	journalctl -u cf56pro-ledd -f
