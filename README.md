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

## QEMU, KVM, and libvirt

The `ansible/` directory contains a playbook for installing the QEMU/KVM and
libvirt packages on the local Debian machine. See [ansible/README.md](./ansible/README.md)
for prerequisites and how to run it.

To install Ansible on Debian, run `bash scripts/install-ansible.sh`.
To install Ansible and run the complete local VM, Forgejo, and runner setup,
run `bash scripts/setup.sh`.
To download the latest repository archive from GitHub and run the same setup,
run:

```sh
curl --fail --location https://raw.githubusercontent.com/ljidi/debian-setup/main/scripts/remote-setup.sh | bash
```

The bootstrap installs its download prerequisites with `apt-get` before
fetching the repository.

The `ansible/` directory also contains playbooks for fetching the Debian cloud
image and creating a Debian VM with Podman, Forgejo, PostgreSQL, a private
`infrastructure` repository, and a repository-scoped Forgejo runner. See
[ansible/README.md](./ansible/README.md) for details.

The VM setup can also run inside a Debian virtual machine using nested
virtualization. For Hyper-V host configuration, resource requirements, and
networking notes, see the nested virtualization section in
[ansible/README.md](./ansible/README.md#nested-virtualization-hyper-v).
