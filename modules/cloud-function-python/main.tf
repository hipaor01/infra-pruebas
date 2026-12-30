# APIs necesarias para desplegar una Cloud Function de 2ª generación.
resource "google_project_service" "apis" {
  for_each = toset([
    "cloudfunctions.googleapis.com",
    "cloudbuild.googleapis.com",
    "artifactregistry.googleapis.com",
    "run.googleapis.com",
  ])

  project            = var.project_id
  service            = each.value
  disable_on_destroy = false
}

# Bucket con el código fuente (zip) de la función.
resource "google_storage_bucket" "source" {
  project                     = var.project_id
  name                        = "${var.project_id}-${var.name}-src"
  location                    = var.region
  uniform_bucket_level_access = true
  force_destroy               = true
  labels                      = var.labels
}

data "archive_file" "source" {
  type       = "zip"
  source_dir = var.source_dir
  # Carpeta no oculta: el pipeline sube este zip junto al plan (upload-artifact
  # descarta los ficheros ocultos) porque el apply no vuelve a generarlo.
  output_path = "${path.module}/build/${var.name}.zip"
}

# El hash en el nombre fuerza un nuevo despliegue cuando cambia el código.
resource "google_storage_bucket_object" "source" {
  name   = "${var.name}-${data.archive_file.source.output_md5}.zip"
  bucket = google_storage_bucket.source.name
  source = data.archive_file.source.output_path
}

resource "google_cloudfunctions2_function" "this" {
  project  = var.project_id
  location = var.region
  name     = var.name
  labels   = var.labels

  build_config {
    runtime     = var.runtime
    entry_point = var.entry_point

    source {
      storage_source {
        bucket = google_storage_bucket.source.name
        object = google_storage_bucket_object.source.name
      }
    }
  }

  service_config {
    available_memory      = var.available_memory
    timeout_seconds       = var.timeout_seconds
    max_instance_count    = var.max_instances
    service_account_email = var.service_account_email
    environment_variables = var.environment_variables
    # Acceso solo con IAM (no se concede allUsers); ver invoker_members.
    ingress_settings = "ALLOW_ALL"
  }

  depends_on = [google_project_service.apis]
}

# Una función de 2ª gen. se sirve desde un servicio de Cloud Run con su mismo
# nombre, y el permiso de invocación HTTP se comprueba en ese servicio
# (roles/cloudfunctions.invoker sobre la función no basta: responde 403).
resource "google_cloud_run_v2_service_iam_member" "invokers" {
  for_each = toset(var.invoker_members)

  project  = var.project_id
  location = google_cloudfunctions2_function.this.location
  name     = google_cloudfunctions2_function.this.name
  role     = "roles/run.invoker"
  member   = each.value
}
