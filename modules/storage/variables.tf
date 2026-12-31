variable "name" {
  description = "Bucket name, unique in all of Google Cloud"
  type        = string
}

variable "location" {
  description = "Region of the bucket"
  type        = string
}

variable "old_version_days" {
  description = "Days to keep replaced or deleted files"
  type        = number
  default     = 30
}

variable "force_destroy" {
  description = "Lets terraform destroy erase a bucket that still has files"
  type        = bool
  default     = false
}

variable "readers" {
  description = "Who can read the files: a label of your choice => IAM member"
  type        = map(string)
  default     = {}

  validation {
    condition     = length(setintersection(values(var.readers), ["allUsers", "allAuthenticatedUsers"])) == 0
    error_message = "This bucket is private and cannot be opened to everyone."
  }
}
