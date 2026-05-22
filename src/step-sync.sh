#!/usr/bin/env psh
# Pipery ArgoCD CD — sync step
# Structured logging via psh: every command is captured to $INPUT_LOG_FILE

set -euo pipefail

echo "::group::Sync"
app="${INPUT_ARGOCD_APP:-}"
timeout="${INPUT_SYNC_TIMEOUT:-300}"
log="${INPUT_LOG_FILE:-pipery.jsonl}"

if [ -z "$app" ]; then
  echo "argocd_app is required for ArgoCD sync; skipping."
  printf '{"event":"argocd_sync","status":"skipped","reason":"missing_app"}\n' >> "$log"
  echo "::endgroup::"
  exit 0
fi

if ! command -v argocd >/dev/null 2>&1; then
  echo "argocd is not installed; cannot sync $app." >&2
  exit 1
fi

args=(app sync "$app" --timeout "$timeout")
[ "${INPUT_PRUNE:-false}" = "true" ] && args+=(--prune)
[ "${INPUT_FORCE:-false}" = "true" ] && args+=(--force)
[ -n "${INPUT_ARGOCD_SERVER:-}" ] && args+=(--server "$INPUT_ARGOCD_SERVER")
ARGOCD_AUTH_TOKEN="${INPUT_ARGOCD_TOKEN:-}" argocd "${args[@]}"
printf '{"event":"argocd_sync","status":"success","app":"%s"}\n' "$app" >> "$log"
echo "::endgroup::"
