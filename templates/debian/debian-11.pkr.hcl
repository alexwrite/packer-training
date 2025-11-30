# Debian 11 (Bullseye) Proxmox Template
# Requires: ../../common.pkr.hcl + common.pkr.hcl
# Run from project root: packer build -var-file=variables.pkrvars.hcl templates/debian/

# ------------------------------------------------------------------------------
# Debian 11 Specific Variable
# ------------------------------------------------------------------------------

variable "debian_11_iso" {
  type        = string
  description = "Debian 11 ISO filename on Proxmox"
  default     = "debian-11.0.0-amd64-netinst.iso"
}

# ------------------------------------------------------------------------------
# Source: Proxmox ISO Builder
# ------------------------------------------------------------------------------

source "proxmox-iso" "debian-11" {
  # Proxmox connection
  proxmox_url              = var.proxmox_url
  node                     = var.proxmox_node
  username                 = var.proxmox_username
  token                    = var.proxmox_token_secret
  insecure_skip_tls_verify = var.proxmox_skip_tls_verify

  # VM identification
  vm_id   = local.debian_vm_ids["11"]
  vm_name = "debian-11-template"
  template_description = "${var.vm_description} - Debian 11 (Bullseye) - Built ${local.build_date} - v${var.build_version}"

  # Boot ISO
  boot_iso {
    iso_file = "${var.iso_storage}:iso/${var.debian_11_iso}"
    unmount  = true
  }

  # Preseed ISO on CD-ROM
  additional_iso_files {
    iso_file         = "${var.iso_storage}:iso/${var.preseed_iso}"
    iso_storage_pool = var.iso_storage
    unmount          = true
  }

  # VM Hardware
  qemu_agent = true
  cores      = var.vm_cores
  memory     = var.vm_memory
  cpu_type   = "host"
  machine    = "q35"
  bios       = "ovmf"

  efi_config {
    efi_storage_pool  = var.storage_pool
    efi_type          = "4m"
    pre_enrolled_keys = false
  }

  # Storage
  scsi_controller = "virtio-scsi-single"

  disks {
    disk_size    = local.vm_disk_size_string
    storage_pool = var.storage_pool
    type         = "scsi"
    format       = "raw"
    discard      = true
    ssd          = true
  }

  # Network
  network_adapters {
    bridge   = var.network_bridge
    model    = "virtio"
    firewall = false
  }

  # Boot command - preseed autoinstall
  boot_wait = "5s"
  boot_command = [
    "<esc><wait>",
    "auto preseed/file=/media/PRESEED/preseed.cfg ",
    "debian-installer/locale=en_US.UTF-8 ",
    "keyboard-configuration/xkb-keymap=us ",
    "netcfg/get_hostname=debian-template ",
    "netcfg/get_domain=local ",
    "fb=false ",
    "debconf/frontend=noninteractive ",
    "console-setup/ask_detect=false ",
    "console-keymaps-at/keymap=us ",
    "grub-installer/bootdev=/dev/sda ",
    "<enter>"
  ]

  # SSH for provisioning
  ssh_username = var.ssh_username
  ssh_password = var.ssh_password
  ssh_timeout  = var.ssh_timeout

  # Cloud-init drive
  cloud_init              = true
  cloud_init_storage_pool = var.storage_pool
}

# ------------------------------------------------------------------------------
# Build Definition
# ------------------------------------------------------------------------------

build {
  name    = "debian-11"
  sources = ["source.proxmox-iso.debian-11"]

  # Wait for system to stabilize
  provisioner "shell" {
    inline = [
      "echo 'Waiting for system to stabilize...'",
      "sleep 10",
      "echo 'System ready for provisioning.'"
    ]
  }

  # Run setup scripts
  provisioner "shell" {
    scripts = [
      "scripts/debian/base.sh",
      "scripts/common/hardening.sh",
      "scripts/common/cloud-init.sh",
      "scripts/common/cleanup.sh"
    ]
    execute_command = "sudo sh -c '{{ .Vars }} {{ .Path }}'"
    env = {
      DEBIAN_FRONTEND = "noninteractive"
    }
  }

  # Manifest output
  post-processor "manifest" {
    output     = "manifests/debian-11-manifest.json"
    strip_path = true
    custom_data = {
      build_version   = var.build_version
      build_timestamp = local.build_timestamp
      os_family       = "debian"
      os_version      = "11"
      os_codename     = "bullseye"
    }
  }
}
