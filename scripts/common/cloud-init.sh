#!/bin/bash
# Cloud-init configuration script
# Configures cloud-init for Proxmox integration

set -euo pipefail

echo "[INFO] Configuring cloud-init..."

# Configure cloud-init datasource for Proxmox (NoCloud)
cat > /etc/cloud/cloud.cfg.d/99-proxmox.cfg << 'CLOUDINIT'
# Proxmox cloud-init configuration

datasource_list: [NoCloud, ConfigDrive, None]

# Preserve hostname set by cloud-init
preserve_hostname: false
manage_etc_hosts: true

# User configuration
system_info:
  default_user:
    name: cerbonix
    lock_passwd: true
    gecos: Cerbonix Admin User
    groups: [adm, sudo, systemd-journal]
    sudo: ["ALL=(ALL) NOPASSWD:ALL"]
    shell: /bin/bash

# SSH configuration
ssh_pwauth: false
disable_root: true

# Network configuration
network:
  config: disabled

# Modules to run on first boot
cloud_init_modules:
  - seed_random
  - bootcmd
  - write_files
  - growpart
  - resizefs
  - disk_setup
  - mounts
  - set_hostname
  - update_hostname
  - update_etc_hosts
  - ca_certs
  - rsyslog
  - users_groups
  - ssh

cloud_config_modules:
  - emit_upstart
  - ssh_import_id
  - locale
  - set_passwords
  - grub_dpkg
  - apt_pipelining
  - apt_configure
  - ntp
  - timezone
  - disable_ec2_metadata
  - runcmd

cloud_final_modules:
  - package_update_upgrade_install
  - scripts_vendor
  - scripts_per_once
  - scripts_per_boot
  - scripts_per_instance
  - scripts_user
  - ssh_authkey_fingerprints
  - keys_to_console
  - final_message

# Grow root partition on first boot
growpart:
  mode: auto
  devices: ['/']
  ignore_growroot_disabled: false

resize_rootfs: true
CLOUDINIT

# Configure cloud-init to clean machine ID on first boot
cat > /etc/cloud/cloud.cfg.d/99-cleanup.cfg << 'CLEANUP'
# Reset machine-specific identifiers on clone
runcmd:
  - [ cloud-init, clean, --logs ]
CLEANUP

# Ensure cloud-init services are enabled
systemctl enable cloud-init-local
systemctl enable cloud-init
systemctl enable cloud-config
systemctl enable cloud-final

echo "[INFO] Cloud-init configuration completed."
