#!/bin/bash
# Security hardening script
# Applies basic security hardening to the system

set -euo pipefail

echo "[INFO] Starting security hardening..."

# SSH hardening
cat > /etc/ssh/sshd_config.d/99-hardening.conf << 'SSHD'
# Cerbonix SSH hardening configuration

# Authentication
PermitRootLogin no
PasswordAuthentication no
PubkeyAuthentication yes
AuthenticationMethods publickey
MaxAuthTries 3
MaxSessions 10

# Security
PermitEmptyPasswords no
X11Forwarding no
AllowTcpForwarding yes
AllowAgentForwarding yes
PermitUserEnvironment no

# Timeouts
ClientAliveInterval 300
ClientAliveCountMax 2
LoginGraceTime 60

# Logging
LogLevel VERBOSE
SyslogFacility AUTH

# Protocol
Protocol 2
Ciphers chacha20-poly1305@openssh.com,aes256-gcm@openssh.com,aes128-gcm@openssh.com,aes256-ctr,aes192-ctr,aes128-ctr
MACs hmac-sha2-512-etm@openssh.com,hmac-sha2-256-etm@openssh.com,hmac-sha2-512,hmac-sha2-256
KexAlgorithms curve25519-sha256,curve25519-sha256@libssh.org,diffie-hellman-group16-sha512,diffie-hellman-group18-sha512
SSHD

# Install and configure fail2ban
apt-get install -y fail2ban

cat > /etc/fail2ban/jail.local << 'FAIL2BAN'
[DEFAULT]
bantime = 3600
findtime = 600
maxretry = 5
backend = systemd

[sshd]
enabled = true
port = ssh
filter = sshd
logpath = /var/log/auth.log
maxretry = 3
bantime = 3600
FAIL2BAN

systemctl enable fail2ban
systemctl restart fail2ban || true

# Install and configure UFW (but don't enable - let cloud-init or Ansible handle that)
apt-get install -y ufw

# Default policies
ufw default deny incoming
ufw default allow outgoing

# Allow SSH
ufw allow ssh

# Don't enable UFW - will be done via Ansible based on role
echo "[INFO] UFW installed but not enabled. Enable via Ansible based on service requirements."

# Disable unused filesystems
cat > /etc/modprobe.d/cerbonix-disable-fs.conf << 'MODPROBE'
install cramfs /bin/true
install freevxfs /bin/true
install jffs2 /bin/true
install hfs /bin/true
install hfsplus /bin/true
install udf /bin/true
MODPROBE

# Disable unused network protocols
cat > /etc/modprobe.d/cerbonix-disable-net.conf << 'MODPROBE'
install dccp /bin/true
install sctp /bin/true
install rds /bin/true
install tipc /bin/true
MODPROBE

# Secure shared memory
if ! grep -q "tmpfs /run/shm" /etc/fstab; then
    echo "tmpfs /run/shm tmpfs defaults,noexec,nosuid,nodev 0 0" >> /etc/fstab
fi

# Set permissions on sensitive files
chmod 600 /etc/ssh/sshd_config
chmod 700 /root
chmod 644 /etc/passwd
chmod 644 /etc/group
chmod 600 /etc/shadow
chmod 600 /etc/gshadow

# Disable core dumps
cat > /etc/security/limits.d/99-disable-coredump.conf << 'LIMITS'
* hard core 0
LIMITS

echo "ulimit -c 0" >> /etc/profile

# Configure auditd for basic auditing (optional, install if needed)
if command -v auditctl &> /dev/null; then
    systemctl enable auditd
fi

echo "[INFO] Security hardening completed."
