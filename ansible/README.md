# Local virtualization setup

## Run the complete setup

From the repository root, run:

```sh
bash scripts/setup.sh
```

To bootstrap from GitHub instead, run
`curl --fail --location https://raw.githubusercontent.com/ljidi/debian-setup/main/scripts/remote-setup.sh | bash`.
The script installs its download prerequisites with `apt-get`, fetches the
latest `main` archive, marks the scripts executable, and runs `setup.sh`.

The script authenticates sudo once and runs the top-level VM playbook as root,
preserving the invoking user's home directory so the SSH key is created in the
right place and remains owned by that user. This avoids an Ansible
become-password prompt. The playbook installs virtualization, fetches the
Debian image, creates the SSH key and VM, deploys Forgejo and PostgreSQL, and
configures the Forgejo runner in order. On success, the script prints the
Forgejo URL and generated admin credentials.

`install-virtualization.yml` installs QEMU/KVM and libvirt packages on the
machine where Ansible is run. It uses Ansible's local connection and does not
connect to another host over SSH.

## Nested virtualization (Hyper-V)

The setup can run inside a Debian VM hosted by Hyper-V: Hyper-V runs the Debian
host VM, and that Debian VM runs the `debian-podman` guest through KVM/libvirt.
The physical computer must support hardware virtualization, and virtualization
must be enabled in its firmware.

On the Windows Hyper-V host, shut down the Debian VM. Open PowerShell as
Administrator, replace `DebianHost` with that VM's Hyper-V name, and expose
the processor virtualization extensions:

```powershell
$vmName = "DebianHost"
Set-VMProcessor -VMName $vmName -ExposeVirtualizationExtensions $true
Get-VMProcessor -VMName $vmName | Select-Object VMName, ExposeVirtualizationExtensions
```

Start the Debian VM again. Hyper-V support depends on the processor and host
version: Intel VT-x/EPT requires Windows 10 or Windows Server 2016 and VM
configuration version 8.0 or later; AMD Ryzen/EPYC requires Windows 11 or
Windows Server 2022 and VM configuration version 9.3 or later. See Microsoft's
[nested virtualization requirements](https://learn.microsoft.com/en-us/windows-server/virtualization/hyper-v/enable-nested-virtualization).

Inside Debian, install and run this project as usual. The setup's inner VM
uses 2 vCPUs, 4 GiB RAM, and an 80 GiB virtual disk, so allocate sufficient
CPU, memory, and free storage to the outer Debian VM as well. Verify KVM is
available after installing the virtualization prerequisites and before
provisioning:

```sh
ansible-playbook -i localhost, -c local ansible/install-virtualization.yml --ask-become-pass
sudo virt-host-validate qemu
grep -m1 -oE '\b(vmx|svm)\b' /proc/cpuinfo
ls -l /dev/kvm
```

The playbook connects the inner guest to libvirt's default NAT network. The
outer Debian VM needs working outbound network access to download packages
and images. This NAT setup does not require Hyper-V MAC address spoofing.
However, the inner guest's IP is on the private libvirt network and is not
directly reachable from the Windows host or LAN. Use an SSH tunnel or configure
separate port forwarding/networking if you need to access Forgejo from there.

## Prerequisites

- Debian or a Debian-based distribution
- Ansible installed on the local machine (see [`scripts/install-ansible.sh`](../scripts/install-ansible.sh))
- Hardware virtualization available to Debian for KVM acceleration (enable
  nested virtualization when Debian itself is a VM; see above)

Run the playbook from the repository root:

```sh
ansible-playbook -i localhost, -c local ansible/install-virtualization.yml --ask-become-pass
```

The playbook uses privilege escalation to install system packages. Omit
`--ask-become-pass` if privilege escalation is already configured for your
account.

## Fetch the Debian cloud image

`fetch-debian-cloud-image.yml` downloads the latest Debian 13 (Trixie)
generic amd64 QCOW2 image to `/var/lib/libvirt/images/`. The download is
verified against Debian's published SHA-512 checksums. The target directory is
created if needed.

Run it from the repository root:

```sh
ansible-playbook -i localhost, -c local ansible/fetch-debian-cloud-image.yml --ask-become-pass
```

As with the installation playbook, omit `--ask-become-pass` when privilege
escalation is already configured for your account.

## Create a Debian VM with Podman and Forgejo

`create-debian-podman-vm.yml` installs the virtualization prerequisites,
fetches the Debian 13 cloud image, and creates and starts a local libvirt VM.
Cloud-init explicitly configures DHCP for the VM's network interface.
It uses cloud-init network format v1 for compatibility with Debian's ENI
renderer and assigns a stable MAC address so the interface configuration
matches the VM's network device. The playbook assembles the NoCloud seed ISO
directly with `xorriso`. Cloud-init reads this configuration at first boot, so
recreating an existing VM is required to apply changes. The rollback script
deletes the VM and its data; back up anything you need before running it.
The guest has 2 vCPUs, 4 GiB of RAM, and an 80 GiB disk. Cloud-init installs
Podman and the QEMU guest agent, starts the agent on first boot and subsequent
boots, and enables the serial console.
Ansible then deploys Forgejo 17 and PostgreSQL 17 in a Podman pod with
persistent data. It creates a `forgejo-admin` administrator, a private
`infrastructure` repository, and a repository-scoped Forgejo Actions runner.
It uses Forgejo's CLI to create a scoped API token and register the runner
offline, then configures the runner with rootless Podman. Generated passwords
and tokens are kept in root-only files on the VM. The VM uses libvirt's default
NAT network; Forgejo's web interface is available from the host machine, but
is not exposed directly to the LAN.

Run it from the repository root:

```sh
ansible-playbook -i localhost, ansible/create-debian-podman-vm.yml --ask-become-pass
```

Do not pass `-c local` for this combined playbook: it also manages the VM over
SSH. Its local plays explicitly use Ansible's local connection.

The deployment locks Forgejo's web installer and provisions the admin account,
repository, and runner automatically. The generated admin username is
`forgejo-admin`; its password is saved in `/etc/forgejo/admin-password` on the
VM and can be retrieved with `sudo cat /etc/forgejo/admin-password`. The
API token and runner UUID are stored in root-only files under `/etc/forgejo/`;
the runner secret is stored at `/var/lib/forgejo/runner-bootstrap/secret`.
Re-running the playbook reuses these credentials and safely reapplies the
offline runner registration.

The VM's address can be found with
`virsh --connect qemu:///system domifaddr debian-podman --source agent`.
Setup waits up to five minutes for the QEMU guest agent to report the address,
avoiding stale DHCP leases left behind when the VM is recreated. If it times
out, check that the VM is running with
`virsh --connect qemu:///system domstate debian-podman`, then inspect its
interface with `virsh --connect qemu:///system domiflist debian-podman` and
the guest agent with
`virsh --connect qemu:///system qemu-agent-command debian-podman '{"execute":"guest-ping"}'`.
Connect to the VM as `debian` using
`ssh -i ~/.ssh/debian-podman debian@<ip-address>`.
The guest is created with a VNC graphics console; on a graphical libvirt host,
install `virt-viewer` and connect with
`virt-viewer --connect qemu:///system debian-podman` to inspect its boot
screen. Keep VNC access restricted to trusted hosts.

The VM playbook creates this keypair automatically if it does not exist. You
can also create it separately with `create-vm-ssh-key.yml`:

```sh
ansible-playbook -i localhost, -c local ansible/create-vm-ssh-key.yml
```

The private key is stored at `~/.ssh/debian-podman` with mode `0600`; it is
created without a passphrase for automated VM access.

## Roll back the VM setup

Run the rollback script from any directory:

```sh
bash scripts/rollback.sh
```

It stops and undefines the `debian-podman` libvirt VM and removes its VM disk,
cloud-init seed directory, and seed ISO. This permanently deletes the guest,
including Forgejo repositories, PostgreSQL data, and runner configuration.
Back up any guest data you need before running it.

The rollback preserves the host's virtualization packages, Debian cloud image,
and `~/.ssh/debian-podman` keypair. Before removing the VM, it also removes
that VM's leased IP address from `~/.ssh/known_hosts`, so a replacement VM
with a new SSH host key can connect without a stale-key conflict. If the VM
has no readable DHCP lease, the host key may need to be removed manually.
Rollback leaves the default libvirt network in its current state, including
whether it is active and set to autostart. It only removes the named VM and
the specific generated VM files.

To run the rollback from GitHub without a local checkout, use:

```sh
curl --fail --location https://raw.githubusercontent.com/ljidi/debian-setup/main/scripts/remote-rollback.sh | bash
```

This downloads the latest `main` archive and invokes `rollback.sh`. Ansible
must already be installed on the host.

## Forgejo Actions runner

The runner uses rootless Podman and an Ansible-enabled Debian job image. Use
`runs-on: debian-ansible` in workflows that need Ansible. It is registered only
for `forgejo-admin/infrastructure`. Forgejo Runner executes workflow code, so
only add trusted workflows to the repository.
