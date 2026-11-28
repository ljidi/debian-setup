# debian-setup
Automatic minimal debian setup with preseed

`preseed.cfg` provides generic Debian installer defaults for locale, networking,
the Debian mirror, UTC, and a minimal standard package selection. It
automatically selects the first detected non-removable disk, applies Debian's
standard single-disk `atomic` layout, and installs GRUB to that same disk.

**Warning:** automatic partitioning erases existing data on the selected disk.
Back up any important data and verify the target disk before using this file.
The installer stops if it cannot find a non-removable disk.

Review and customize the locale, keyboard layout, hostname, and time zone for
your environment before using the file.
