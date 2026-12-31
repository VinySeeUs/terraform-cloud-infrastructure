# Development: one small private VM. No internet address, NAT, copies or alerts, to cost as little as possible.
locals {
  prefix = "${var.name}-dev"
}

module "networking" {
  source = "../../modules/networking"

  name_prefix  = local.prefix
  region       = var.region
  public_cidr  = "10.10.1.0/24"
  private_cidr = "10.10.2.0/24"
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
  old_version_days = 7
  force_destroy    = true # test files can go away with the environment
  readers          = { vms = module.iam.vm_member }
}

module "app" {
  source = "../../modules/compute"

  name                  = "${local.prefix}-app"
  region                = var.region
  zone                  = var.zone
  subnet_id             = module.networking.private_subnet_id
  service_account_email = module.iam.vm_email
  admin_members         = var.admin_members
  tags                  = ["app"]
}
