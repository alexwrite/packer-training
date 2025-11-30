# Packer - Base Images

Packer templates for building Proxmox VM templates with cloud-init support.

## Directory Structure

```
packer/
├── common.pkr.hcl                  # Shared config (packer{}, variables) for all OS
├── variables.pkrvars.hcl           # Your Proxmox credentials (DO NOT COMMIT)
├── variables.pkrvars.hcl.example   # Example configuration
├── templates/
│   ├── debian/
│   │   ├── shared.pkr.hcl          # Symlink -> ../../common.pkr.hcl
│   │   ├── common.pkr.hcl          # Debian-specific vars (preseed_iso, vm_ids)
│   │   ├── debian-11.pkr.hcl       # Debian 11 (Bullseye)
│   │   ├── debian-12.pkr.hcl       # Debian 12 (Bookworm)
│   │   └── debian-13.pkr.hcl       # Debian 13 (Trixie)
│   └── ubuntu/
│       ├── shared.pkr.hcl          # Symlink -> ../../common.pkr.hcl
│       ├── common.pkr.hcl          # Ubuntu-specific vars (cidata_iso, vm_ids)
│       ├── ubuntu-2004.pkr.hcl     # Ubuntu 20.04 LTS
│       ├── ubuntu-2204.pkr.hcl     # Ubuntu 22.04 LTS
│       └── ubuntu-2404.pkr.hcl     # Ubuntu 24.04 LTS
├── scripts/
│   ├── common/
│   │   ├── hardening.sh            # Security hardening (SSH, fail2ban, UFW)
│   │   ├── cloud-init.sh           # Cloud-init configuration
│   │   └── cleanup.sh              # Image cleanup before templating
│   ├── debian/
│   │   └── base.sh                 # Debian base packages and config
│   └── ubuntu/
│       └── base.sh                 # Ubuntu base packages and config
├── http/                           # Preseed/Autoinstall files
├── manifests/                      # Build outputs (JSON)
├── PACKER_CHEATSHEET.md            # Quick reference
└── PACKER_LEARNING_ROADMAP.md      # Learning guide
```

## Prerequisites

1. **Proxmox VE 8.x** with API access
2. **Packer >= 1.14.0** installed locally
3. **ISO files** uploaded to Proxmox storage

### Required ISOs

Upload these ISOs to your Proxmox `local` storage:

| Template      | ISO File                              |
|---------------|---------------------------------------|
| Debian 11     | `debian-11.11.0-amd64-netinst.iso`   |
| Debian 12     | `debian-12.8.0-amd64-netinst.iso`    |
| Debian 13     | `debian-13.0.0-amd64-netinst.iso`    |
| Ubuntu 20.04  | `ubuntu-20.04.6-live-server-amd64.iso` |
| Ubuntu 22.04  | `ubuntu-22.04.5-live-server-amd64.iso` |
| Ubuntu 24.04  | `ubuntu-24.04.1-live-server-amd64.iso` |

## Setup

### 1. Create Proxmox API Token

```bash
# On Proxmox host
pveum user add packer@pve
pveum aclmod / -user packer@pve -role PVEAdmin
pveum user token add packer@pve packer-token --privsep=0
```

Save the token output - you'll need it for `variables.pkrvars.hcl`.

### 2. Configure Variables

```bash
cp variables.pkrvars.hcl.example variables.pkrvars.hcl
# Edit with your Proxmox details
```

### 3. Initialize Packer

```bash
# Initialize plugins for each template directory
packer init templates/debian/
packer init templates/ubuntu/

# Or upgrade existing plugins
packer init -upgrade templates/debian/
```

## Usage

All commands are run from the **packer/** root directory.

### Validate Templates

```bash
# Validate all Debian templates
packer validate -var-file=variables.pkrvars.hcl templates/debian/

# Validate all Ubuntu templates
packer validate -var-file=variables.pkrvars.hcl templates/ubuntu/
```

### Build a Single Template

```bash
# Build only Debian 12
packer build -var-file=variables.pkrvars.hcl -only="debian-12.*" templates/debian/

# Build only Ubuntu 24.04
packer build -var-file=variables.pkrvars.hcl -only="ubuntu-2404.*" templates/ubuntu/
```

### Build All Templates (by OS)

```bash
# Build all Debian templates
packer build -var-file=variables.pkrvars.hcl templates/debian/

# Build all Ubuntu templates
packer build -var-file=variables.pkrvars.hcl templates/ubuntu/
```

### Rebuild Existing Templates

If a template with the same VM ID already exists, Packer will fail by default. Use `--force` to delete and recreate:

```bash
# Force rebuild (deletes existing template first)
packer build --force -var-file=variables.pkrvars.hcl -only="debian-12.*" templates/debian/
```

**WARNING**: `--force` will destroy the existing template VM. Make sure no clones depend on it.

Note: Requires packer-plugin-proxmox >= 1.1.2 (we use >= 1.2.3).

### Override Variables

```bash
packer build \
  -var-file=variables.pkrvars.hcl \
  -var 'vm_cores=4' \
  -var 'vm_memory=4096' \
  -var 'vm_disk_size=50' \
  -only="debian-12.*" \
  templates/debian/
```

Note: `vm_disk_size` is in GB (number), not a string with suffix.

## Template VM IDs

Templates are created with consistent VM IDs (`template_vm_id_start` + offset):

| Template      | Default VM ID | Offset |
|---------------|---------------|--------|
| Debian 11     | 10011         | +11    |
| Debian 12     | 10012         | +12    |
| Debian 13     | 10013         | +13    |
| Ubuntu 20.04  | 12004         | +2004  |
| Ubuntu 22.04  | 12204         | +2204  |
| Ubuntu 24.04  | 12404         | +2404  |

Default `template_vm_id_start` is 10000. Override in `variables.pkrvars.hcl` if needed.

## What's Included in Base Images

### Packages

- QEMU Guest Agent (Proxmox integration)
- Cloud-init (VM customization on clone)
- Essential tools: curl, wget, vim, htop, git, jq
- fail2ban, UFW (installed but not enabled)

### Security Hardening

- SSH hardening (key-only auth, no root login)
- Secure ciphers and key exchange
- Disabled unused filesystems and protocols
- Sysctl tuning for security and performance

### Cloud-init Configuration

- Default user: `cerbonix` (passwordless sudo)
- SSH key injection on clone
- Automatic disk expansion
- Hostname and network configuration

## Cloning a Template

After building, clone via Proxmox:

```bash
# Clone template (example: Debian 12 = VM ID 10012)
qm clone 10012 200 --name my-new-vm --full

# Set cloud-init parameters
qm set 200 --ipconfig0 ip=dhcp
qm set 200 --sshkey ~/.ssh/id_rsa.pub
qm set 200 --ciuser admin

# Start VM
qm start 200
```

Or use Terraform/Ansible for automated provisioning.

## Troubleshooting

### Build hangs at boot

- Check ISO filename matches what's on Proxmox
- Verify preseed/autoinstall syntax
- Check VM console in Proxmox for installation progress

### SSH connection fails

- Increase `ssh_timeout` in variables
- Check VM console for installation progress
- Verify network bridge and DHCP

### Template not created

- Check Proxmox API permissions
- Verify storage pool exists
- Check Proxmox task logs

## Documentation

- `PACKER_CHEATSHEET.md` - Quick command reference
- `PACKER_LEARNING_ROADMAP.md` - Learning guide with explanations

## Maintenance

### Update Plugins

```bash
packer init -upgrade templates/debian/
packer init -upgrade templates/ubuntu/
```

### Rebuild Templates

Rebuild periodically to include security updates:

```bash
packer build \
  -var 'build_version=1.1.0' \
  -var-file=variables.pkrvars.hcl \
  -only="debian-12.*" \
  templates/debian/
```
