#!/usr/bin/env bash
set -euo pipefail

# Pipery ArgoCD CD - Main orchestrator
# Orchestrates: update image tag → sync application → wait for Argo rollout

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_PATH="${INPUT_PROJECT_PATH:-${PIPERY_TEST_PROJECT_PATH:-.}}"
LOG="${INPUT_LOG_FILE:-${PIPERY_LOG_PATH:-pipery.jsonl}}"
export INPUT_LOG_FILE="$LOG"

if [ ! -d "$PROJECT_PATH" ]; then
  echo "[pipery-argocd-cd] ERROR: project path does not exist: $PROJECT_PATH" >&2
  exit 1
fi
PROJECT_PATH="$(cd "$PROJECT_PATH" && pwd)"
export INPUT_PROJECT_PATH="$PROJECT_PATH"

if [ -d "${PROJECT_PATH}/bin" ]; then
  export PATH="${PROJECT_PATH}/bin:${PATH}"
fi
if [ -d "${PROJECT_PATH}/mock-bin" ]; then
  export PATH="${PROJECT_PATH}/mock-bin:${PATH}"
fi

mkdir -p "$(dirname "$LOG")"

# Step: read config
bash "$SCRIPT_DIR/read-config.sh"

if [ "${INPUT_PUBLISH_HELM_CHART_UPDATE:-false}" = "true" ]; then
  bash "$SCRIPT_DIR/step-publish-helm-update.sh"
  printf '{"event":"deploy","status":"success","target":"argocd-repository","mode":"helm-chart-update"}\n' >> "${LOG}"
  echo "[pipery-argocd-cd] ArgoCD Helm chart update published."
  exit 0
fi

# Step: update image tag
if [ "${INPUT_SKIP_UPDATE:-false}" != "true" ]; then
  bash "$SCRIPT_DIR/step-update.sh"
else
  echo "[pipery-argocd-cd] Skipping image tag update step."
fi

# Step: sync application
if [ "${INPUT_SKIP_SYNC:-false}" != "true" ]; then
  bash "$SCRIPT_DIR/step-sync.sh"
else
  echo "[pipery-argocd-cd] Skipping sync step."
fi

# Step: status check
if [ "${INPUT_SKIP_STATUS_CHECK:-false}" != "true" ]; then
  bash "$SCRIPT_DIR/step-status.sh"
else
  echo "[pipery-argocd-cd] Skipping status check step."
fi

# Final success log entry (always written)
printf '{"event":"deploy","status":"success","target":"argocd","mode":"cd"}\n' >> "${LOG}"

echo "[pipery-argocd-cd] CD pipeline completed for: ${PROJECT_PATH}"
