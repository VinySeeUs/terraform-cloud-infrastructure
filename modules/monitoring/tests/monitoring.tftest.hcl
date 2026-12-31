mock_provider "google" {}

variables {
  name_prefix = "test-prod"
  email       = "alerts@example.com"
}

run "watches_only_this_environment" {
  command = plan
  assert {
    condition     = strcontains(google_monitoring_alert_policy.cpu.conditions[0].condition_threshold[0].filter, "starts_with(\"test-prod-\")")
    error_message = "The alert must not mix environments."
  }
}

run "refuses_80_instead_of_0_8" {
  command = plan
  variables {
    cpu_limit = 80
  }
  expect_failures = [var.cpu_limit]
}
