variable "project_id" {
  description = "ID del proyecto de GCP donde se crea el secreto."
  type        = string
}

variable "region" {
  description = "Región donde se replica el secreto (replicación user-managed, para mantener los datos en la UE)."
  type        = string
}

variable "secret_id" {
  description = "Nombre del secreto."
  type        = string
}

variable "labels" {
  description = "Etiquetas del secreto."
  type        = map(string)
  default     = {}
}

variable "accessor_members" {
  description = "Miembros con permiso de lectura del valor (roles/secretmanager.secretAccessor) solo sobre este secreto. Debe conocerse en el plan (se usa en for_each)."
  type        = list(string)
  default     = []
}
