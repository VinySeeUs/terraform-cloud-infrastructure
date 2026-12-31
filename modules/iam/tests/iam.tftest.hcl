mock_provider "google" {}

variables {
  name_prefix = "test-dev"
  project_id  = "test-project"
}

run "vm_only_writes_logs" {
  command = plan
  assert {
    condition     = keys(google_project_iam_member.vm) == ["roles/logging.logWriter"]
    error_message = "By default, the VM may only write logs."
  }
}

run "refuses_wide_roles" {
  command = plan
  variables {
    vm_roles = ["roles/editor"]
  }
  expect_failures = [var.vm_roles]
}
