# Makefile - uburico-lights
#
# Top-level convenience targets that dispatch into hardware-specific
# subdirectories.  Each folder is self-contained and can be copied
# independently to the target NAS.
#
#   cf1000/   ORICO CF1000 (10-bay, Alder Lake-N)
#   cf56pro/  ORICO CF56Pro (5-bay, Alder Lake-P / i5-1240P)

.PHONY: cf1000 cf56pro clean \
        install-cf1000 enable-cf1000 uninstall-cf1000 status-cf1000 \
        install-cf56pro enable-cf56pro uninstall-cf56pro status-cf56pro

cf1000:
	$(MAKE) -C cf1000

cf56pro:
	$(MAKE) -C cf56pro

clean:
	-$(MAKE) -C cf1000 clean
	-$(MAKE) -C cf56pro clean

install-cf1000:
	$(MAKE) -C cf1000 install
enable-cf1000:
	$(MAKE) -C cf1000 enable
uninstall-cf1000:
	$(MAKE) -C cf1000 uninstall
status-cf1000:
	@$(MAKE) --no-print-directory -C cf1000 status

install-cf56pro:
	$(MAKE) -C cf56pro install
enable-cf56pro:
	$(MAKE) -C cf56pro enable
uninstall-cf56pro:
	$(MAKE) -C cf56pro uninstall
status-cf56pro:
	@$(MAKE) --no-print-directory -C cf56pro status
