# Module: security-groups

The 3 firewalls ("security groups") of a three-tier app: one guard per tier.
Used by Project 1 and Project 3.

```
Internet ──(80)──► [ALB guard] ──(app_port)──► [APP guard] ──(db_port)──► [DB guard]
                                                    │
                                                    └──(443)──► internet via NAT
```

Each tier only accepts traffic from the tier directly above it.
Anything not listed below is blocked.

## What it builds

| Resource | Why it exists |
|---|---|
| ALB security group | Guard for the load balancer |
| App security group | Guard for the app servers |
| DB security group | Guard for the database |
| Rules (separate resources) | What each guard lets in and out (table below) |

## The rules

| Guard | Direction | Port | From / To |
|---|---|---|---|
| ALB | IN | `alb_ingress_ports` (80) | `alb_ingress_cidr_blocks` (everyone, or your IP) |
| ALB | IN | `alb_ingress_ports` | `alb_ingress_prefix_list_ids` (Project 3: CloudFront only) |
| ALB | OUT | `app_port` | App guard only |
| App | IN | `app_port` | ALB guard only |
| App | OUT | 443 | Internet via NAT (updates, AWS APIs, Session Manager) |
| App | OUT | `db_port` | DB guard only |
| DB | IN | `db_port` | App guard only |
| DB | OUT | none | The database never starts connections |

Rules point at the other guard, not at IP addresses. When servers are replaced
or scaled, the rules keep working automatically.

## Inputs

| Name | Default | Meaning |
|---|---|---|
| `name_prefix` | (required) | e.g. `retailco-webapp-dev` |
| `vpc_id` | (required) | From the vpc module |
| `alb_ingress_ports` | `[80]` | Ports users can reach. Add 443 with a certificate. |
| `alb_ingress_cidr_blocks` | `["0.0.0.0/0"]` | Who may reach the load balancer |
| `alb_ingress_prefix_list_ids` | `[]` | AWS-managed IP lists (Project 3: CloudFront) |
| `app_port` | `80` | Port the app listens on |
| `db_port` | `5432` | Database port (5432 PostgreSQL, 3306 MySQL) |
| `app_egress_https_cidr_blocks` | `["0.0.0.0/0"]` | Where app servers may call out on 443 |
| `tags` | `{}` | Extra labels |

## Outputs

| Name | Used by |
|---|---|
| `alb_security_group_id` | Load balancer (step 6) |
| `app_security_group_id` | App servers (step 7) |
| `db_security_group_id` | Database (step 8) |

## Good to know

- No SSH (port 22) rule exists anywhere. Logging in to servers uses Session Manager over HTTPS instead.
- Security groups are free.