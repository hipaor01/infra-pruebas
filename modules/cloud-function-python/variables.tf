variable "project_id" {
  description = "ID del proyecto de GCP."
  type        = string
}

variable "region" {
  description = "Región de la función y del bucket con su código."
  type        = string
}

variable "name" {
  description = "Nombre de la Cloud Function."
  type        = string
}

variable "source_dir" {
  description = "Directorio local con main.py y requirements.txt de la función."
  type        = string
}

variable "entry_point" {
  description = "Nombre de la función de Python que atiende las peticiones HTTP."
  type        = string
}

variable "runtime" {
  description = "Runtime de la función."
  type        = string
  default     = "python312"
}

variable "service_account_email" {
  description = "Service account con la que se ejecuta la función."
  type        = string
}

variable "environment_variables" {
  description = "Variables de entorno en claro."
  type        = map(string)
  default     = {}
}

variable "invoker_members" {
  description = "Miembros que pueden invocar la función por HTTP (run.invoker en su servicio de Cloud Run). Debe ser conocido en el plan (se usa en for_each)."
  type        = list(string)
  default     = []
}

variable "available_memory" {
  description = "Memoria de la instancia."
  type        = string
  default     = "256M"
}

variable "timeout_seconds" {
  description = "Tiempo máximo por petición, en segundos."
  type        = number
  default     = 60
}

variable "max_instances" {
  description = "Máximo de instancias simultáneas."
  type        = number
  default     = 1
}

variable "labels" {
  description = "Etiquetas."
  type        = map(string)
  default     = {}
}
