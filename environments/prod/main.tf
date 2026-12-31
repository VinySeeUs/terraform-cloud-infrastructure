# Production example: a public web VM in front of a private app VM, with protection against deletion,
# daily disk copies and an alert. This environment has a cost.
locals {
  prefix = "${var.name}-prod"
}

module "networking" {
  source = "../../modules/networking"

  name_prefix       = local.prefix
  region            = var.region
  public_cidr       = "10.20.1.0/24"
  private_cidr      = "10.20.2.0/24"
  web_source_ranges = var.web_source_ranges
  enable_nat        = true
  flow_logs         = true
}

module "iam" {
  source = "../../modules/iam"

  name_prefix   = local.prefix
  project_id    = var.project_id
  admin_members = var.admin_members
}

module "files" {
  source = "../../modules/storage"

  name             = "${var.project_id}-${local.prefix}-files"
  location         = var.region
  old_version_days = 90
  readers          = { vms = module.iam.vm_member }
}

module "web" {
  source = "../../modules/compute"

  name                  = "${local.prefix}-web"
  region                = var.region
  zone                  = var.zone
  machine_type          = "e2-small"
  disk_type             = "pd-balanced"
  subnet_id             = module.networking.public_subnet_id
  public_ip             = true
  service_account_email = module.iam.vm_email
  admin_members         = var.admin_members
  tags                  = ["web"]
  startup_script        = file("${path.module}/web-startup.sh")
  deletion_protection   = true
  snapshot_days         = 7
}

module "app" {
  source = "../../modules/compute"

  name                  = "${local.prefix}-app"
  region                = var.region
  zone                  = var.zone
  machine_type          = "e2-small"
  disk_type             = "pd-balanced"
  subnet_id             = module.networking.private_subnet_id
  service_account_email = module.iam.vm_email
  admin_members         = var.admin_members
  tags                  = ["app"]
  deletion_protection   = true
  snapshot_days         = 7
}

module "monitoring" {
  source = "../../modules/monitoring"
  count  = var.alert_email == "" ? 0 : 1

  name_prefix = local.prefix
  email       = var.alert_email
}
