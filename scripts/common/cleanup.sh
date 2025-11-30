#!/bin/bash
# Cleanup script
# Prepares the image for templating by removing machine-specific data

set -euo pipefail

echo "[INFO] Starting cleanup..."

# Stop services that might interfere
systemctl stop rsyslog || true

# Remove packer user (used only during build)
if id packer &>/dev/null; then
    userdel -rf packer || true
fi

# Clean apt cache
apt-get clean
apt-get autoremove -y
rm -rf /var/lib/apt/lists/*

# Remove SSH host keys (will be regenerated on first boot)
rm -f /etc/ssh/ssh_host_*

# Clean cloud-init state
cloud-init clean --logs --seed

# Remove machine ID (will be regenerated on first boot)
truncate -s 0 /etc/machine-id
rm -f /var/lib/dbus/machine-id
ln -sf /etc/machine-id /var/lib/dbus/machine-id

# Clear logs
journalctl --rotate --vacuum-time=1s || true
find /var/log -type f -name "*.log" -delete
find /var/log -type f -name "*.gz" -delete
find /var/log -type f -name "*.old" -delete
truncate -s 0 /var/log/wtmp
truncate -s 0 /var/log/btmp
truncate -s 0 /var/log/lastlog

# Remove temporary files
rm -rf /tmp/*
rm -rf /var/tmp/*

# Clear bash history
unset HISTFILE
rm -f /root/.bash_history
rm -f /home/*/.bash_history

# Remove build artifacts
rm -rf /root/.cache
rm -rf /home/*/.cache

# Clear network configuration (cloud-init will reconfigure)
rm -f /etc/network/interfaces.d/50-cloud-init
rm -f /etc/netplan/*.yaml

# Remove udev rules for network interfaces
rm -f /etc/udev/rules.d/70-persistent-net.rules
rm -f /etc/udev/rules.d/75-cloud-ifupdown.rules

# Sync filesystem
sync

echo "[INFO] Cleanup completed. Image is ready for templating."
