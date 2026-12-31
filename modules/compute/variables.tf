variable "name" {
  description = "VM name"
  type        = string
}

variable "region" {
  description = "Region of the address and of the disk copies"
  type        = string
}

variable "zone" {
  description = "Zone of the VM, inside the region"
  type        = string

  validation {
    condition     = startswith(var.zone, "${var.region}-")
    error_message = "The zone must belong to the region, such as us-central1-a in us-central1."
  }
}

variable "machine_type" {
  description = "Size of the VM"
  type        = string
  default     = "e2-micro"
}

variable "image" {
  description = "Operating system"
  type        = string
  default     = "debian-cloud/debian-13"
}

variable "disk_size_gb" {
  description = "Disk size, in GB"
  type        = number
  default     = 10
}

variable "disk_type" {
  description = "pd-standard (cheaper) or pd-balanced (faster)"
  type        = string
  default     = "pd-standard"
}

variable "subnet_id" {
  description = "Subnet of the VM"
  type        = string
}

variable "tags" {
  description = "Tags used by the firewall: web or app"
  type        = list(string)
  default     = []
}

variable "public_ip" {
  description = "Gives the VM a fixed address on the internet (paid)"
  type        = bool
  default     = false
}

variable "service_account_email" {
  description = "Identity of the VM"
  type        = string
}

variable "admin_members" {
  description = "Who can open SSH on this VM"
  type        = set(string)
  default     = []
}

variable "startup_script" {
  description = "Script that runs when the VM starts"
  type        = string
  default     = null
}

variable "deletion_protection" {
  description = "Refuses to delete the VM until this is turned off"
  type        = bool
  default     = false
}

variable "snapshot_days" {
  description = "Days to keep the daily disk copies (paid). 0: no copies"
  type        = number
  default     = 0
}
