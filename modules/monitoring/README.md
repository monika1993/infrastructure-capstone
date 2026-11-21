# Module: monitoring

Alarms that email the team when something is wrong, plus a dashboard.
Used by Project 1 and Project 3.

```
Load balancer ─┐                            ┌─► ALARM email ─► team
Servers ───────┼─► CloudWatch metrics ─► Alarms ─► SNS topic
Database ──────┘                            └─► OK email (problem over)
```

## The alarms

| Alarm | Fires when | What it means |
|---|---|---|
| `<prefix>-alb-5xx-errors` | Load balancer 5xx > `alb_5xx_threshold` in 5 min | Users get 502/503/504: usually no healthy server answered |
| `<prefix>-app-5xx-errors` | App 5xx > `alb_5xx_threshold` in 5 min | The app on the servers is failing |
| `<prefix>-unhealthy-servers` | Unhealthy servers > `unhealthy_host_threshold` for 3 min | A server fails its health check (Auto Scaling should replace it) |
| `<prefix>-site-down-no-healthy-servers` | Healthy servers < 1 for 3 min | URGENT: the website is down |
| `<prefix>-db-low-disk` | Free database disk < `rds_free_storage_threshold_gb` | The database will stop when the disk is full |
| `<prefix>-db-high-cpu` | Database CPU > `rds_cpu_threshold_percent` for 15 min | The app may be slow |

Every alarm emails the alert topic when it fires (ALARM) and, if
`send_ok_notifications = true`, again when it recovers (OK).

## Dashboard: `<prefix>-overview`

Website requests and errors · healthy vs unhealthy servers ·
web server CPU · database free disk and CPU.

## Inputs

| Name | Default | Meaning |
|---|---|---|
| `name_prefix` | (required) | e.g. `retailco-webapp-dev` |
| `alarm_topic_arn` | (required) | Alert topic from the alerts module |
| `send_ok_notifications` | `true` | Also email when an alarm recovers |
| `enable_load_balancer_alarms` | `false` | On/off: error and server-health alarms |
| `enable_database_alarms` | `false` | On/off: database disk and CPU alarms |
| `alb_arn_suffix` | `null` | Load balancer to watch (null = skip its alarms) |
| `target_group_arn_suffix` | `null` | Target group for the server health alarms |
| `asg_name` | `null` | Auto Scaling Group for the dashboard |
| `db_instance_identifier` | `null` | Database to watch (null = skip database alarms) |
| `alb_5xx_threshold` | `10` | Errors per 5 minutes |
| `unhealthy_host_threshold` | `0` | Unhealthy servers allowed |
| `rds_free_storage_threshold_gb` | `2` | Minimum free disk |
| `rds_cpu_threshold_percent` | `80` | Database CPU limit |
| `create_dashboard` | `true` | Create the dashboard |
| `tags` | `{}` | Extra labels |

## Outputs

| Name | Meaning |
|---|---|
| `alarm_names` | All alarm names (handy for testing) |
| `dashboard_name` | The dashboard to open in CloudWatch |

## Good to know

- **Test an alarm without breaking anything:**
  `aws cloudwatch set-alarm-state --alarm-name <name> --state-value ALARM --state-reason "test"`
  An email arrives; the alarm returns to its real state at the next check.
- Right after a fresh apply, `site-down-no-healthy-servers` may fire once while the servers are still starting, then send an OK email. That is expected.
- Alarms can only email because the KMS key allows `cloudwatch.amazonaws.com` (step 3) and the topic policy allows CloudWatch to publish (step 4).
- The on/off switches must be plain `true`/`false`. Terraform has to know during
  `plan` how many alarms to create, and IDs of new resources are only known after `apply`.
- Cost: about $0.10 per alarm per month; dashboards: first 3 free.