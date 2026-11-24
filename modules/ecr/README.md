# Module: ecr

Builds private **image stores** (Amazon ECR repositories), one per app.
A container image is your app packed with everything it needs to run;
EKS (Project 2) and ECS (Project 3) download images from here.

## What it builds

| Resource | Why it exists |
|---|---|
| ECR repository (one per name) | The private store for one app's images. Name = `<name_prefix>/<app>`, e.g. `retailco-eks-dev/sample-app`. Tags are immutable by default, every push is scanned for known security holes, and images are encrypted (with our KMS key if given). |
| Lifecycle policy (one per repository) | Automatic tidy-up: delete untagged images after N days, keep only the newest N images. |

Who may push or pull is not set here: EKS nodes get read access through
the node role (eks module), and a build pipeline gets push access through
a GitHub role (00-github-access, `additional_roles`).

## Inputs

| Name | Default | Meaning |
|---|---|---|
| `name_prefix` | (required) | e.g. `retailco-eks-dev` |
| `repository_names` | (required) | One per app, e.g. `["sample-app"]` |
| `image_tag_mutability` | `IMMUTABLE` | A tag can never be overwritten (safer for GitOps) |
| `scan_on_push` | `true` | Scan each new image for known security holes |
| `kms_key_arn` | `null` | Our own key; `null` = AWS's own encryption. Changing it later replaces the repository. |
| `force_delete` | `false` | `true` lets destroy delete a repository that still has images (dev only) |
| `max_image_count` | `30` | Keep only the newest N images |
| `untagged_image_expiry_days` | `7` | Delete untagged images after N days |
| `tags` | `{}` | Extra labels |

## Outputs

| Name | Used by |
|---|---|
| `repository_urls` | The image address used in the Kubernetes files (gitops-apps repo) and by the build pipeline |
| `repository_arns` | IAM policies |
| `registry_id` | The account that owns the registry (used when logging Docker in to ECR) |