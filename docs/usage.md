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
      - uses: pipery-dev/pipery-argocd-cd@v1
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
          publish_helm_chart_update: false
          validate_helm_chart: false
          argocd_repository: 
          argocd_repository_branch: main
          argocd_repository_token: 
          app_name: 
          app_namespace: default
          chart_repo_url: 
          chart_path: 
          chart_target_revision: 
          image_repository: 
          helm_values: 
          deploy_values_path: 
          commit_user_name: pipery-argocd-cd
          commit_user_email: pipery-argocd-cd@users.noreply.github.com
```
