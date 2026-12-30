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

# Service account de CI/CD del repositorio de la aplicación: publica imágenes en
# el repositorio Docker y despliega el Cloud Run Job (ver permisos más abajo).
# No se crean claves JSON: se usa por impersonación / Workload Identity.
# El account_id conserva el valor histórico (docker-images-writer) para no
# recrear la service account ni romper la configuración del repo de la aplicación.
resource "google_service_account" "ci_deployer" {
  project      = var.project_id
  account_id   = var.ci_deployer_account_id
  display_name = "CI/CD: push a Artifact Registry (${var.repository_id}) y despliegue de Cloud Run"
}

# Renombrado de docker_writer a ci_deployer: no recrea ningún recurso.
moved {
  from = google_service_account.docker_writer
  to   = google_service_account.ci_deployer
}

moved {
  from = google_service_account_iam_member.docker_writer_github
  to   = google_service_account_iam_member.ci_deployer_github
}

locals {
  # Se construye con valores conocidos en el plan (y no con
  # google_service_account.ci_deployer.member) porque el módulo usa for_each
  # sobre writer_members, que no admite valores desconocidos hasta el apply.
  ci_deployer_member = "serviceAccount:${var.ci_deployer_account_id}@${var.project_id}.iam.gserviceaccount.com"

  # Idem para la SA del scheduler (se usa en invoker_members de la función, que es for_each).
  cloud_scheduler_prueba_member = "serviceAccount:${var.cloud_scheduler_prueba_account_id}@${var.project_id}.iam.gserviceaccount.com"

  # projects/<n>/locations/global/workloadIdentityPools/<pool> (sin /providers/...)
  workload_identity_pool = regex("^(.+)/providers/[^/]+$", var.workload_identity_provider)[0]
}

# Permite que los repositorios de GitHub indicados (vía OIDC, sin claves) actúen
# como la service account ci_deployer. El pool y el provider los crea
# scripts/bootstrap.sh; el provider solo restringe por owner, y la restricción
# por repositorio se hace aquí.
resource "google_service_account_iam_member" "ci_deployer_github" {
  for_each = toset(var.ci_deployer_github_repos)

  service_account_id = google_service_account.ci_deployer.name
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

  writer_members = concat(var.writer_members, [local.ci_deployer_member])
  reader_members = var.reader_members

  # El binding de IAM requiere que la service account ya exista.
  depends_on = [google_service_account.ci_deployer]
}

# VPC custom (no la default) para que el Cloud Run alcance por IP privada
# recursos de otros proyectos vía peering. El otro extremo del peering se crea
# en el Terraform del proyecto de la BD.
module "vpc" {
  source = "./modules/vpc-network"

  project_id  = var.project_id
  region      = var.region
  name        = var.vpc_name
  subnet_name = var.vpc_subnet_name
  subnet_cidr = var.vpc_subnet_cidr
  peerings    = var.vpc_peer_networks
}

# Service account con la que se ejecuta el Cloud Run Job. Es distinta de
# ci_deployer (identidad de CI) a propósito: sin permisos propios más allá de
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

  # El scheduler ya no lanza el job directamente: lo hace la Cloud Function.
  invoker_members = var.cloud_run_prueba_invoker_members

  # El pipeline de la aplicación actualiza la imagen y el entorno del job.
  developer_members = [local.ci_deployer_member]
}

# Avisa por correo de los logs con severidad ERROR o superior.
module "log_alerts" {
  source = "./modules/log-alerts"

  project_id      = var.project_id
  email_addresses = var.alert_email_addresses
  labels          = var.labels

  alerts = {
    "prueba-error" = {
      display_name = "Cloud Run Job ${var.cloud_run_prueba_name}: logs con error"
      filter = join(" AND ", [
        "resource.type=\"cloud_run_job\"",
        "resource.labels.job_name=\"${module.cloud_run_prueba.name}\"",
        "resource.labels.location=\"${var.region}\"",
        "severity>=ERROR",
      ])
    }
  }
}

# Service account de la Cloud Function que lanza el Cloud Run Job prueba pasándole
# FECHA_PROCESO. Solo tiene permisos sobre ese job.
resource "google_service_account" "cloud_function_lanzador" {
  project      = var.project_id
  account_id   = var.cloud_function_lanzador_account_id
  display_name = "Cloud Function que lanza el Cloud Run Job ${var.cloud_run_prueba_name}"
}

# Lanzar el job con overrides de entorno requiere run.jobs.runWithOverrides:
# lo incluye run.developer, no run.invoker.
resource "google_cloud_run_v2_job_iam_member" "lanzador_prueba" {
  project  = var.project_id
  location = var.region
  name     = module.cloud_run_prueba.name
  role     = "roles/run.developer"
  member   = google_service_account.cloud_function_lanzador.member
}

module "cloud_function_lanzador" {
  source = "./modules/cloud-function-python"

  project_id            = var.project_id
  region                = var.region
  name                  = var.cloud_function_lanzador_name
  source_dir            = "${path.root}/functions/lanzar-job"
  entry_point           = "lanzar_job"
  service_account_email = google_service_account.cloud_function_lanzador.email
  labels                = var.labels

  environment_variables = {
    JOB_NAME = module.cloud_run_prueba.id
    TIMEZONE = var.cloud_scheduler_prueba_time_zone
  }

  # Solo Cloud Scheduler puede invocarla.
  invoker_members = [local.cloud_scheduler_prueba_member]

  # El binding de invocación requiere que la SA del scheduler ya exista.
  depends_on = [google_service_account.cloud_scheduler_prueba]
}

# Service account con la que Cloud Scheduler invoca la Cloud Function.
resource "google_service_account" "cloud_scheduler_prueba" {
  project      = var.project_id
  account_id   = var.cloud_scheduler_prueba_account_id
  display_name = "Cloud Scheduler: invoca la Cloud Function ${var.cloud_function_lanzador_name}"
}

module "cloud_scheduler_prueba" {
  source = "./modules/cloud-scheduler"

  project_id  = var.project_id
  region      = var.region
  name        = "${var.cloud_run_prueba_name}-trigger"
  description = "Invoca la Cloud Function ${var.cloud_function_lanzador_name}, que lanza el Cloud Run Job ${var.cloud_run_prueba_name}"
  schedule    = var.cloud_scheduler_prueba_schedule
  time_zone   = var.cloud_scheduler_prueba_time_zone
  paused      = var.cloud_scheduler_prueba_paused

  uri                   = module.cloud_function_lanzador.uri
  oidc_audience         = module.cloud_function_lanzador.uri
  service_account_email = google_service_account.cloud_scheduler_prueba.email
}

# Para actualizar el job, ci_deployer debe poder "actuar como" la SA de ejecución.
# Se limita a esa SA concreta, no a todo el proyecto.
resource "google_service_account_iam_member" "ci_deployer_acts_as_runtime" {
  service_account_id = google_service_account.cloud_run_prueba_runtime.name
  role               = "roles/iam.serviceAccountUser"
  member             = local.ci_deployer_member
}

# Service account con la que se ejecutará el Cloud Run Job prueba-bd (el que
# habla con la BD de la VPC peered). Mismo criterio que cloud_run_prueba_runtime:
# sin más permisos que los que se le concedan explícitamente.
resource "google_service_account" "cloud_run_prueba_bd_runtime" {
  project      = var.project_id
  account_id   = var.cloud_run_prueba_bd_runtime_account_id
  display_name = "Ejecución de Cloud Run prueba-bd"
}

# Credenciales de la BD alcanzada por el peering. Solo se crea el secreto y el
# acceso de la SA de ejecución de prueba-bd; el valor se carga a mano.
module "db_credentials_secret" {
  source = "./modules/secret-manager"

  project_id = var.project_id
  region     = var.region
  secret_id  = var.db_credentials_secret_id
  labels     = var.labels

  # Se construye con valores conocidos en el plan (accessor_members es for_each).
  accessor_members = ["serviceAccount:${var.cloud_run_prueba_bd_runtime_account_id}@${var.project_id}.iam.gserviceaccount.com"]

  # El binding de IAM requiere que la service account ya exista.
  depends_on = [google_service_account.cloud_run_prueba_bd_runtime]
}

# Cloud Run Job que accede a la BD de la VPC peered por IP privada (Direct VPC
# egress). Lee las credenciales del secreto db_credentials_secret.
module "cloud_run_prueba_bd" {
  source = "./modules/cloud-run-job"

  project_id            = var.project_id
  region                = var.region
  name                  = var.cloud_run_prueba_bd_name
  image                 = "${module.docker_registry.repository_url}/${var.cloud_run_prueba_bd_image_name}:${var.cloud_run_prueba_bd_image_tag}"
  service_account_email = google_service_account.cloud_run_prueba_bd_runtime.email
  labels                = var.labels

  # Solo el tráfico a rangos privados sale por la VPC (el peering con bd-vpc).
  vpc_access = {
    subnetwork = module.vpc.subnet_id
    network    = module.vpc.network_id
  }

  # Credenciales de la BD desde Secret Manager. Solo se fijan al crear el job
  # (el lifecycle del módulo ignora env después; lo gestiona el pipeline).
  secret_env_vars = {
    DB_CREDENTIALS = {
      secret  = module.db_credentials_secret.secret_id
      version = "latest"
    }
  }

  # Cloud Run valida al crear el job que la SA puede leer el secreto, y que
  # el secreto tiene al menos una versión (cárgala antes del primer apply).
  depends_on = [module.db_credentials_secret]

  # El pipeline de la aplicación actualiza la imagen y el entorno del job.
  developer_members = [local.ci_deployer_member]
}

# Para actualizar el job, ci_deployer debe poder "actuar como" su SA de ejecución.
resource "google_service_account_iam_member" "ci_deployer_acts_as_prueba_bd_runtime" {
  service_account_id = google_service_account.cloud_run_prueba_bd_runtime.name
  role               = "roles/iam.serviceAccountUser"
  member             = local.ci_deployer_member
}
