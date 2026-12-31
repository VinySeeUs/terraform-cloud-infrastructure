mock_provider "google" {}

variables {
  name     = "test-bucket"
  location = "us-central1"
}

run "private_and_recoverable" {
  command = plan
  assert {
    condition     = google_storage_bucket.main.public_access_prevention == "enforced" && google_storage_bucket.main.uniform_bucket_level_access
    error_message = "The bucket must never be public."
  }
  assert {
    condition     = google_storage_bucket.main.versioning[0].enabled && !google_storage_bucket.main.force_destroy
    error_message = "Files must survive a mistake."
  }
}

run "refuses_everyone" {
  command = plan
  variables {
    readers = { public = "allUsers" }
  }
  expect_failures = [var.readers]
}
