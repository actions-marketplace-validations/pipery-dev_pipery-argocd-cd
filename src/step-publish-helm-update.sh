#!/usr/bin/env bash
set -euo pipefail

LOG="${INPUT_LOG_FILE:-pipery.jsonl}"
workspace="${GITHUB_WORKSPACE:-$(pwd)}"
if [[ "${LOG}" = /* ]]; then
  log_path="${LOG}"
else
  log_path="${workspace}/${LOG}"
fi
repository="${INPUT_ARGOCD_REPOSITORY:-}"
repository_branch="${INPUT_ARGOCD_REPOSITORY_BRANCH:-main}"
repository_token="${INPUT_ARGOCD_REPOSITORY_TOKEN:-}"

if [ -z "${repository}" ]; then
  echo "[pipery-argocd-cd] ERROR: argocd_repository is required when publish_helm_chart_update is true." >&2
  exit 1
fi

if [ -z "${repository_token}" ]; then
  echo "[pipery-argocd-cd] ERROR: argocd_repository_token is required when publish_helm_chart_update is true." >&2
  exit 1
fi

if [ -n "${repository_token}" ]; then
  echo "::add-mask::${repository_token}"
fi

github_repository="${GITHUB_REPOSITORY:-}"
repo_name="${github_repository##*/}"
app_name="${INPUT_APP_NAME:-${repo_name}}"
app_namespace="${INPUT_APP_NAMESPACE:-default}"
chart_path="${INPUT_CHART_PATH:-charts/${app_name}}"
chart_repo_url="${INPUT_CHART_REPO_URL:-https://github.com/${github_repository}.git}"
chart_target_revision="${INPUT_CHART_TARGET_REVISION:-${GITHUB_REF_NAME:-main}}"
image_repository="${INPUT_IMAGE_REPOSITORY:-ghcr.io/${github_repository}}"
image_tag="${INPUT_IMAGE_TAG:-${GITHUB_SHA:-latest}}"
deploy_values_path="${INPUT_DEPLOY_VALUES_PATH:-}"

if [ -z "${app_name}" ]; then
  echo "[pipery-argocd-cd] ERROR: app_name is required when GITHUB_REPOSITORY is not available." >&2
  exit 1
fi

if [ "${chart_repo_url}" = "https://github.com/.git" ]; then
  echo "[pipery-argocd-cd] ERROR: chart_repo_url is required when GITHUB_REPOSITORY is not available." >&2
  exit 1
fi

if [ "${image_repository}" = "ghcr.io/" ]; then
  echo "[pipery-argocd-cd] ERROR: image_repository is required when GITHUB_REPOSITORY is not available." >&2
  exit 1
fi

if [ "${image_tag}" = "\${{ github.sha }}" ] && [ -n "${GITHUB_SHA:-}" ]; then
  image_tag="${GITHUB_SHA}"
fi

if [ "${GITHUB_REF_TYPE:-}" = "tag" ] && [ -n "${GITHUB_REF_NAME:-}" ]; then
  image_tag="${GITHUB_REF_NAME}"
fi

if [ -n "${deploy_values_path}" ]; then
  if [[ "${deploy_values_path}" != /* ]]; then
    deploy_values_path="${workspace}/${deploy_values_path}"
  fi

  if [ ! -f "${deploy_values_path}" ]; then
    echo "[pipery-argocd-cd] ERROR: deploy_values_path does not exist: ${deploy_values_path}" >&2
    exit 1
  fi
fi

workdir="$(mktemp -d)"
cleanup() {
  rm -rf "${workdir}"
}
trap cleanup EXIT

clone_url="https://x-access-token:${repository_token}@github.com/${repository}.git"
git clone --depth 1 --branch "${repository_branch}" "${clone_url}" "${workdir}/argocd"

app_dir="${workdir}/argocd/applications/${app_name}"
mkdir -p "${app_dir}"

cat > "${app_dir}/application.yaml" <<EOF
apiVersion: argoproj.io/v1alpha1
kind: Application
metadata:
  name: ${app_name}
  namespace: argocd
spec:
  project: default
  sources:
    - repoURL: ${chart_repo_url}
      targetRevision: ${chart_target_revision}
      path: ${chart_path}
      helm:
        valueFiles:
          - values.yaml
          - \$values/applications/${app_name}/values.yaml
    - repoURL: https://github.com/${repository}.git
      targetRevision: ${repository_branch}
      ref: values
  destination:
    server: https://kubernetes.default.svc
    namespace: ${app_namespace}
  syncPolicy:
    automated:
      prune: true
      selfHeal: true
    syncOptions:
      - CreateNamespace=true
EOF

cat > "${app_dir}/values.yaml" <<EOF
image:
  repository: ${image_repository}
  tag: ${image_tag}
EOF

if [ -n "${INPUT_HELM_VALUES:-}" ]; then
  {
    printf "\n"
    printf "%s\n" "${INPUT_HELM_VALUES}"
  } >> "${app_dir}/values.yaml"
fi

if [ -n "${deploy_values_path}" ]; then
  {
    printf "\n"
    cat "${deploy_values_path}"
    printf "\n"
  } >> "${app_dir}/values.yaml"
fi

cd "${workdir}/argocd"
git config user.name "${INPUT_COMMIT_USER_NAME:-pipery-argocd-cd}"
git config user.email "${INPUT_COMMIT_USER_EMAIL:-pipery-argocd-cd@users.noreply.github.com}"
git add "applications/${app_name}"

if git diff --cached --quiet; then
  printf '{"event":"argocd_repository_update","status":"skipped","reason":"no_changes","app":"%s"}\n' "${app_name}" >> "${log_path}"
  echo "[pipery-argocd-cd] No ArgoCD repository changes for ${app_name}."
  exit 0
fi

git commit -m "Update ${app_name} ArgoCD release to ${chart_target_revision}"

for attempt in 1 2 3; do
  if git push origin "HEAD:${repository_branch}"; then
    break
  fi

  if [ "${attempt}" -eq 3 ]; then
    echo "[pipery-argocd-cd] ERROR: failed to push ${repository} after ${attempt} attempts." >&2
    exit 1
  fi

  echo "[pipery-argocd-cd] Push rejected; rebasing on ${repository_branch} before retry ${attempt}."
  git fetch origin "${repository_branch}"
  git rebase "origin/${repository_branch}"
done

printf '{"event":"argocd_repository_update","status":"success","repository":"%s","app":"%s","revision":"%s","image_tag":"%s"}\n' "${repository}" "${app_name}" "${chart_target_revision}" "${image_tag}" >> "${log_path}"
echo "[pipery-argocd-cd] Published ${app_name} ArgoCD files to ${repository}."
