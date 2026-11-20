# Module: ec2

A self-healing group of identical web servers behind the load balancer.
Used by Project 1.

```
Load balancer ──► Target group ──► [server AZ a]  [server AZ b]   (private subnets)
                                         ▲              ▲
                       Auto Scaling Group keeps them running, replaces broken ones
```

## What it builds

| Resource | Why it exists |
|---|---|
| IAM role | The servers' "ID badge". |
| Role attachment: `AmazonSSMManagedInstanceCore` | Lets you log in with Session Manager, with **no SSH keys**. |
| Extra role policies (0 or more) | Extra permissions passed in, e.g. read the DB password (step 8). |
| Instance profile | The wrapper EC2 needs to attach the role to a server. |
| Launch template | The **recipe** for one server: latest Amazon Linux 2023, size, encrypted gp3 disk, APP guard, badge, start-up script, IMDSv2 only, no SSH key. |
| Auto Scaling Group | Keeps `min_size`..`max_size` servers running across the private subnets. Uses the load balancer health check: an unhealthy server is **replaced automatically**. Rolling replacement when the recipe changes. |
| Scaling policy | Adds/removes servers to keep average CPU near `cpu_target_percent`. |

## Start-up script (`user_data.sh.tftpl`)

Runs once when each server first boots:
1. Installs nginx (web server) and sets its port to `app_port`.
2. Reads the server's own ID and AZ (IMDSv2).
3. If `db_host` is set: checks the database port can be reached.
4. Writes a demo page showing instance ID, AZ and database status.

## Inputs

| Name | Default | Meaning |
|---|---|---|
| `name_prefix` | (required) | e.g. `retailco-webapp-dev` |
| `subnet_ids` | (required) | Private subnets, at least 2 |
| `security_group_ids` | (required) | The APP guard |
| `target_group_arns` | `[]` | Load balancer target group(s) to join |
| `instance_type` | `t3.micro` | Server size (x86) |
| `ami_ssm_parameter` | Amazon Linux 2023 x86 | Where to find the newest image |
| `min_size` / `max_size` / `desired_capacity` | `2` / `4` / `2` | Server counts |
| `cpu_target_percent` | `60` | Auto scaling CPU target |
| `root_volume_size_gb` | `10` | Disk size |
| `health_check_grace_period` | `180` | Seconds a new server gets to start |
| `enable_detailed_monitoring` | `false` | 1-minute metrics |
| `app_port` | `80` | Web server port |
| `app_name` / `environment` | `webapp` / `""` | Shown on the demo page |
| `db_host` / `db_port` | `""` / `5432` | Database check on the demo page (step 8) |
| `additional_policies` | `{}` | Extra permissions `{ name = JSON }` |
| `tags` | `{}` | Labels for servers and disks |

## Outputs

| Name | Used by |
|---|---|
| `asg_name` | Monitoring (step 9), finding the servers |
| `launch_template_id` / `launch_template_latest_version` | Information |
| `iam_role_name` / `iam_role_arn` | Information / extra permissions |
| `ami_id` | Information |

## Good to know

- **Log in to a server:** EC2 console → select the server → **Connect** → **Session Manager** → **Connect**.
- `desired_capacity` is only used when the group is first created. After that, auto scaling decides (between min and max), and Terraform does not reset it.
- Changing the recipe (e.g. `instance_type`) replaces servers a few at a time, keeping at least half serving users.
- Disks use AWS's own EBS encryption key. (A customer-managed key would need extra permissions for the Auto Scaling service.)