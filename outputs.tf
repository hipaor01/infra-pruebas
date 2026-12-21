output "docker_repository_url" {
  description = "Prefijo para taggear/pushear imágenes: <url>/<imagen>:<tag>."
  value       = module.docker_registry.repository_url
}
