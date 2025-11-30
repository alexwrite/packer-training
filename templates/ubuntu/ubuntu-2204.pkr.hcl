# Ubuntu 22.04 LTS (Jammy Jellyfish) Proxmox Template
# Requires: ../../common.pkr.hcl + common.pkr.hcl
# Run from project root: packer build -var-file=variables.pkrvars.hcl templates/ubuntu/

# ------------------------------------------------------------------------------
# Ubuntu 22.04 Specific Variable
# ------------------------------------------------------------------------------

variable "ubuntu_2204_iso" {
  type        = string
  description = "Ubuntu 22.04 ISO filename on Proxmox"
  default     = "ubuntu-22.04.5-live-server-amd64.iso"
}

# ------------------------------------------------------------------------------
# Source: Proxmox ISO Builder
# ------------------------------------------------------------------------------

source "proxmox-iso" "ubuntu-2204" {
  # Proxmox connection
  proxmox_url              = var.proxmox_url
  node                     = var.proxmox_node
  username                 = var.proxmox_username
  token                    = var.proxmox_token_secret
  insecure_skip_tls_verify = var.proxmox_skip_tls_verify

  # VM identification
  vm_id   = local.ubuntu_vm_ids["2204"]
  vm_name = "ubuntu-2204-template"
  template_description = "${var.vm_description} - Ubuntu 22.04 LTS (Jammy Jellyfish) - Built ${local.build_date} - v${var.build_version}"

  # Boot ISO
  boot_iso {
    iso_file = "${var.iso_storage}:iso/${var.ubuntu_2204_iso}"
    unmount  = true
  }

  # Autoinstall ISO on CD-ROM
  additional_iso_files {
    iso_file         = "${var.iso_storage}:iso/${var.cidata_iso}"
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

  # Boot command - GRUB method for autoinstall
  boot_wait = "5s"
  boot_command = [
    "c<wait>",
    "linux /casper/vmlinuz autoinstall ds=nocloud ---<enter><wait>",
    "initrd /casper/initrd<enter><wait>",
    "boot<enter>"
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
  name    = "ubuntu-2204"
  sources = ["source.proxmox-iso.ubuntu-2204"]

  # Wait for cloud-init to complete
  provisioner "shell" {
    inline = [
      "echo 'Waiting for cloud-init to complete...'",
      "sudo cloud-init status --wait || true",
      "echo 'Cloud-init finished.'"
    ]
    timeout = "15m"
  }

  # Run setup scripts
  provisioner "shell" {
    scripts = [
      "scripts/ubuntu/base.sh",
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
    output     = "manifests/ubuntu-2204-manifest.json"
    strip_path = true
    custom_data = {
      build_version   = var.build_version
      build_timestamp = local.build_timestamp
      os_family       = "ubuntu"
      os_version      = "22.04"
      os_codename     = "jammy"
    }
  }
}
