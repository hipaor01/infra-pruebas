variable "project_id" {
  description = "ID del proyecto de GCP donde se crean las alertas."
  type        = string
}

variable "email_addresses" {
  description = "Direcciones de correo que reciben los avisos de todas las alertas."
  type        = list(string)

  # También detecta el secreto de GitHub sin definir, que llega como [""].
  validation {
    condition     = length(var.email_addresses) > 0 && alltrue([for email in var.email_addresses : can(regex("^[^@\\s]+@[^@\\s]+$", email))])
    error_message = "Indica al menos una dirección de correo válida."
  }
}

variable "alerts" {
  description = "Alertas basadas en logs: clave estable => { display_name, filter (lenguaje de consultas de Cloud Logging) }."
  type = map(object({
    display_name = string
    filter       = string
  }))
}

variable "notification_period" {
  description = "Intervalo mínimo entre avisos de una misma alerta (segundos con sufijo s)."
  type        = string
  default     = "300s"
}

variable "auto_close" {
  description = "Tiempo sin entradas nuevas tras el que se cierra el incidente (segundos con sufijo s; mínimo 1800s)."
  type        = string
  default     = "1800s"
}

variable "labels" {
  description = "Etiquetas de los canales y alertas."
  type        = map(string)
  default     = {}
}
