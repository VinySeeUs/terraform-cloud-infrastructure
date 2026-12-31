variable "name_prefix" {
  description = "Start of every resource name"
  type        = string

  validation {
    condition     = length(var.name_prefix) >= 3 && length(var.name_prefix) <= 27
    error_message = "Use 3 to 27 characters: a service account name takes at most 30."
  }
}

variable "project_id" {
  description = "Project where the roles are given"
  type        = string
}

variable "vm_roles" {
  description = "Project roles of the VMs. Keep it short"
  type        = set(string)
  default     = ["roles/logging.logWriter"]

  validation {
    condition     = length(setintersection(var.vm_roles, ["roles/owner", "roles/editor", "roles/viewer"])) == 0
    error_message = "Basic roles are too wide for a VM. Use a specific one."
  }
}

variable "admin_members" {
  description = "Who can open SSH, such as user:name@example.com"
  type        = set(string)
  default     = []
}
