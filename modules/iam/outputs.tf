output "vm_email" {
  description = "Service account used by the VMs"
  value       = google_service_account.vm.email
}

output "vm_member" {
  description = "The same account, in the format IAM uses"
  value       = google_service_account.vm.member
}
