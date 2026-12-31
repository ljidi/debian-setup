# debian-setup
Automated Debian VM and Forgejo setup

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
