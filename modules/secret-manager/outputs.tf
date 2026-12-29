output "secret_id" {
  description = "ID corto del secreto."
  value       = google_secret_manager_secret.this.secret_id
}

output "id" {
  description = "ID completo del secreto (projects/<p>/secrets/<s>)."
  value       = google_secret_manager_secret.this.id
}

output "add_version_command" {
  description = "Comando para cargar el valor (fuera de Terraform, para que no quede en el state)."
  value       = "gcloud secrets versions add ${google_secret_manager_secret.this.secret_id} --project ${var.project_id} --data-file=-"
}
