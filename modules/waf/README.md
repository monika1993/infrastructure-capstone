# Module: waf

One AWS WAF web ACL (web firewall), in one of two modes:

| Mode | When | Behaviour |
|---|---|---|
| Edge | `required_header_name = null` | Allow by default; block floods (`rate_limit_per_5min`) and known attacks (`managed_rule_groups`). Use with `scope = "CLOUDFRONT"` (provider in **us-east-1**). |
| Door check | `required_header_name` set | Block by default; allow only requests carrying CloudFront's secret header. Use with `scope = "REGIONAL"` and `associate_resource_arns = [ALB ARN]`. |

Every rule sends CloudWatch metrics and keeps sampled requests.

Used by: `projects/03-ecs-fargate` (Step 8).