variable "name_prefix" {
  description = "Start of every resource name, such as portfolio-dev"
  type        = string
}

variable "region" {
  description = "Region of the subnets"
  type        = string
}

variable "public_cidr" {
  description = "Address range of the public subnet"
  type        = string

  validation {
    condition     = can(cidrhost(var.public_cidr, 0))
    error_message = "Use a range such as 10.10.1.0/24."
  }
}

variable "private_cidr" {
  description = "Address range of the private subnet"
  type        = string

  validation {
    condition     = can(cidrhost(var.private_cidr, 0))
    error_message = "Use a range such as 10.10.2.0/24."
  }
}

variable "web_source_ranges" {
  description = "Who can open port 80 of the web VMs. Empty: nobody"
  type        = list(string)
  default     = []
}

variable "app_port" {
  description = "Port where the app answers the web tier"
  type        = number
  default     = 8080
}

variable "enable_nat" {
  description = "Gives private VMs a way out to the internet (paid)"
  type        = bool
  default     = false
}

variable "flow_logs" {
  description = "Records a sample of the private subnet traffic (paid above the free quota)"
  type        = bool
  default     = false
}
