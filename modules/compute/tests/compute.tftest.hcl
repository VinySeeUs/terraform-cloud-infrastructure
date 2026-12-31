mock_provider "google" {}

variables {
  name                  = "test-vm"
  region                = "us-central1"
  zone                  = "us-central1-a"
  subnet_id             = "projects/test-project/regions/us-central1/subnetworks/private"
  service_account_email = "vm@test-project.iam.gserviceaccount.com"
}

run "private_by_default" {
  command = plan
  assert {
    condition     = length(google_compute_instance.vm.network_interface[0].access_config) == 0 && length(google_compute_address.public) == 0
    error_message = "A VM must not get an internet address unless asked."
  }
  assert {
    condition     = google_compute_instance.vm.metadata["enable-oslogin"] == "TRUE" && google_compute_instance.vm.metadata["block-project-ssh-keys"] == "TRUE"
    error_message = "SSH must follow the Google account."
  }
  assert {
    condition     = google_compute_instance.vm.shielded_instance_config[0].enable_secure_boot
    error_message = "Secure boot must be on."
  }
  assert {
    condition     = length(google_compute_resource_policy.daily) == 0
    error_message = "Disk copies have a cost and must be a choice."
  }
}

run "public_when_asked" {
  command = plan
  variables {
    public_ip     = true
    snapshot_days = 7
  }
  assert {
    condition     = length(google_compute_instance.vm.network_interface[0].access_config) == 1
    error_message = "The address was asked for."
  }
  assert {
    condition     = google_compute_resource_policy.daily[0].snapshot_schedule_policy[0].retention_policy[0].max_retention_days == 7
    error_message = "Copies must be kept for the given days."
  }
}

run "refuses_a_zone_of_another_region" {
  command = plan
  variables {
    zone = "europe-west1-b"
  }
  expect_failures = [var.zone]
}
