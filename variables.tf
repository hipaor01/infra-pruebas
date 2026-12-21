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
