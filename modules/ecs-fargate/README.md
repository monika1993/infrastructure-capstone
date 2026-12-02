# Module: ecs-fargate

Runs one app as containers on **AWS Fargate** (no servers to manage), in private
subnets, behind a load balancer target group.

Creates: cluster, encrypted log group, start-up role (execution role), app role
(task role), task definition, service, CPU autoscaling.

| Input | Meaning |
|---|---|
| `container_image` | Image for the FIRST version only. Releases (CodeDeploy) bring new images. |
| `environment` / `secrets` | Plain settings / secret settings (read from Secrets Manager at start). |
| `target_group_arn` | Blue target group the first version joins. |
| `deployment_controller` | `CODE_DEPLOY` (blue/green) or `ECS` (rolling). |

After the first apply, Terraform ignores the service's task definition, load
balancer and desired count - CodeDeploy and autoscaling own them.

Used by: `projects/03-ecs-fargate` (Step 6).