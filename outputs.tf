output "docker_writer_service_account_email" {
  description = "Email de la service account con permiso de escritura en el registry."
  value       = google_service_account.docker_writer.email
}

output "docker_repository_url" {
  description = "Prefijo para taggear/pushear imágenes: <url>/<imagen>:<tag>."
  value       = module.docker_registry.repository_url
}
