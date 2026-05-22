# Pipery ArgoCD CD

CD pipeline for ArgoCD: update image tag → sync application → wait for Argo rollout

## Status

- Owner: `pipery-dev`
- Repository: `pipery-argocd-cd`
- Marketplace category: `continuous-integration`
- Current version: `1.0.4`

## Usage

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

## Inputs

| Name | Required | Default | Description |
| --- | --- | --- | --- |
| `project_path` | no | `.` | Path to the project source tree. |
| `config_file` | no | `.pipery/config.yaml` | Path to the pipery config file. |
| `argocd_server` | no | `` | ArgoCD server URL (e.g. argocd.example.com). |
| `argocd_app` | no | `` | ArgoCD application name. |
| `argocd_token` | no | `` | ArgoCD authentication token. |
| `image_name` | no | `` | Container image name to update in ArgoCD. |
| `image_tag` | no | `${{ github.sha }}` | Container image tag to deploy. |
| `sync_timeout` | no | `300` | Seconds to wait for ArgoCD sync. |
| `prune` | no | `false` | Prune resources during sync. |
| `force` | no | `false` | Force sync even if app is in sync. |
| `skip_update` | no | `false` | Skip image tag update step. |
| `skip_sync` | no | `false` | Skip ArgoCD sync step. |
| `skip_status_check` | no | `false` | Skip rollout status check. |
| `log_file` | no | `pipery.jsonl` | Path to write the JSONL log file. |
| `publish_helm_chart_update` | no | `false` | Publish an ArgoCD Application and values override to a GitOps repository. |
| `validate_helm_chart` | no | `false` | Run Helm dependency update, lint, and template for chart_path. |
| `argocd_repository` | no | `` | GitHub repository that stores ArgoCD applications, for example pipery-dev/pipery-argocd. |
| `argocd_repository_branch` | no | `main` | Branch to update in the ArgoCD repository. |
| `argocd_repository_token` | no | `` | Token with write access to the ArgoCD repository. |
| `app_name` | no | `` | ArgoCD application name. Defaults to the current repository name. |
| `app_namespace` | no | `default` | Kubernetes namespace for the deployed application. |
| `chart_repo_url` | no | `` | Git URL containing the Helm chart. Defaults to the current GitHub repository. |
| `chart_path` | no | `` | Path to the Helm chart inside chart_repo_url. |
| `chart_target_revision` | no | `` | Git revision ArgoCD should use for the chart. Defaults to github.ref_name. |
| `image_repository` | no | `` | Container image repository to write into the values override. |
| `helm_values` | no | `` | Additional Helm values YAML to append to the generated ArgoCD values override. |
| `deploy_values_path` | no | `` | Path to a Helm values YAML file to append to the generated ArgoCD values override. |
| `commit_user_name` | no | `pipery-argocd-cd` | Git user name for ArgoCD repository commits. |
| `commit_user_email` | no | `pipery-argocd-cd@users.noreply.github.com` | Git user email for ArgoCD repository commits. |

## Outputs

No outputs.

## Development

This repository is managed with `pipery-tooling`.

```bash
pipery-actions test --repo .
pipery-actions docs --repo .
pipery-actions release --repo . --dry-run
```

By default, `pipery-actions test --repo .` executes the action against `test-project` and validates `pipery.jsonl`.

## Marketplace Release Flow

1. Update the implementation and changelog.
2. Run `pipery-actions release --repo .`.
3. Push the created git tag and major tag alias.
4. Publish the GitHub release.
