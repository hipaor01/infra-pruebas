output "name" {
  description = "Nombre del Cloud Scheduler job."
  value       = google_cloud_scheduler_job.this.name
}

output "id" {
  description = "ID completo del job (projects/<p>/locations/<r>/jobs/<n>)."
  value       = google_cloud_scheduler_job.this.id
}
