output "name" {
  description = "VM name"
  value       = google_compute_instance.vm.name
}

output "internal_ip" {
  description = "Address inside the VPC"
  value       = google_compute_instance.vm.network_interface[0].network_ip
}

output "public_ip" {
  description = "Address on the internet, or null"
  value       = one(google_compute_address.public[*].address)
}

output "ssh_command" {
  description = "Opens SSH through IAP"
  value       = "gcloud compute ssh ${google_compute_instance.vm.name} --zone ${google_compute_instance.vm.zone} --tunnel-through-iap"
}
