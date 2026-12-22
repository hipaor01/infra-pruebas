# Habilita la API de Compute (necesaria para redes, subredes y peerings)
resource "google_project_service" "compute" {
  project            = var.project_id
  service            = "compute.googleapis.com"
  disable_on_destroy = false
}

# VPC custom: sin subredes automáticas, para controlar los rangos y evitar
# solapes con las redes con las que se hace peering.
resource "google_compute_network" "this" {
  project                 = var.project_id
  name                    = var.name
  auto_create_subnetworks = false

  depends_on = [google_project_service.compute]
}

resource "google_compute_subnetwork" "this" {
  project                  = var.project_id
  region                   = var.region
  name                     = var.subnet_name
  network                  = google_compute_network.this.id
  ip_cidr_range            = var.subnet_cidr
  private_ip_google_access = true
}

# Un peering por red remota. Queda INACTIVE hasta que el otro lado cree el suyo
# apuntando a esta VPC (el peering es bidireccional y se crea en cada extremo).
resource "google_compute_network_peering" "this" {
  for_each = var.peerings

  name                 = each.key
  network              = google_compute_network.this.id
  peer_network         = each.value.peer_network
  export_custom_routes = each.value.export_custom_routes
  import_custom_routes = each.value.import_custom_routes
}
