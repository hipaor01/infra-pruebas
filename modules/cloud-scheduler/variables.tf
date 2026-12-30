variable "project_id" {
  description = "ID del proyecto de GCP donde se crea el scheduler job."
  type        = string
}

variable "region" {
  description = "Región del scheduler job (p. ej. europe-west1). Debe ser una región donde Cloud Scheduler esté disponible."
  type        = string
}

variable "name" {
  description = "Nombre del Cloud Scheduler job."
  type        = string
}

variable "description" {
  description = "Descripción del scheduler job."
  type        = string
  default     = null
}

variable "schedule" {
  description = "Frecuencia en formato cron unix (p. ej. \"0 8 * * 1-5\")."
  type        = string
}

variable "time_zone" {
  description = "Zona horaria con la que se interpreta schedule (nombre IANA)."
  type        = string
  default     = "Europe/Madrid"
}

variable "paused" {
  description = "Si es true, el job se crea/queda pausado y no se dispara."
  type        = bool
  default     = false
}

variable "attempt_deadline" {
  description = "Plazo máximo de cada intento HTTP (p. ej. \"180s\"; entre 15s y 30m para targets HTTP)."
  type        = string
  default     = "180s"
}

variable "retry_count" {
  description = "Reintentos si el disparo falla (0 = sin reintentos)."
  type        = number
  default     = 1
}

variable "uri" {
  description = "URL a la que llama el scheduler. Para googleapis.com se autentica con token OAuth de la service account."
  type        = string
}

variable "http_method" {
  description = "Método HTTP de la llamada."
  type        = string
  default     = "POST"
}

variable "body" {
  description = "Cuerpo de la petición en claro (el módulo lo codifica en base64). null = sin cuerpo."
  type        = string
  default     = null
}

variable "headers" {
  description = "Cabeceras HTTP adicionales."
  type        = map(string)
  default     = {}
}

variable "service_account_email" {
  description = "Service account con la que el scheduler obtiene el token (OAuth u OIDC). Debe tener permiso sobre el destino (p. ej. run.invoker en el Cloud Run Job)."
  type        = string
}

variable "oidc_audience" {
  description = "Si se indica (p. ej. la URL de una Cloud Function), se usa token OIDC con esa audiencia en lugar de OAuth. null = OAuth (APIs de googleapis.com)."
  type        = string
  default     = null
}
