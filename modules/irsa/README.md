# Module: irsa

IRSA = **IAM Roles for Service Accounts**. Builds ONE IAM role that only
the listed Kubernetes service accounts (of ONE cluster) can use. Each app
gets its own small badge instead of borrowing the node's badge.

## What it builds

| Resource | Why it exists |
|---|---|
| IAM role | The app's own badge. Trust rule: only tokens from this cluster's OIDC provider, meant for AWS STS, for the listed `namespace:name` service accounts |
| Managed policy attachments (optional) | AWS ready-made permission sets |
| Inline policies (optional) | Small custom permission sets |
| Load balancer controller policy (optional preset) | The official AWS Load Balancer Controller permissions (v3.7.0), created as a managed policy and attached |

## Inputs

| Name | Default | Meaning |
|---|---|---|
| `role_name` | (required) | e.g. `retailco-eks-dev-aws-load-balancer-controller` (max 57 chars) |
| `oidc_provider_arn` | (required) | eks module output `oidc_provider_arn` |
| `oidc_issuer` | (required) | eks module output `oidc_issuer` (no https://) |
| `service_accounts` | (required) | e.g. `["kube-system:aws-load-balancer-controller"]` |
| `policy_arns` | `[]` | AWS managed policies to attach |
| `inline_policies` | `{}` | name -> policy JSON |
| `attach_load_balancer_controller_policy` | `false` | Preset for the AWS Load Balancer Controller |
| `tags` | `{}` | Extra labels |

## Outputs

| Name | Used by |
|---|---|
| `role_arn` | The service account annotation `eks.amazonaws.com/role-arn` (Helm chart, Step 7) |
| `role_name` | Information |