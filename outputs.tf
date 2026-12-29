output "ci_deployer_service_account_email" {
  description = "Email de la service account de CI/CD (push al registry y despliegue del job)."
  value       = google_service_account.ci_deployer.email
}

output "docker_repository_url" {
  description = "Prefijo para taggear/pushear imágenes: <url>/<imagen>:<tag>."
  value       = module.docker_registry.repository_url
}

output "cloud_run_prueba_name" {
  description = "Nombre del Cloud Run Job."
  value       = module.cloud_run_prueba.name
}

output "cloud_run_prueba_runtime_service_account_email" {
  description = "Email de la service account de ejecución del Cloud Run Job."
  value       = google_service_account.cloud_run_prueba_runtime.email
}

output "vpc_network_self_link" {
  description = "Self link de la VPC; úsalo como peer_network en el Terraform del proyecto de la BD."
  value       = module.vpc.network_self_link
}

output "vpc_subnet_cidr" {
  description = "CIDR de la subred del Cloud Run; úsalo como origen en el firewall del proyecto de la BD."
  value       = var.vpc_subnet_cidr
}

output "db_credentials_add_version_command" {
  description = "Comando para cargar el valor del secreto de credenciales de la BD (fuera de Terraform)."
  value       = module.db_credentials_secret.add_version_command
}
