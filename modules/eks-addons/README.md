# Module: eks-addons

Installs the cluster essentials: EKS **managed add-ons** (installed and
patched by AWS) and the **AWS Load Balancer Controller** (Helm chart).

## What it builds

| Resource | Why it exists |
|---|---|
| EKS managed add-ons (one per entry) | `vpc-cni` (pod IPs), `coredns` (cluster DNS), `kube-proxy` (pod traffic), `metrics-server` (CPU/memory numbers). Newest version for the cluster's Kubernetes version unless pinned. Takes over the copies EKS installed by itself (`OVERWRITE`). |
| Helm release: aws-load-balancer-controller | Watches Ingress / Service objects and creates real ALBs / NLBs. 2 replicas, own IRSA role, region and VPC given directly, service mutator webhook off. |

## Inputs

| Name | Default | Meaning |
|---|---|---|
| `cluster_name` | (required) | Cluster to install into |
| `kubernetes_version` | (required) | Used to pick add-on versions |
| `region` | (required) | Told to the controller directly |
| `vpc_id` | (required) | Told to the controller directly |
| `managed_addons` | vpc-cni, coredns, kube-proxy | name -> `{ version, configuration_values, service_account_role_arn }` (all optional) |
| `enable_load_balancer_controller` | `true` | Install the controller |
| `load_balancer_controller_chart_version` | `3.7.0` | Chart version (match the IAM policy in the irsa module) |
| `load_balancer_controller_role_arn` | `null` | IRSA role (required when the controller is on) |
| `tags` | `{}` | Extra labels |

## Outputs

| Name | Meaning |
|---|---|
| `managed_addon_versions` | Add-on name -> installed version |
| `load_balancer_controller_chart_version` | Installed chart version |

## Needs from the root

A `helm` provider that can reach the cluster (endpoint, certificate and
`aws eks get-token`), configured in the project's `providers.tf`.