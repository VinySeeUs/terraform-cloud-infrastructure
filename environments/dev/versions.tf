terraform {
  required_version = ">= 1.10"

  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 8.12"
    }
  }

  # Bucket name comes from gcs.tfbackend, which stays outside Git
  backend "gcs" {
    prefix = "dev"
  }
}

provider "google" {
  project = var.project_id
  region  = var.region

  default_labels = {
    project     = var.name
    environment = "dev"
    managed_by  = "terraform"
  }
}
