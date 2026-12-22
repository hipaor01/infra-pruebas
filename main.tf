terraform {
  required_version = ">= 1.5.0"

  # Configuración parcial: el bucket se pasa con
  # `terraform init -backend-config="bucket=<bucket>"` (lo hace el pipeline).
  backend "gcs" {
    prefix = "infra-pruebas"
  }

  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 6.0"
    }
  }
}

provider "google" {
  project = var.project_id
  region  = var.region
}

# Service account con permiso de escritura (push) solo sobre el repositorio Docker.
# No se crean claves JSON: se usa por impersonación / Workload Identity.
resource "google_service_account" "docker_writer" {
  project      = var.project_id
  account_id   = var.docker_writer_account_id
  display_name = "Escritura en Artifact Registry (${var.repository_id})"
}

locals {
  # Se construye con valores conocidos en el plan (y no con
  # google_service_account.docker_writer.member) porque el módulo usa for_each
  # sobre writer_members, que no admite valores desconocidos hasta el apply.
  docker_writer_member = "serviceAccount:${var.docker_writer_account_id}@${var.project_id}.iam.gserviceaccount.com"

  # projects/<n>/locations/global/workloadIdentityPools/<pool> (sin /providers/...)
  workload_identity_pool = regex("^(.+)/providers/[^/]+$", var.workload_identity_provider)[0]
}

# Permite que los repositorios de GitHub indicados (vía OIDC, sin claves) actúen
# como la service account docker_writer. El pool y el provider los crea
# scripts/bootstrap.sh; el provider solo restringe por owner, y la restricción
# por repositorio se hace aquí.
resource "google_service_account_iam_member" "docker_writer_github" {
  for_each = toset(var.docker_writer_github_repos)

  service_account_id = google_service_account.docker_writer.name
  role               = "roles/iam.workloadIdentityUser"
  member             = "principalSet://iam.googleapis.com/${local.workload_identity_pool}/attribute.repository/${each.value}"
}

module "docker_registry" {
  source = "./modules/artifact-registry"

  project_id    = var.project_id
  region        = var.region
  repository_id = var.repository_id
  description   = "Repositorio de imágenes Docker"
  labels        = var.labels

  writer_members = concat(var.writer_members, [local.docker_writer_member])
  reader_members = var.reader_members

  # El binding de IAM requiere que la service account ya exista.
  depends_on = [google_service_account.docker_writer]
}

# Service account con la que se ejecuta el Cloud Run Job. Es distinta de
# docker_writer (identidad de CI) a propósito: sin permisos propios más allá de
# los que se le concedan explícitamente. Quien lance el job (p. ej. Cloud
# Scheduler) usará otra identidad, vía cloud_run_prueba_invoker_members.
resource "google_service_account" "cloud_run_prueba_runtime" {
  project      = var.project_id
  account_id   = var.cloud_run_prueba_runtime_account_id
  display_name = "Ejecución de Cloud Run prueba (${var.cloud_run_prueba_name})"
}

module "cloud_run_prueba" {
  source = "./modules/cloud-run-job"

  project_id            = var.project_id
  region                = var.region
  name                  = var.cloud_run_prueba_name
  image                 = "${module.docker_registry.repository_url}/${var.cloud_run_prueba_image_name}:${var.cloud_run_prueba_image_tag}"
  service_account_email = google_service_account.cloud_run_prueba_runtime.email
  labels                = var.labels

  invoker_members = var.cloud_run_prueba_invoker_members
}
