resource "google_compute_address" "public" {
  count = var.public_ip ? 1 : 0

  name   = "${var.name}-ip"
  region = var.region
}

resource "google_compute_instance" "vm" {
  name                = var.name
  zone                = var.zone
  machine_type        = var.machine_type
  tags                = concat(["ssh-iap"], var.tags)
  deletion_protection = var.deletion_protection

  # Allows a change of machine type, by stopping the VM
  allow_stopping_for_update = true

  boot_disk {
    initialize_params {
      image = var.image
      size  = var.disk_size_gb
      type  = var.disk_type
    }
  }

  network_interface {
    subnetwork = var.subnet_id

    # Without this block, the VM has no address on the internet
    dynamic "access_config" {
      for_each = google_compute_address.public
      content {
        nat_ip = access_config.value.address
      }
    }
  }

  # What the VM can do is decided by the roles of this account
  service_account {
    email  = var.service_account_email
    scopes = ["cloud-platform"]
  }

  # Refuses to start with a changed boot program
  shielded_instance_config {
    enable_secure_boot          = true
    enable_vtpm                 = true
    enable_integrity_monitoring = true
  }

  # The script goes here, and not in metadata_startup_script, because a change there would recreate the VM
  metadata = merge(
    {
      enable-oslogin         = "TRUE" # SSH follows the Google account, without loose keys
      block-project-ssh-keys = "TRUE"
      serial-port-enable     = "FALSE"
    },
    var.startup_script == null ? {} : { startup-script = var.startup_script },
  )
}

# SSH permission on this VM only
resource "google_iap_tunnel_instance_iam_member" "admins" {
  for_each = var.admin_members

  zone     = google_compute_instance.vm.zone
  instance = google_compute_instance.vm.name
  role     = "roles/iap.tunnelResourceAccessor"
  member   = each.value
}

resource "google_compute_instance_iam_member" "admins" {
  for_each = var.admin_members

  zone          = google_compute_instance.vm.zone
  instance_name = google_compute_instance.vm.name
  role          = "roles/compute.osAdminLogin"
  member        = each.value
}

# Daily copy of the disk
resource "google_compute_resource_policy" "daily" {
  count = var.snapshot_days > 0 ? 1 : 0

  name   = "${var.name}-daily"
  region = var.region

  snapshot_schedule_policy {
    schedule {
      daily_schedule {
        days_in_cycle = 1
        start_time    = "04:00" # UTC
      }
    }
    retention_policy {
      max_retention_days    = var.snapshot_days
      on_source_disk_delete = "KEEP_AUTO_SNAPSHOTS"
    }
  }
}

resource "google_compute_disk_resource_policy_attachment" "daily" {
  count = var.snapshot_days > 0 ? 1 : 0

  name = google_compute_resource_policy.daily[0].name
  disk = google_compute_instance.vm.name # the boot disk has the name of the VM
  zone = var.zone
}
