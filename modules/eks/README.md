# Module: eks

Builds ONE Kubernetes cluster (Amazon EKS) with ONE managed group of
worker servers (nodes). AWS runs the control plane ("the brain"); our
containers run on the nodes.

## What it builds

| Resource | Why it exists |
|---|---|
| Cluster IAM role (+ AmazonEKSClusterPolicy) | The control plane's badge, so it can manage network cards in our VPC |
| Cluster KMS policy | Lets the control plane use our key to encrypt Kubernetes secrets |
| CloudWatch log group | Control plane logs (api, audit, authenticator ...), encrypted, with a retention period |
| EKS cluster | The Kubernetes control plane. Private + optional public API endpoint, login only through access entries, secrets encrypted with our key, STANDARD support only (no surprise extended-support charges) |
| OIDC provider | Trust link for IRSA: lets single apps get their own AWS permissions (irsa module) |
| Node IAM role (+ 4 AWS policies) | Badge for the nodes: join the cluster, give pods IPs, pull images from ECR, Session Manager |
| Launch template | Node recipe: IMDSv2 only with hop limit 1 (containers cannot borrow the node badge), encrypted gp3 disk |
| Managed node group | The worker servers. AWS creates, updates and replaces them for us |
| Access entries + policy associations | Who may use kubectl: admins (full) and viewers (read-only, including secrets) |

## Inputs

| Name | Default | Meaning |
|---|---|---|
| `cluster_name` | (required) | e.g. `retailco-eks-dev` |
| `kubernetes_version` | (required) | e.g. `1.37` - a version in standard support |
| `subnet_ids` | (required) | Private subnets in at least 2 AZs |
| `endpoint_public_access` | `true` | API reachable from the internet (laptop, GitHub runners) |
| `public_access_cidrs` | `["0.0.0.0/0"]` | Which IPs may reach the public API |
| `enabled_log_types` | `["api","audit","authenticator"]` | Control plane logs to keep |
| `log_retention_days` | `30` | Days to keep those logs |
| `enable_secrets_encryption` | `true` | Encrypt secrets with `kms_key_arn` |
| `kms_key_arn` | `null` | Our key (secrets + log group) |
| `enable_irsa` | `true` | Create the OIDC trust link |
| `node_instance_types` | `["t3.medium"]` | Node sizes |
| `node_capacity_type` | `ON_DEMAND` | Or `SPOT` (cheaper, can be taken back) |
| `node_ami_type` | `AL2023_x86_64_STANDARD` | Node operating system |
| `node_desired_size` / `node_min_size` / `node_max_size` | `2` / `2` / `3` | How many nodes |
| `node_disk_size_gb` | `30` | Disk per node |
| `node_labels` | `{}` | Kubernetes labels on the nodes |
| `admin_principal_arns` | `[]` | Full admins (e.g. apply role, your login) |
| `viewer_principal_arns` | `[]` | Read-only (e.g. plan role) |
| `tags` | `{}` | Extra labels |

## Outputs

| Name | Used by |
|---|---|
| `cluster_name`, `cluster_endpoint`, `cluster_certificate_authority_data` | helm provider (Step 6), kubectl |
| `cluster_arn`, `cluster_version`, `cluster_security_group_id` | Information, other modules |
| `oidc_provider_arn`, `oidc_issuer` | irsa module (trust rules) |
| `node_role_name`, `node_group_name` | Information |