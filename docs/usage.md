# Using Pipery ArgoCD CD

CD pipeline for ArgoCD: update image tag → sync application → wait for Argo rollout

## Recommended workflow

1. Pin the action to a major tag in production workflows.
2. Keep a representative test project in the repository and point `test_project_path` at it.
3. Emit a `pipery.jsonl` build log during the action run and keep `test_log_path` pointed at it.
4. Make the action consume that path via the configured test input.
5. Keep changelog entries under `## [Unreleased]` until you cut a release.
6. Regenerate docs before publishing a new version.

## Example

```yaml
name: Example
on: [push]

jobs:
  run-action:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: pipery-dev/pipery-argocd-cd@v3
        with:
          project_path: .
          config_file: .pipery/config.yaml
          argocd_server: 
          argocd_app: 
          argocd_token: 
          image_name: 
          image_tag: ${{ github.sha }}
          sync_timeout: 300
          prune: false
          force: false
          skip_update: false
          skip_sync: false
          skip_status_check: false
          log_file: pipery.jsonl
```

## Publish Helm chart updates to a GitOps repository

Set `publish_helm_chart_update` to write an ArgoCD Application and image tag values override into a separate repository such as `pipery-dev/pipery-argocd`.

```yaml
- uses: pipery-dev/pipery-argocd-cd@main
  with:
    publish_helm_chart_update: "true"
    argocd_repository: pipery-dev/pipery-argocd
    argocd_repository_token: ${{ secrets.PIPERY_ARGOCD_TOKEN }}
    app_name: pipery-deploy-bot
    app_namespace: pipery
    chart_path: charts/pipery-deploy-bot
    chart_target_revision: ${{ github.ref_name }}
    image_repository: ghcr.io/${{ github.repository }}
    image_tag: ${{ github.ref_type == 'tag' && github.ref_name || github.sha }}
```

The action updates:

- `applications/<app_name>/application.yaml`
- `applications/<app_name>/values.yaml`
