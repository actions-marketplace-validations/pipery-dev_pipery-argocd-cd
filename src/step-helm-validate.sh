#!/usr/bin/env bash
set -euo pipefail

github_repository="${GITHUB_REPOSITORY:-}"
repo_name="${github_repository##*/}"
app_name="${INPUT_APP_NAME:-${repo_name}}"
chart_path="${INPUT_CHART_PATH:-charts/${app_name}}"

if [ -z "${chart_path}" ] || [ "${chart_path}" = "charts/" ]; then
  echo "[pipery-argocd-cd] ERROR: chart_path or app_name is required for Helm validation." >&2
  exit 1
fi

if [ ! -d "${chart_path}" ]; then
  echo "[pipery-argocd-cd] ERROR: Helm chart path does not exist: ${chart_path}" >&2
  exit 1
fi

echo "[pipery-argocd-cd] Updating Helm chart dependencies for ${chart_path}."
helm dependency update "${chart_path}"

echo "[pipery-argocd-cd] Linting Helm chart ${chart_path}."
helm lint "${chart_path}"

echo "[pipery-argocd-cd] Rendering Helm chart ${chart_path}."
helm template "${app_name}" "${chart_path}"
