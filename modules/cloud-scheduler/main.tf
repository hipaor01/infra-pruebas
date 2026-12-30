# Habilita la API de Cloud Scheduler en el proyecto
resource "google_project_service" "scheduler" {
  project            = var.project_id
  service            = "cloudscheduler.googleapis.com"
  disable_on_destroy = false
}

resource "google_cloud_scheduler_job" "this" {
  project          = var.project_id
  region           = var.region
  name             = var.name
  description      = var.description
  schedule         = var.schedule
  time_zone        = var.time_zone
  paused           = var.paused
  attempt_deadline = var.attempt_deadline

  retry_config {
    retry_count = var.retry_count
  }

  http_target {
    uri         = var.uri
    http_method = var.http_method
    body        = var.body != null ? base64encode(var.body) : null
    headers     = var.headers

    # googleapis.com se autentica con token OAuth; una Cloud Function / Cloud Run
    # (URL propia) exige token OIDC con la URL como audiencia.
    dynamic "oauth_token" {
      for_each = var.oidc_audience == null ? [1] : []
      content {
        service_account_email = var.service_account_email
      }
    }

    dynamic "oidc_token" {
      for_each = var.oidc_audience == null ? [] : [var.oidc_audience]
      content {
        service_account_email = var.service_account_email
        audience              = oidc_token.value
      }
    }
  }

  depends_on = [google_project_service.scheduler]
}
