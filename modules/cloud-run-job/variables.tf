variable "project_id" {
  description = "ID del proyecto de GCP donde se crea el job."
  type        = string
}

variable "region" {
  description = "Región del job (p. ej. europe-west1, europe-southwest1)."
  type        = string
}

variable "name" {
  description = "Nombre del Cloud Run Job."
  type        = string
}

variable "image" {
  description = "Imagen del contenedor (p. ej. <region>-docker.pkg.dev/<proyecto>/<repo>/<imagen>:<tag>)."
  type        = string
}

variable "service_account_email" {
  description = "Service account con la que se ejecuta el job. Si es null, usa la de Compute por defecto (no recomendado)."
  type        = string
  default     = null
}

variable "command" {
  description = "Sobrescribe el ENTRYPOINT de la imagen. Vacío = el de la imagen."
  type        = list(string)
  default     = []
}

variable "args" {
  description = "Sobrescribe el CMD de la imagen. Vacío = el de la imagen."
  type        = list(string)
  default     = []
}

variable "cpu" {
  description = "Límite de CPU del contenedor (p. ej. \"1\", \"2\")."
  type        = string
  default     = "1"
}

variable "memory" {
  description = "Límite de memoria del contenedor (p. ej. \"512Mi\", \"1Gi\")."
  type        = string
  default     = "512Mi"
}

variable "task_count" {
  description = "Número de tareas por ejecución."
  type        = number
  default     = 1
}

variable "parallelism" {
  description = "Tareas que pueden correr en paralelo (0 = el máximo permitido)."
  type        = number
  default     = 1
}

variable "max_retries" {
  description = "Reintentos por tarea fallida."
  type        = number
  default     = 1
}

variable "timeout_seconds" {
  description = "Tiempo máximo por intento de cada tarea, en segundos (máx. 86400)."
  type        = number
  default     = 600
}

variable "env_vars" {
  description = "Variables de entorno en claro."
  type        = map(string)
  default     = {}
}

variable "secret_env_vars" {
  description = "Variables de entorno tomadas de Secret Manager: nombre => { secret, version }."
  type = map(object({
    secret  = string
    version = optional(string, "latest")
  }))
  default = {}
}

variable "vpc_access" {
  description = <<-EOT
    Direct VPC egress: conecta el job a una subred de una VPC para alcanzar IPs privadas.
    null = sin VPC (red gestionada por Google). La subred debe tener IPs libres suficientes
    (recomendado /26 o mayor). Si la subred está en otro proyecto (Shared VPC), indica
    su ruta completa en "subnetwork" y "network".
    - egress: PRIVATE_RANGES_ONLY (solo rangos privados por la VPC) o ALL_TRAFFIC.
    - network_tags: etiquetas de red para las reglas de firewall.
  EOT
  type = object({
    network      = optional(string)
    subnetwork   = string
    egress       = optional(string, "PRIVATE_RANGES_ONLY")
    network_tags = optional(list(string), [])
  })
  default = null

  validation {
    condition     = var.vpc_access == null ? true : contains(["PRIVATE_RANGES_ONLY", "ALL_TRAFFIC"], var.vpc_access.egress)
    error_message = "vpc_access.egress debe ser PRIVATE_RANGES_ONLY o ALL_TRAFFIC."
  }
}

variable "invoker_members" {
  description = "Miembros con rol run.invoker sobre el job (p. ej. la SA de Cloud Scheduler)."
  type        = list(string)
  default     = []
}

variable "developer_members" {
  description = "Miembros con rol run.developer sobre el job (pueden actualizarlo, p. ej. la SA del CI que despliega)."
  type        = list(string)
  default     = []
}

variable "deletion_protection" {
  description = "Protege el job frente a borrados accidentales con terraform destroy."
  type        = bool
  default     = false
}

variable "labels" {
  description = "Etiquetas del job."
  type        = map(string)
  default     = {}
}
