# Module: s3

Builds ONE secure S3 bucket. Call it once per bucket you need
(e.g. `logs`, `backups`). Used by all three projects.

## What it builds

| Resource | Why it exists |
|---|---|
| S3 bucket | The storage box. Name = `<name_prefix>-<bucket_purpose>-<account id>`, so it is unique worldwide. |
| Ownership controls | "The bucket owner owns every file." Turns off old-style ACL permissions, so only policies control access. |
| Public access block | Nothing in this bucket can ever be made public, even by mistake. |
| Versioning | Keeps old copies of changed/deleted files (an undo button). |
| Encryption | Every file is encrypted when saved. S3's own keys by default, or our KMS key if given. |
| Lifecycle rules | Automatic tidy-up: half-finished uploads after 7 days, old copies after N days, files after N days (optional). |
| Bucket policy | Rule 1: refuse anything not over HTTPS. Rule 2 (optional): let the load balancer write access logs. |

## Inputs

| Name | Default | Meaning |
|---|---|---|
| `name_prefix` | (required) | e.g. `retailco-webapp-dev` |
| `bucket_purpose` | (required) | Short word, 2-12 chars, e.g. `logs` |
| `force_destroy` | `false` | `true` lets destroy delete a bucket that still has files (dev only) |
| `versioning_enabled` | `true` | Keep old copies of files |
| `kms_key_arn` | `null` | Our own encryption key. Must stay `null` for load balancer log buckets. |
| `expire_objects_after_days` | `0` | Delete files after N days (0 = never) |
| `noncurrent_versions_expire_after_days` | `30` | Delete old copies after N days |
| `allow_alb_log_delivery` | `false` | Let the load balancer write logs here |
| `extra_policy_json` | `null` | Extra policy rules for special cases |
| `tags` | `{}` | Extra labels |

## Outputs

| Name | Used by |
|---|---|
| `bucket_id` | The bucket name. The load balancer module uses it for access logs. |
| `bucket_arn` | Permissions (IAM policies) |
| `bucket_domain_name` | Information |
| `bucket_regional_domain_name` | CloudFront (Project 3) |

## Good to know

- Bucket names must be 63 characters or less. If `client_name` + `project_name` + `environment` + `bucket_purpose` are too long, Terraform stops with a clear message.
- The load balancer permission uses the AWS load balancer account for the region. This works in all long-standing regions, including London (eu-west-2).