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

variable "docker_writer_account_id" {
  description = "account_id de la service account con permiso de escritura en el registry (6-30 caracteres)."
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

variable "docker_writer_github_repos" {
  description = "Repositorios de GitHub (owner/repo) que pueden actuar como la service account docker_writer vía Workload Identity."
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
  description = "Tag de la imagen que ejecuta el job."
  type        = string
  default     = "70f2fa7e03ec75a40b28c031b5d20ca2aa0e564c"
}

variable "cloud_run_prueba_runtime_account_id" {
  description = "account_id de la service account con la que se ejecuta el Cloud Run prueba (6-30 caracteres)."
  type        = string
  default     = "cloud-run-prueba-runtime"
}

variable "cloud_run_prueba_invoker_members" {
  description = "Miembros con permiso para ejecutar el Cloud Run prueba (p. ej. la SA de Cloud Scheduler)."
  type        = list(string)
  default     = []
}
