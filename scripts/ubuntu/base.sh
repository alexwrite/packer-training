#!/bin/bash
# Ubuntu base setup script
# Installs essential packages and configures base system

set -euo pipefail

echo "[INFO] Starting Ubuntu base setup..."

# Wait for apt locks to be released
while fuser /var/lib/dpkg/lock-frontend >/dev/null 2>&1; do
    echo "[INFO] Waiting for apt lock..."
    sleep 5
done

# Update package lists
apt-get update

# Upgrade all packages
apt-get upgrade -y

# Install essential packages
apt-get install -y \
    apt-transport-https \
    ca-certificates \
    curl \
    gnupg \
    lsb-release \
    software-properties-common \
    sudo \
    vim \
    htop \
    iotop \
    net-tools \
    dnsutils \
    wget \
    git \
    unzip \
    jq \
    qemu-guest-agent \
    cloud-init \
    cloud-utils \
    cloud-initramfs-growroot

# Enable QEMU guest agent
systemctl enable qemu-guest-agent
systemctl start qemu-guest-agent || true

# Configure timezone
timedatectl set-timezone UTC

# Configure locale
locale-gen en_US.UTF-8
update-locale LANG=en_US.UTF-8

# Disable automatic updates (we want controlled updates)
systemctl disable apt-daily.timer || true
systemctl disable apt-daily-upgrade.timer || true

# Configure sysctl for better performance
cat > /etc/sysctl.d/99-cerbonix.conf << 'SYSCTL'
# Network performance
net.core.rmem_max = 16777216
net.core.wmem_max = 16777216
net.ipv4.tcp_rmem = 4096 87380 16777216
net.ipv4.tcp_wmem = 4096 65536 16777216
net.ipv4.tcp_congestion_control = bbr
net.core.default_qdisc = fq

# Security
net.ipv4.conf.all.rp_filter = 1
net.ipv4.conf.default.rp_filter = 1
net.ipv4.conf.all.accept_redirects = 0
net.ipv4.conf.default.accept_redirects = 0
net.ipv4.conf.all.send_redirects = 0
net.ipv4.conf.default.send_redirects = 0
net.ipv4.icmp_echo_ignore_broadcasts = 1
net.ipv4.icmp_ignore_bogus_error_responses = 1

# File system
fs.file-max = 2097152
fs.inotify.max_user_watches = 524288

# Virtual memory
vm.swappiness = 10
vm.dirty_ratio = 60
vm.dirty_background_ratio = 2
SYSCTL

sysctl -p /etc/sysctl.d/99-cerbonix.conf || true

# Configure limits
cat > /etc/security/limits.d/99-cerbonix.conf << 'LIMITS'
* soft nofile 65535
* hard nofile 65535
* soft nproc 65535
* hard nproc 65535
LIMITS

echo "[INFO] Ubuntu base setup completed."
