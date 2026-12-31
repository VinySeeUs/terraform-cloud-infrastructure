variable "project_id" {
  description = "Google Cloud project ID"
  type        = string

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{4,28}[a-z0-9]$", var.project_id))
    error_message = "Use the project ID (6 to 30 lowercase letters, digits or hyphens), not its name or number."
  }
}

variable "region" {
  description = "Region of the resources"
  type        = string
  default     = "us-central1"
}

variable "zone" {
  description = "Zone of the VMs"
  type        = string
  default     = "us-central1-a"
}

variable "name" {
  description = "Start of every resource name"
  type        = string
  default     = "portfolio"
}

variable "admin_members" {
  description = "Who can open SSH, such as user:name@example.com"
  type        = set(string)
  default     = []
}

variable "web_source_ranges" {
  description = "Who can open the site. Use 0.0.0.0/0 only when it is ready for everyone"
  type        = list(string)
  default     = []
}

variable "alert_email" {
  description = "Who receives the CPU alert. Empty: no alert"
  type        = string
  default     = ""
}
