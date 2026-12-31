output "app_internal_ip" {
  description = "Address of the app inside the VPC"
  value       = module.app.internal_ip
}

output "app_ssh" {
  description = "Command to open SSH on the app"
  value       = module.app.ssh_command
}

output "bucket" {
  description = "File bucket"
  value       = module.files.url
}

output "web_url" {
  description = "Address of the site"
  value       = "http://${module.web.public_ip}"
}

output "web_ssh" {
  description = "Command to open SSH on the web VM"
  value       = module.web.ssh_command
}
