# Module: codedeploy

Blue/green releases for one ECS service with **AWS CodeDeploy**, plus an optional
GitHub (OIDC) role that lets an app repo's pipeline push an image and start a
release.

Release flow: new tasks start in the **green** target group -> health checks pass
-> port 80 switches from blue to green -> old tasks kept for
`blue_termination_wait_minutes` (instant rollback) -> old tasks stopped.
Failure or a fired alarm -> automatic rollback.

| Input | Meaning |
|---|---|
| `listener_arns` | Port 80 listener CodeDeploy switches. |
| `blue_target_group_name` / `green_target_group_name` | The two target groups from the alb module. |
| `deployment_config_name` | All at once (dev) or canary/linear (prod). |
| `github_deploy_subjects` | Repos/branches allowed to release. Empty = no pipeline role. |

Used by: `projects/03-ecs-fargate` (Step 7).