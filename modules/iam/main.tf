# Each VM uses this identity instead of the default one, which can be Editor of the whole project
resource "google_service_account" "vm" {
  account_id   = "${var.name_prefix}-vm"
  display_name = "VMs of ${var.name_prefix}"
}

# "member" adds a permission without removing the ones other people gave
resource "google_project_iam_member" "vm" {
  for_each = var.vm_roles

  project = var.project_id
  role    = each.value
  member  = google_service_account.vm.member
}

# Needed to open SSH on a VM that uses this identity
resource "google_service_account_iam_member" "admins" {
  for_each = var.admin_members

  service_account_id = google_service_account.vm.name
  role               = "roles/iam.serviceAccountUser"
  member             = each.value
}
