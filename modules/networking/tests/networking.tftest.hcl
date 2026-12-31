mock_provider "google" {}

variables {
  name_prefix  = "test"
  region       = "us-central1"
  public_cidr  = "10.0.1.0/24"
  private_cidr = "10.0.2.0/24"
}

run "closed_by_default" {
  command = plan

  assert {
    condition     = length(google_compute_firewall.web) == 0
    error_message = "Port 80 must stay closed until someone says who can use it."
  }
  assert {
    condition     = google_compute_firewall.ssh_iap.source_ranges == toset(["35.235.240.0/20"])
    error_message = "SSH must be reachable only through IAP."
  }
  assert {
    condition     = google_compute_firewall.web_to_app.source_tags == toset(["web"]) && google_compute_firewall.web_to_app.target_tags == toset(["app"])
    error_message = "The app must answer only to the web tier."
  }
  assert {
    condition     = length(google_compute_router_nat.nat) == 0
    error_message = "NAT has a cost and must be a choice."
  }
  assert {
    condition     = !google_compute_network.main.auto_create_subnetworks
    error_message = "Only the declared subnets may exist."
  }
}

run "opens_only_what_was_asked" {
  command = plan
  variables {
    web_source_ranges = ["203.0.113.0/24"]
    enable_nat        = true
  }

  assert {
    condition     = google_compute_firewall.web[0].source_ranges == toset(["203.0.113.0/24"]) && google_compute_firewall.web[0].target_tags == toset(["web"])
    error_message = "Port 80 must follow the given ranges and reach only web VMs."
  }
  assert {
    condition     = length(google_compute_router_nat.nat) == 1
    error_message = "NAT was asked for."
  }
}

run "refuses_a_bad_range" {
  command = plan
  variables {
    public_cidr = "10.0.1"
  }
  expect_failures = [var.public_cidr]
}
