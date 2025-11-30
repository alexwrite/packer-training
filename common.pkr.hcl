# Common Packer configuration
# Shared across all OS families (Debian, Ubuntu, etc.)
# This file must be symlinked or copied to each template directory

packer {
  required_version = ">= 1.14.0"

  required_plugins {
    proxmox = {
      version = ">= 1.2.3"
      source  = "github.com/hashicorp/proxmox"
    }
  }
}

# ------------------------------------------------------------------------------
# Proxmox Connection Variables
# ------------------------------------------------------------------------------

variable "proxmox_url" {
  type        = string
  description = "Proxmox API URL (e.g., https://proxmox.example.com:8006/api2/json)"

  validation {
    condition     = can(regex("^https?://", var.proxmox_url))
    error_message = "The proxmox_url must start with http:// or https://."
  }
}

variable "proxmox_node" {
  type        = string
  description = "Proxmox node name where templates will be created"

  validation {
    condition     = length(var.proxmox_node) > 0
    error_message = "The proxmox_node cannot be empty."
  }
}

variable "proxmox_username" {
  type        = string
  description = "Proxmox API username (format: user@realm!token-name)"

  validation {
    condition     = can(regex("^.+@.+!.+$", var.proxmox_username))
    error_message = "The proxmox_username must be in format: user@realm!token-name."
  }
}

variable "proxmox_token_secret" {
  type        = string
  description = "Proxmox API token secret (UUID format)"
  sensitive   = true
}

variable "proxmox_skip_tls_verify" {
  type        = bool
  description = "Skip TLS certificate verification (set true for self-signed certs)"
  default     = false
}

# ------------------------------------------------------------------------------
# Storage and Network Variables
# ------------------------------------------------------------------------------

variable "storage_pool" {
  type        = string
  description = "Proxmox storage pool for VM disks and EFI"
  default     = "local-lvm"
}

variable "network_bridge" {
  type        = string
  description = "Proxmox network bridge for VM network adapter"
  default     = "vmbr0"
}

variable "iso_storage" {
  type        = string
  description = "Proxmox storage for ISO files (must support 'iso' content type)"
  default     = "local"
}

# ------------------------------------------------------------------------------
# VM Hardware Variables
# ------------------------------------------------------------------------------

variable "vm_cores" {
  type        = number
  description = "Number of CPU cores for the template VM"
  default     = 2

  validation {
    condition     = var.vm_cores >= 1 && var.vm_cores <= 128
    error_message = "The vm_cores must be between 1 and 128."
  }
}

variable "vm_memory" {
  type        = number
  description = "Memory in MB for the template VM"
  default     = 2048

  validation {
    condition     = var.vm_memory >= 512 && var.vm_memory <= 65536
    error_message = "The vm_memory must be between 512 and 65536 MB."
  }
}

variable "vm_disk_size" {
  type        = number
  description = "Disk size in GB for the template VM"
  default     = 25

  validation {
    condition     = var.vm_disk_size >= 8 && var.vm_disk_size <= 2048
    error_message = "The vm_disk_size must be between 8 and 2048 GB."
  }
}

variable "vm_description" {
  type        = string
  description = "Description displayed in Proxmox for the template"
  default     = "Packer-built template"
}

# ------------------------------------------------------------------------------
# Template VM ID
# ------------------------------------------------------------------------------

variable "template_vm_id_start" {
  type        = number
  description = "Starting VM ID for templates (templates will use IDs from this value)"
  default     = 10000

  validation {
    condition     = var.template_vm_id_start >= 100 && var.template_vm_id_start <= 999999999
    error_message = "The template_vm_id_start must be between 100 and 999999999."
  }
}

# ------------------------------------------------------------------------------
# SSH Provisioning Variables
# ------------------------------------------------------------------------------

variable "ssh_username" {
  type        = string
  description = "SSH username for Packer provisioning (created during install)"
  default     = "packer"
}

variable "ssh_password" {
  type        = string
  description = "SSH password for Packer provisioning (temporary, removed after build)"
  default     = "packer"
  sensitive   = true
}

variable "ssh_timeout" {
  type        = string
  description = "SSH connection timeout (format: 30m, 1h)"
  default     = "45m"

  validation {
    condition     = can(regex("^[0-9]+[mh]$", var.ssh_timeout))
    error_message = "The ssh_timeout must be in format: 30m or 1h."
  }
}

# ------------------------------------------------------------------------------
# Build Metadata
# ------------------------------------------------------------------------------

variable "build_version" {
  type        = string
  description = "Version tag for this build (e.g., 1.0.0)"
  default     = "1.0.0"

  validation {
    condition     = can(regex("^[0-9]+\\.[0-9]+\\.[0-9]+", var.build_version))
    error_message = "The build_version must follow semver format (e.g., 1.0.0)."
  }
}

# ------------------------------------------------------------------------------
# Local Variables (computed)
# ------------------------------------------------------------------------------

locals {
  # Timestamps for build tracking
  build_timestamp = formatdate("YYYYMMDD-hhmmss", timestamp())
  build_date      = formatdate("YYYY-MM-DD", timestamp())

  # Disk size with unit suffix for Proxmox
  vm_disk_size_string = "${var.vm_disk_size}G"
}
