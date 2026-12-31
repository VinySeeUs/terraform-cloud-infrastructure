output "name" {
  description = "Bucket name"
  value       = google_storage_bucket.main.name
}

output "url" {
  description = "Bucket address, for gcloud storage"
  value       = google_storage_bucket.main.url
}
