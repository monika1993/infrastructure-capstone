# Module: kms

Builds ONE customer-managed encryption key: the client's own key.
Used by all three projects.

The key never leaves AWS. Services ask AWS "lock this data with key X" or
"unlock it", and AWS checks the key's rules (the key policy) first.

## What it builds

| Resource | Why it exists |
|---|---|
| KMS key | The encryption key. Rotated automatically every year. |
| Key policy (inside the key) | The rules: who and which AWS services may use the key. |
| Alias | A friendly name, e.g. `alias/retailco-webapp-dev`, so people can find it. |

## The key policy rules

| Rule | Always? | Meaning |
|---|---|---|
| `AccountAdministersKey` | Yes | The AWS account is in charge. Normal IAM permissions then decide which people/roles may use it. Never remove this rule, or nobody can manage the key. |
| `AllowCloudWatchLogs` | If `allow_cloudwatch_logs = true` | CloudWatch Logs may encrypt log groups, only for this account and region. |
| `AllowListedAwsServices` | If `service_principals` is not empty | Listed AWS services may lock/unlock, e.g. CloudWatch alarms sending to an encrypted alert topic. |

## Inputs

| Name | Default | Meaning |
|---|---|---|
| `name_prefix` | (required) | Used in the alias, e.g. `retailco-webapp-dev` |
| `description` | (required) | Shown in the console |
| `deletion_window_in_days` | `30` | Safety wait (7 to 30 days) before the key is really deleted |
| `enable_key_rotation` | `true` | Yearly automatic rotation |
| `allow_cloudwatch_logs` | `true` | Allow encrypted log groups |
| `service_principals` | `[]` | Extra AWS services allowed to use the key |
| `tags` | `{}` | Extra labels |

## Outputs

| Name | Used by |
|---|---|
| `key_arn` | Alerts topic (step 4), database and its password (step 8) |
| `key_id` | Information |
| `alias_name` / `alias_arn` | Finding the key in the console |

## Good to know

- **Destroy does not delete the key straight away.** It goes into "Pending deletion" for `deletion_window_in_days` days. You can cancel during that time. This protects against losing data that was locked with the key.
- Each destroy + apply in dev makes a **new** key, and the old one waits in "Pending deletion". That is normal.
- Load balancer log buckets must NOT use this key. AWS only supports S3's own encryption for those.