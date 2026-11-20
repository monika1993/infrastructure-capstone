# Module: vpc

The private network that every project sits in. Used by all three projects.

## What it builds

| Resource | How many | Why it exists |
|---|---|---|
| VPC | 1 | Your own private, fenced-off area inside AWS. |
| Default security group (locked) | 1 | AWS makes one automatically. We remove all its rules so nothing uses it by mistake. |
| Internet Gateway | 1 | The front gate between the VPC and the internet. Only public subnets use it. |
| Public subnets | 1 per AZ | For the load balancer and NAT gateways only. Servers here do NOT get public IPs. |
| Private subnets | 1 per AZ | For web/app servers and containers. Not reachable from the internet. |
| Database subnets | 1 per AZ | For databases only. No route to the internet at all. |
| Elastic IP + NAT Gateway | 0, 1, or 1 per AZ | A one-way door: private servers can go out (updates), nobody can come in. |
| Route tables + associations | public 1, private 1 per AZ, database 1 | Signposts telling traffic where to go from each subnet. |
| S3 gateway endpoint | 0 or 1 | A free private shortcut to S3 that skips the NAT gateway. |
| CloudWatch log group + IAM role + flow log | 0 or 1 each | Records network connections for troubleshooting and audits. |

## How subnets are numbered (automatic)

With `vpc_cidr = "10.10.0.0/16"`:

| Tier | AZ a | AZ b | AZ c |
|---|---|---|---|
| public | 10.10.0.0/24 | 10.10.1.0/24 | 10.10.2.0/24 |
| private | 10.10.10.0/24 | 10.10.11.0/24 | 10.10.12.0/24 |
| database | 10.10.20.0/24 | 10.10.21.0/24 | 10.10.22.0/24 |

## NAT gateway modes

| Mode | Approx. cost (London) | Keeps working if one AZ fails? | Use for |
|---|---|---|---|
| `none` | $0 | n/a (private subnets have no internet) | Quick network-only tests |
| `single` | ~$35/month + data | No | dev |
| `per_az` | ~$35/month per AZ + data | Yes | prod |

## Inputs

| Name | Default | Meaning |
|---|---|---|
| `name_prefix` | (required) | Name at the start of everything, e.g. `retailco-webapp-dev` |
| `vpc_cidr` | (required) | IP range for the VPC, e.g. `10.10.0.0/16` |
| `az_count` | `2` | Number of AZs (2 to 6) |
| `subnet_newbits` | `8` | Subnet size. Leave as is. |
| `nat_gateway_mode` | `single` | `none`, `single` or `per_az` |
| `enable_s3_gateway_endpoint` | `true` | Free S3 shortcut on/off |
| `enable_flow_logs` | `true` | Flow logs on/off |
| `flow_logs_retention_days` | `30` | Days to keep flow logs |
| `public_subnet_tags` / `private_subnet_tags` | `{}` | Extra labels (Project 2 uses these) |
| `tags` | `{}` | Extra labels on everything |

## Outputs

| Name | Used by |
|---|---|
| `vpc_id` | security groups, load balancer, EKS, ECS |
| `public_subnet_ids` | load balancer |
| `private_subnet_ids` | servers, EKS nodes, ECS tasks |
| `database_subnet_ids` | RDS |
| `availability_zones`, `vpc_cidr_block`, `*_subnet_cidrs` | information / other rules |
| `private_route_table_ids`, `database_route_table_id` | future network add-ons |
| `nat_gateway_public_ips` | allow-lists on outside systems |
| `flow_logs_log_group_name` | finding the flow logs in CloudWatch |