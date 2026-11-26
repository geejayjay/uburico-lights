# Changelog

All notable changes to uburico-lights will be documented here.

## [Unreleased]

### Fixed
- LEDs no longer disappear after a kernel update: `make install` now
  registers the module with DKMS (when `dkms` is installed) so it is
  rebuilt for every new kernel. Old `/lib/modules/*/extra` copies are
  cleaned up.
- `make install` now writes `/etc/modules-load.d/<model>-leds.conf`
  instead of asking the user to do it by hand.
- Top-level Makefile now has the `install-cf56pro` / `enable-cf56pro`
  (and `-cf1000`) targets the README already documented.
- systemd unit: `modprobe`s the module before starting, uses the correct
  `systemd-udev-settle.service` name, real Documentation URL, and stops
  retrying after 5 failures in 5 minutes instead of looping forever.
- Module: the expected `ioremap_np` fallback on x86 is logged at debug
  level instead of as a warning.
- `.gitignore` covers the CF56Pro binaries.

## [1.0.0] - 2026-03-04

Initial public release. Supports ORICO CF1000 (Minisforum N5A, Intel Alder Lake-N).

### Kernel module (orico_cf1000_leds.ko)
- Maps two PCH GPIO MMIO regions (0xFD6A0000, 0xFD6D0000) via ioremap
- Registers 24 LED class devices: 10 bays x blue/red, plus network and system indicators
- Correct polarity handling for inverted pads (GPP_H4, GPP_H5, GPP_H7, GPP_F13)
- All LEDs driven off on module unload
- Out-of-tree Kbuild compatible with Ubuntu/Debian/Fedora/Arch/openSUSE

### Daemon (cf1000-ledd)
- Drive bay LEDs: solid blue (healthy), slow red flash (SMART warning),
  fast red flash (SMART fail), solid red (missing from ZFS pool), off (empty)
- SMART monitoring via smartctl with standby-respect (-n standby) to avoid
  spinning up idle drives
- ZFS pool membership via zpool status -vPL
- Hot-swap detection via /sys/class/scsi_device HCTL glob
- Network LED: blue=TX, red=RX, purple=both, off=idle (all non-loopback interfaces)
- System LED: blue=reads, red=writes, purple=both, off=idle (all sd*/nvme* devices)
- Configurable thresholds, poll intervals, and SMART check frequency
- systemd Type=simple with clean LED shutdown on SIGTERM
- Foreground mode (-f) for debugging
- Config protected from overwrites on update

### Test utility (cf1000_led_test)
- status, set, all commands for manual LED control
- Knight Rider sweep (blue, red, purple passes)
- Split-speed flash test (validates daemon flash timing)
- Basic on/off cycle test
- Clean Ctrl-C handling in all animation modes

### Build system
- Single Makefile: make, make install, make enable, make restart, make logs
- Config installed to /etc/cf1000-led.conf only if not already present
- Upstream defaults preserved at /usr/share/cf1000-led/cf1000-led.conf.default
