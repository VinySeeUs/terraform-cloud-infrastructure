output "state_bucket" {
  description = "Put this name in environments/*/gcs.tfbackend"
  value       = google_storage_bucket.state.name
}
