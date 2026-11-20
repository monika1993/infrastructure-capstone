# Module: alb

The front door of the website: an Application Load Balancer (ALB).
Used by Project 1 (EC2 servers) and Project 3 (ECS containers).

```
Users ──► Listener (80) ──► Load balancer ──► Target group ──► healthy servers
                                  │
                                  └──► access logs ──► S3 logs bucket
```

## What it builds

| Resource | How many | Why it exists |
|---|---|---|
| Load balancer | 1 | Receives users in the public subnets (2+ AZs) and shares them across healthy servers. |
| Target group "blue" | 1 | The list of servers, plus the health check that decides who receives users. |
| Target group "green" | 0 or 1 | Project 3 only: second group for blue/green releases. |
| Listener port 80 | 1 | No certificate: forwards to blue. With certificate: redirects to HTTPS. |
| Listener port 443 | 0 or 1 | Only with a certificate: HTTPS, forwards to blue. |
| Test listener | 0 or 1 | Project 3 only: test port that forwards to green. |

## Health checks (how "unhealthy servers" are detected)

Every `health_check_interval` seconds (15) the load balancer asks each server
for `health_check_path` (`/`). It expects `health_check_matcher` (`200`).

- `unhealthy_threshold` (3) failures in a row → server taken out, users go to the others.
- `healthy_threshold` (2) passes in a row → server receives users again.

## Inputs

| Name | Default | Meaning |
|---|---|---|
| `name_prefix` | (required) | e.g. `retailco-webapp-dev` (shortened to fit AWS's 32-character limit) |
| `vpc_id` | (required) | From the vpc module |
| `subnet_ids` | (required) | Public subnets, at least 2 |
| `security_group_ids` | (required) | The ALB guard from security-groups |
| `internal` | `false` | `true` = only reachable inside the VPC |
| `target_port` | `80` | Port the app listens on |
| `target_type` | `instance` | `instance` (EC2, Project 1) or `ip` (ECS Fargate, Project 3) |
| `health_check_path` | `/` | Page checked on each server |
| `health_check_matcher` | `200` | Answer code that means healthy |
| `health_check_interval` | `15` | Seconds between checks |
| `healthy_threshold` / `unhealthy_threshold` | `2` / `3` | Checks in a row to go in / out |
| `deregistration_delay` | `30` | Seconds to finish requests before a server is removed |
| `certificate_arn` | `null` | HTTPS certificate. `null` = HTTP only. |
| `ssl_policy` | TLS 1.2/1.3 policy | HTTPS settings |
| `access_logs_bucket` | `null` | S3 bucket for access logs |
| `enable_deletion_protection` | `false` | `true` = AWS refuses to delete it (prod) |
| `idle_timeout` | `60` | Seconds an idle connection stays open |
| `create_green_target_group` | `false` | Project 3 blue/green |
| `test_listener_port` | `null` | Project 3 test port |
| `tags` | `{}` | Extra labels |

## Outputs

| Name | Used by |
|---|---|
| `dns_name` | You: open `http://<dns_name>` in a browser |
| `blue_target_group_arn` | App servers join this group (step 7) |
| `alb_arn_suffix`, `blue_target_group_arn_suffix` | CloudWatch alarms (step 9) |
| `alb_arn`, `zone_id`, listener ARNs, green outputs | Later steps / Project 3 |

## Good to know

- With no servers yet, the website answers **503 Service Temporarily Unavailable**. That is correct: the front door works, there is just nobody behind it.
- Access logs arrive in the logs bucket about every 5 minutes, under `AWSLogs/<account>/elasticloadbalancing/`.
- With deletion protection on (prod), `terraform destroy` fails until you set it to `false` and apply first.
- Cost: roughly $0.60 a day plus a small charge per traffic used.