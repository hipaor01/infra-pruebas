output "repository_id" {
  description = "ID del repositorio creado."
  value       = google_artifact_registry_repository.this.repository_id
}

output "repository_url" {
  description = "Prefijo para taggear/pushear imágenes Docker: <url>/<imagen>:<tag>."
  value       = "${google_artifact_registry_repository.this.location}-docker.pkg.dev/${var.project_id}/${google_artifact_registry_repository.this.repository_id}"
}
