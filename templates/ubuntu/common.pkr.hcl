# Ubuntu-specific Packer configuration
# Requires: ../../common.pkr.hcl (shared variables)
# Run from project root: packer build -var-file=variables.pkrvars.hcl templates/ubuntu/

# ------------------------------------------------------------------------------
# Ubuntu-Specific Variables
# ------------------------------------------------------------------------------

variable "cidata_iso" {
  type        = string
  description = "Cloud-init autoinstall ISO filename on Proxmox (for automated Ubuntu install)"
  default     = "cidata.iso"
}

# ------------------------------------------------------------------------------
# Ubuntu Template VM IDs
# Each version gets a unique offset from template_vm_id_start
# ------------------------------------------------------------------------------

locals {
  # Ubuntu version offsets (added to template_vm_id_start)
  # Uses version number without dots for readability
  # Example: if template_vm_id_start = 10000
  #   Ubuntu 20.04 = 12004
  #   Ubuntu 22.04 = 12204
  #   Ubuntu 24.04 = 12404
  ubuntu_vm_ids = {
    "2004" = var.template_vm_id_start + 2004
    "2204" = var.template_vm_id_start + 2204
    "2404" = var.template_vm_id_start + 2404
  }
}
