variable "project_id" {
  description = "ID del proyecto de GCP donde se crea el Artifact Registry."
  type        = string
}

variable "region" {
  description = "Región del repositorio (p. ej. europe-west1, europe-southwest1)."
  type        = string
}

variable "repository_id" {
  description = "Nombre del repositorio (minúsculas, números y guiones)."
  type        = string
}

variable "format" {
  description = "Formato del repositorio (DOCKER, MAVEN, NPM, PYTHON, ...)."
  type        = string
  default     = "DOCKER"
}

variable "description" {
  description = "Descripción del repositorio."
  type        = string
  default     = "Repositorio de imágenes Docker"
}

variable "labels" {
  description = "Etiquetas del repositorio."
  type        = map(string)
  default     = {}
}

variable "immutable_tags" {
  description = "Si es true, no se pueden sobrescribir tags ya publicados (solo DOCKER)."
  type        = bool
  default     = false
}

variable "untagged_retention_days" {
  description = "Días que se conservan las versiones sin tag antes de borrarlas."
  type        = number
  default     = 30
}

variable "writer_members" {
  description = "Miembros con rol artifactregistry.writer (p. ej. serviceAccount:ci@proj.iam.gserviceaccount.com)."
  type        = list(string)
  default     = []
}

variable "reader_members" {
  description = "Miembros con rol artifactregistry.reader."
  type        = list(string)
  default     = []
}
