resource "google_compute_network" "main" {
  name                    = "${var.name_prefix}-vpc"
  auto_create_subnetworks = false # only the subnets below exist
  routing_mode            = "REGIONAL"
}

# In Google Cloud, a subnet is not public or private by itself. What makes a VM
# public is having an external address and a firewall rule that lets traffic in.
resource "google_compute_subnetwork" "public" {
  name          = "${var.name_prefix}-public"
  network       = google_compute_network.main.id
  region        = var.region
  ip_cidr_range = var.public_cidr
}

resource "google_compute_subnetwork" "private" {
  name                     = "${var.name_prefix}-private"
  network                  = google_compute_network.main.id
  region                   = var.region
  ip_cidr_range            = var.private_cidr
  private_ip_google_access = true # reaches Google APIs without an external address

  dynamic "log_config" {
    for_each = var.flow_logs ? [1] : []
    content {
      aggregation_interval = "INTERVAL_10_MIN"
      flow_sampling        = 0.1
      metadata             = "INCLUDE_ALL_METADATA"
    }
  }
}

# Google Cloud already denies all incoming traffic. The rules below are the only exceptions.

# SSH only through Identity-Aware Proxy, which checks the Google account first
resource "google_compute_firewall" "ssh_iap" {
  name          = "${var.name_prefix}-allow-ssh-iap"
  network       = google_compute_network.main.id
  direction     = "INGRESS"
  source_ranges = ["35.235.240.0/20"] # published by Google for IAP
  target_tags   = ["ssh-iap"]

  allow {
    protocol = "tcp"
    ports    = ["22"]
  }
}

resource "google_compute_firewall" "web" {
  count = length(var.web_source_ranges) > 0 ? 1 : 0

  name          = "${var.name_prefix}-allow-web"
  network       = google_compute_network.main.id
  direction     = "INGRESS"
  source_ranges = var.web_source_ranges
  target_tags   = ["web"]

  allow {
    protocol = "tcp"
    ports    = ["80"]
  }
}

# The app answers only to the web tier
resource "google_compute_firewall" "web_to_app" {
  name        = "${var.name_prefix}-allow-web-to-app"
  network     = google_compute_network.main.id
  direction   = "INGRESS"
  source_tags = ["web"]
  target_tags = ["app"]

  allow {
    protocol = "tcp"
    ports    = [tostring(var.app_port)]
  }
}

# Lets private VMs download updates without being reachable from outside. It has a cost.
resource "google_compute_router" "nat" {
  count = var.enable_nat ? 1 : 0

  name    = "${var.name_prefix}-router"
  network = google_compute_network.main.id
  region  = var.region
}

resource "google_compute_router_nat" "nat" {
  count = var.enable_nat ? 1 : 0

  name                               = "${var.name_prefix}-nat"
  router                             = google_compute_router.nat[0].name
  region                             = var.region
  nat_ip_allocate_option             = "AUTO_ONLY"
  source_subnetwork_ip_ranges_to_nat = "LIST_OF_SUBNETWORKS"

  subnetwork {
    name                    = google_compute_subnetwork.private.id
    source_ip_ranges_to_nat = ["ALL_IP_RANGES"]
  }

  log_config {
    enable = true
    filter = "ERRORS_ONLY"
  }
}
