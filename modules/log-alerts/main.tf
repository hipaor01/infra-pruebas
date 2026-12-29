# Habilita la API de Cloud Monitoring en el proyecto
resource "google_project_service" "monitoring" {
  project            = var.project_id
  service            = "monitoring.googleapis.com"
  disable_on_destroy = false
}

# Un canal por dirección, compartido por todas las alertas del módulo.
resource "google_monitoring_notification_channel" "email" {
  for_each = toset(var.email_addresses)

  project      = var.project_id
  display_name = "Correo: ${each.value}"
  type         = "email"
  labels = {
    email_address = each.value
  }
  user_labels = var.labels

  depends_on = [google_project_service.monitoring]
}

# Alertas basadas en logs: avisan cuando aparece una entrada que cumple el filtro.
resource "google_monitoring_alert_policy" "this" {
  for_each = var.alerts

  project      = var.project_id
  display_name = each.value.display_name
  combiner     = "OR"
  user_labels  = var.labels

  conditions {
    display_name = each.value.display_name

    condition_matched_log {
      filter = each.value.filter
    }
  }

  alert_strategy {
    # Obligatorio en alertas basadas en logs: como mucho un aviso por periodo.
    notification_rate_limit {
      period = var.notification_period
    }
    auto_close = var.auto_close
  }

  notification_channels = [for channel in google_monitoring_notification_channel.email : channel.id]
}
