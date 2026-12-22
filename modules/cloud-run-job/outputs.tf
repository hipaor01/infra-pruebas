output "name" {
  description = "Nombre del Cloud Run Job."
  value       = google_cloud_run_v2_job.this.name
}

output "id" {
  description = "ID completo del job (projects/<p>/locations/<r>/jobs/<n>)."
  value       = google_cloud_run_v2_job.this.id
}
