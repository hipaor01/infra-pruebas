#!/usr/bin/env bash
# Bootstrap único de GCP para infra-pruebas. Idempotente: se puede relanzar.
#
# Crea lo que Terraform necesita ANTES de poder ejecutarse:
#   - APIs necesarias
#   - Bucket GCS para el state (versionado)
#   - Service account del pipeline
#   - Workload Identity Pool/Provider para GitHub Actions (OIDC, sin claves JSON)
#
# Uso:
#   PROJECT_ID=mi-proyecto ./scripts/bootstrap.sh
#   PROJECT_ID=mi-proyecto ./scripts/bootstrap.sh --set-github-vars   # requiere `gh` autenticado
#
# Requisitos: gcloud autenticado (`gcloud auth login`) con permisos de Owner o
# equivalentes sobre el proyecto (que ya debe existir).
set -euo pipefail

: "${PROJECT_ID:?Define PROJECT_ID, p. ej. PROJECT_ID=mi-proyecto $0}"
REGION="${REGION:-europe-west1}"
GITHUB_REPO="${GITHUB_REPO:-hipaor01/infra-pruebas}"
GITHUB_OWNER="${GITHUB_REPO%%/*}"
STATE_BUCKET="${STATE_BUCKET:-${PROJECT_ID}-tfstate}"
SA_NAME="${SA_NAME:-terraform-pipeline}"
POOL_ID="${POOL_ID:-github-pool}"
PROVIDER_ID="${PROVIDER_ID:-github-provider}"

SA_EMAIL="${SA_NAME}@${PROJECT_ID}.iam.gserviceaccount.com"
SET_GITHUB_VARS=false
[[ "${1:-}" == "--set-github-vars" ]] && SET_GITHUB_VARS=true

log() { printf '\n==> %s\n' "$*"; }

# Reintenta un comando: IAM es eventualmente consistente y recursos recién
# creados (p. ej. la service account) tardan unos segundos en ser visibles.
retry() {
  local attempts=8 delay=5 i
  for ((i = 1; i <= attempts; i++)); do
    "$@" && return 0
    if ((i < attempts)); then
      echo "  Reintentando en ${delay}s (${i}/${attempts})..." >&2
      sleep "$delay"
    fi
  done
  return 1
}

PROJECT_NUMBER="$(gcloud projects describe "$PROJECT_ID" --format='value(projectNumber)')"

log "Habilitando APIs"
gcloud services enable \
  storage.googleapis.com \
  iam.googleapis.com \
  iamcredentials.googleapis.com \
  sts.googleapis.com \
  cloudresourcemanager.googleapis.com \
  artifactregistry.googleapis.com \
  --project "$PROJECT_ID"

log "Bucket de state: gs://${STATE_BUCKET}"
if ! gcloud storage buckets describe "gs://${STATE_BUCKET}" --project "$PROJECT_ID" >/dev/null 2>&1; then
  gcloud storage buckets create "gs://${STATE_BUCKET}" \
    --project "$PROJECT_ID" \
    --location "$REGION" \
    --uniform-bucket-level-access \
    --public-access-prevention
fi
gcloud storage buckets update "gs://${STATE_BUCKET}" --versioning

log "Service account: ${SA_EMAIL}"
if ! gcloud iam service-accounts describe "$SA_EMAIL" --project "$PROJECT_ID" >/dev/null 2>&1; then
  gcloud iam service-accounts create "$SA_NAME" \
    --project "$PROJECT_ID" \
    --display-name "Terraform pipeline (GitHub Actions)"
fi

log "Permisos de la service account"
# State: lectura/escritura de objetos solo en el bucket de state.
retry gcloud storage buckets add-iam-policy-binding "gs://${STATE_BUCKET}" \
  --member "serviceAccount:${SA_EMAIL}" \
  --role roles/storage.objectAdmin >/dev/null
# Recursos gestionados por Terraform (Artifact Registry y su IAM).
# Añade aquí más roles a medida que el código Terraform gestione más servicios.
retry gcloud projects add-iam-policy-binding "$PROJECT_ID" \
  --member "serviceAccount:${SA_EMAIL}" \
  --role roles/artifactregistry.admin \
  --condition=None >/dev/null
# Necesario para que Terraform cree/gestione service accounts.
retry gcloud projects add-iam-policy-binding "$PROJECT_ID" \
  --member "serviceAccount:${SA_EMAIL}" \
  --role roles/iam.serviceAccountAdmin \
  --condition=None >/dev/null
# Necesario para que Terraform gestione google_project_service (habilitar APIs).
retry gcloud projects add-iam-policy-binding "$PROJECT_ID" \
  --member "serviceAccount:${SA_EMAIL}" \
  --role roles/serviceusage.serviceUsageAdmin \
  --condition=None >/dev/null
# Necesario para que Terraform cree Cloud Run Jobs y su IAM (run.jobs.create,
# run.jobs.setIamPolicy).
retry gcloud projects add-iam-policy-binding "$PROJECT_ID" \
  --member "serviceAccount:${SA_EMAIL}" \
  --role roles/run.admin \
  --condition=None >/dev/null
# Necesario para que Terraform cree Cloud Scheduler jobs (cloudscheduler.jobs.create).
retry gcloud projects add-iam-policy-binding "$PROJECT_ID" \
  --member "serviceAccount:${SA_EMAIL}" \
  --role roles/cloudscheduler.admin \
  --condition=None >/dev/null
# Necesario para asignar una service account de ejecución al job (iam.serviceAccounts.actAs).
retry gcloud projects add-iam-policy-binding "$PROJECT_ID" \
  --member "serviceAccount:${SA_EMAIL}" \
  --role roles/iam.serviceAccountUser \
  --condition=None >/dev/null
# Necesario para que Terraform cree la VPC, la subred y el peering
# (compute.networks.*, compute.subnetworks.*, compute.networks.addPeering).
retry gcloud projects add-iam-policy-binding "$PROJECT_ID" \
  --member "serviceAccount:${SA_EMAIL}" \
  --role roles/compute.networkAdmin \
  --condition=None >/dev/null

log "Workload Identity Pool: ${POOL_ID}"
if ! gcloud iam workload-identity-pools describe "$POOL_ID" \
  --project "$PROJECT_ID" --location global >/dev/null 2>&1; then
  gcloud iam workload-identity-pools create "$POOL_ID" \
    --project "$PROJECT_ID" --location global \
    --display-name "GitHub Actions"
fi

log "Workload Identity Provider: ${PROVIDER_ID} (restringido al owner ${GITHUB_OWNER})"
# El provider solo restringe por owner; la restricción por repositorio se hace en
# cada binding de IAM (aquí para la SA del pipeline, en Terraform para el resto).
PROVIDER_CONDITION="assertion.repository_owner == '${GITHUB_OWNER}'"
if ! gcloud iam workload-identity-pools providers describe "$PROVIDER_ID" \
  --project "$PROJECT_ID" --location global \
  --workload-identity-pool "$POOL_ID" >/dev/null 2>&1; then
  gcloud iam workload-identity-pools providers create-oidc "$PROVIDER_ID" \
    --project "$PROJECT_ID" --location global \
    --workload-identity-pool "$POOL_ID" \
    --display-name "GitHub" \
    --issuer-uri "https://token.actions.githubusercontent.com" \
    --attribute-mapping "google.subject=assertion.sub,attribute.repository=assertion.repository,attribute.ref=assertion.ref" \
    --attribute-condition "$PROVIDER_CONDITION"
else
  # Idempotencia: actualiza providers creados con la condición antigua (por repo).
  gcloud iam workload-identity-pools providers update-oidc "$PROVIDER_ID" \
    --project "$PROJECT_ID" --location global \
    --workload-identity-pool "$POOL_ID" \
    --attribute-condition "$PROVIDER_CONDITION"
fi

log "Permitir que ${GITHUB_REPO} actúe como la service account"
retry gcloud iam service-accounts add-iam-policy-binding "$SA_EMAIL" \
  --project "$PROJECT_ID" \
  --role roles/iam.workloadIdentityUser \
  --member "principalSet://iam.googleapis.com/projects/${PROJECT_NUMBER}/locations/global/workloadIdentityPools/${POOL_ID}/attribute.repository/${GITHUB_REPO}" >/dev/null

WIF_PROVIDER="projects/${PROJECT_NUMBER}/locations/global/workloadIdentityPools/${POOL_ID}/providers/${PROVIDER_ID}"

if $SET_GITHUB_VARS; then
  log "Configurando variables de GitHub Actions en ${GITHUB_REPO}"
  gh variable set GCP_PROJECT_ID --repo "$GITHUB_REPO" --body "$PROJECT_ID"
  gh variable set GCP_WORKLOAD_IDENTITY_PROVIDER --repo "$GITHUB_REPO" --body "$WIF_PROVIDER"
  gh variable set GCP_SERVICE_ACCOUNT --repo "$GITHUB_REPO" --body "$SA_EMAIL"
  gh variable set TF_STATE_BUCKET --repo "$GITHUB_REPO" --body "$STATE_BUCKET"
else
  log "Crea estas variables en GitHub (Settings > Secrets and variables > Actions > Variables)"
  cat <<OUT
GCP_PROJECT_ID                 = ${PROJECT_ID}
GCP_WORKLOAD_IDENTITY_PROVIDER = ${WIF_PROVIDER}
GCP_SERVICE_ACCOUNT            = ${SA_EMAIL}
TF_STATE_BUCKET                = ${STATE_BUCKET}
OUT
fi

log "Hecho. Recuerda crear el environment 'production' en GitHub con Required reviewers."
