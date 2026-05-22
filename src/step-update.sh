#!/usr/bin/env psh
# Pipery ArgoCD CD — update step
# Structured logging via psh: every command is captured to $INPUT_LOG_FILE

set -euo pipefail

echo "::group::Update"
app="${INPUT_ARGOCD_APP:-}"
image_name="${INPUT_IMAGE_NAME:-}"
image_tag="${INPUT_IMAGE_TAG:-latest}"
log="${INPUT_LOG_FILE:-pipery.jsonl}"

if [ -z "$app" ] || [ -z "$image_name" ]; then
  echo "argocd_app and image_name are required for ArgoCD image update; skipping."
  printf '{"event":"argocd_update","status":"skipped","reason":"missing_app_or_image"}\n' >> "$log"
  echo "::endgroup::"
  exit 0
fi

if ! command -v argocd >/dev/null 2>&1; then
  echo "argocd is not installed; cannot update $app." >&2
  exit 1
fi

args=(app set "$app" --kustomize-image "${image_name}:${image_tag}")
[ -n "${INPUT_ARGOCD_SERVER:-}" ] && args+=(--server "$INPUT_ARGOCD_SERVER")
ARGOCD_AUTH_TOKEN="${INPUT_ARGOCD_TOKEN:-}" argocd "${args[@]}"
printf '{"event":"argocd_update","status":"success","app":"%s","image":"%s:%s"}\n' "$app" "$image_name" "$image_tag" >> "$log"
echo "::endgroup::"
