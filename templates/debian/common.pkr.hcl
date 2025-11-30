# Debian-specific Packer configuration
# Requires: ../../common.pkr.hcl (shared variables)
# Run from project root: packer build -var-file=variables.pkrvars.hcl templates/debian/

# ------------------------------------------------------------------------------
# Debian-Specific Variables
# ------------------------------------------------------------------------------

variable "preseed_iso" {
  type        = string
  description = "Preseed ISO filename on Proxmox (for automated Debian install)"
  default     = "preseed.iso"
}

# ------------------------------------------------------------------------------
# Debian Template VM IDs
# Each version gets a unique offset from template_vm_id_start
# ------------------------------------------------------------------------------

locals {
  # Debian version offsets (added to template_vm_id_start)
  # Example: if template_vm_id_start = 10000
  #   Debian 11 = 10011
  #   Debian 12 = 10012
  #   Debian 13 = 10013
  debian_vm_ids = {
    "11" = var.template_vm_id_start + 11
    "12" = var.template_vm_id_start + 12
    "13" = var.template_vm_id_start + 13
  }
}
