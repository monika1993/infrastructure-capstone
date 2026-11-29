# Module: argocd

Installs **Argo CD** (GitOps) into an EKS cluster and points it at one
folder of a private Git repo. Whatever is in that folder runs in the
cluster; changes in Git are applied automatically, changes made by hand are
undone.

## What it builds

| Resource | Why it exists |
|---|---|
| Data: SSM parameter (SecureString) | Reads the repo's read-only SSH deploy key. Created once by hand, never in Git. |
| Helm release: argo-cd | The GitOps engine. Dex (SSO) and notifications off. Knows the repo and its key. |
| terraform_data: cleanup_on_destroy | Destroy-time only: deletes all Applications and Ingresses first, so the AWS load balancers they created are removed before Argo CD and the load balancer controller go away. Needs `aws` and `kubectl`. |
| Helm release: argocd-apps | The root Application `apps`: deploy everything under `apps_path`, prune removed files, undo manual changes. |

## Inputs

| Name | Default | Meaning |
|---|---|---|
| `cluster_name` | (required) | Cluster (for the clean-up step) |
| `region` | (required) | AWS region |
| `namespace` | `argocd` | Argo CD namespace |
| `argocd_chart_version` | `10.20.0` | argo-cd chart version |
| `argocd_apps_chart_version` | `2.0.10` | argocd-apps chart version |
| `repo_name` | `gitops-apps` | Name of the repo inside Argo CD |
| `repo_url` | (required) | SSH address, `git@github.com:<org>/<repo>.git` |
| `repo_ssh_key_parameter` | (required) | SSM SecureString name holding the private deploy key |
| `target_revision` | `main` | Branch or tag to follow |
| `apps_path` | (required) | Folder for this environment, e.g. `environments/dev` |

## Outputs

| Name | Meaning |
|---|---|
| `namespace` | Argo CD namespace |
| `argocd_chart_version` | Installed chart version |
| `root_app_name` | `apps` |

## Needs from the root

A `helm` provider that can reach the cluster (see the project's
`providers.tf`). Must be installed AFTER the load balancer controller
(root `depends_on`), so it is removed BEFORE it at destroy time.