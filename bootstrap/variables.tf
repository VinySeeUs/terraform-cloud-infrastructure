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
