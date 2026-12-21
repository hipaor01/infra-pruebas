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

module "docker_registry" {
  source = "./modules/artifact-registry"

  project_id    = var.project_id
  region        = var.region
  repository_id = var.repository_id
  description   = "Repositorio de imágenes Docker"
  labels        = var.labels

  writer_members = var.writer_members
  reader_members = var.reader_members
}
