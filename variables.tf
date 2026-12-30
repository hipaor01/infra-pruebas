variable "project_id" {
  description = "ID del proyecto de GCP."
  type        = string
}

variable "region" {
  description = "Región por defecto de los recursos."
  type        = string
  default     = "europe-west1"
}

variable "repository_id" {
  description = "Nombre del repositorio Docker."
  type        = string
  default     = "docker-images"
}

variable "labels" {
  description = "Etiquetas comunes."
  type        = map(string)
  default     = {}
}

variable "ci_deployer_account_id" {
  description = "account_id de la service account de CI/CD: push al registry y despliegue del Cloud Run Job (6-30 caracteres)."
  type        = string
  default     = "docker-images-writer"
}

variable "workload_identity_provider" {
  description = "Nombre completo del Workload Identity Provider de GitHub (projects/<n>/locations/global/workloadIdentityPools/<pool>/providers/<provider>). Se usa para derivar el pool."
  type        = string

  validation {
    condition     = can(regex("^projects/[^/]+/locations/global/workloadIdentityPools/[^/]+/providers/[^/]+$", var.workload_identity_provider))
    error_message = "Debe tener el formato projects/<n>/locations/global/workloadIdentityPools/<pool>/providers/<provider>."
  }
}

variable "ci_deployer_github_repos" {
  description = "Repositorios de GitHub (owner/repo) que pueden actuar como la service account ci_deployer vía Workload Identity."
  type        = list(string)
  default     = ["hipaor01/codigo-pruebas"]
}

variable "writer_members" {
  description = "Miembros con permiso de escritura en el registry."
  type        = list(string)
  default     = []
}

variable "reader_members" {
  description = "Miembros con permiso de lectura en el registry."
  type        = list(string)
  default     = []
}

variable "cloud_run_prueba_name" {
  description = "Nombre del Cloud Run Job de prueba."
  type        = string
  default     = "prueba"
}

variable "cloud_run_prueba_image_name" {
  description = "Nombre de la imagen (dentro del repositorio Docker) que ejecuta el job."
  type        = string
  default     = "prueba"
}

variable "cloud_run_prueba_image_tag" {
  description = "Tag de la imagen con la que se CREA el job. Después lo gestiona el pipeline de la aplicación; Terraform ignora cambios posteriores de la imagen."
  type        = string
  default     = "70f2fa7e03ec75a40b28c031b5d20ca2aa0e564c"
}

variable "cloud_run_prueba_runtime_account_id" {
  description = "account_id de la service account con la que se ejecuta el Cloud Run prueba (6-30 caracteres)."
  type        = string
  default     = "cloud-run-prueba-runtime"
}

variable "cloud_run_prueba_invoker_members" {
  description = "Miembros adicionales con permiso para ejecutar el Cloud Run prueba (la Cloud Function lanzadora ya tiene permiso por separado)."
  type        = list(string)
  default     = []
}

variable "cloud_scheduler_prueba_account_id" {
  description = "account_id de la service account con la que Cloud Scheduler invoca la Cloud Function lanzadora (6-30 caracteres)."
  type        = string
  default     = "cloud-scheduler-prueba"
}

variable "cloud_function_lanzador_name" {
  description = "Nombre de la Cloud Function que lanza el Cloud Run prueba con FECHA_PROCESO."
  type        = string
  default     = "lanzar-prueba"
}

variable "cloud_function_lanzador_account_id" {
  description = "account_id de la service account de esa Cloud Function (6-30 caracteres)."
  type        = string
  default     = "cloud-function-lanzador"
}

variable "cloud_scheduler_prueba_schedule" {
  description = "Frecuencia (cron unix) con la que Cloud Scheduler lanza el Cloud Run prueba."
  type        = string
  default     = "0 8 * * 1-5"
}

variable "cloud_scheduler_prueba_time_zone" {
  description = "Zona horaria (IANA) con la que se interpreta la frecuencia."
  type        = string
  default     = "Europe/Madrid"
}

variable "cloud_scheduler_prueba_paused" {
  description = "Si es true, el scheduler job queda pausado y no lanza el Cloud Run."
  type        = bool
  default     = false
}

variable "alert_email_addresses" {
  description = "Direcciones de correo que reciben los avisos de las alertas. Sin valor por defecto para no publicarlas en el repo: el pipeline las toma del secreto de GitHub ALERT_EMAIL."
  type        = list(string)
}

variable "vpc_name" {
  description = "Nombre de la VPC custom que usará el Cloud Run (Direct VPC egress)."
  type        = string
  default     = "pruebas-vpc"
}

variable "vpc_subnet_name" {
  description = "Nombre de la subred de la VPC."
  type        = string
  default     = "pruebas-subnet"
}

variable "vpc_subnet_cidr" {
  description = "CIDR de la subred. No debe solapar con el de la VPC del proyecto de la BD."
  type        = string
  default     = "10.10.0.0/24"
}

variable "vpc_peer_networks" {
  description = "Peerings de la VPC: nombre del peering => { peer_network = \"projects/<proyecto>/global/networks/<red>\" }. Por defecto, la VPC bd-vpc del proyecto de la BD."
  type = map(object({
    peer_network         = string
    export_custom_routes = optional(bool, false)
    import_custom_routes = optional(bool, false)
  }))
  default = {
    "bd-vpc" = {
      peer_network = "https://www.googleapis.com/compute/v1/projects/ardent-strength-518511-f5/global/networks/bd-vpc"
    }
  }
}

variable "db_credentials_secret_id" {
  description = "Nombre del secreto de Secret Manager con las credenciales de la BD de la VPC peered. El valor se carga fuera de Terraform (ver output db_credentials_add_version_command)."
  type        = string
  default     = "bd-credentials"
}

variable "cloud_run_prueba_bd_runtime_account_id" {
  description = "account_id de la service account con la que se ejecuta el Cloud Run prueba-bd (6-30 caracteres)."
  type        = string
  default     = "cloud-run-prueba-bd-runtime"
}

variable "cloud_run_prueba_bd_name" {
  description = "Nombre del Cloud Run Job que accede a la BD."
  type        = string
  default     = "prueba-bd"
}

variable "cloud_run_prueba_bd_image_name" {
  description = "Nombre de la imagen (dentro del repositorio Docker) que ejecuta el job prueba-bd."
  type        = string
  default     = "prueba_bd"
}

variable "cloud_run_prueba_bd_image_tag" {
  description = "Tag de la imagen con la que se CREA el job prueba-bd (debe existir ya en el registry). Después lo gestiona el pipeline de la aplicación; Terraform ignora cambios posteriores de la imagen."
  type        = string
  default     = "218f7c0a7680f4782372d123cbc606bcfa7bd67d"
}
