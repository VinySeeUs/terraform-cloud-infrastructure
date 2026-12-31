variable "name_prefix" {
  description = "Start of the VM names to watch"
  type        = string
}

variable "email" {
  description = "Who receives the alerts"
  type        = string
}

variable "cpu_limit" {
  description = "CPU use that fires the alert, from 0 to 1. Adjust to the history of the service"
  type        = number
  default     = 0.8

  validation {
    condition     = var.cpu_limit > 0 && var.cpu_limit < 1
    error_message = "Use a fraction: 0.8 means 80%."
  }
}
