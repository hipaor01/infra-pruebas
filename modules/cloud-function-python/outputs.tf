output "name" {
  description = "Nombre de la Cloud Function."
  value       = google_cloudfunctions2_function.this.name
}

output "uri" {
  description = "URL HTTPS de la función."
  value       = google_cloudfunctions2_function.this.service_config[0].uri
}
