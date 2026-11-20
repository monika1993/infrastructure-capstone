# Module: rds

The data tier: a private PostgreSQL database whose admin password is created
by AWS and kept in Secrets Manager. Used by Project 1 and Project 3.

```
App servers ──(5432, DB guard)──► PostgreSQL (database subnets, no internet)
                                       │
                                       └─ password: created by AWS, stored in
                                          Secrets Manager, locked with our KMS
                                          key, changed automatically
```

## What it builds

| Resource | Why it exists |
|---|---|
| DB subnet group | The database may only live in these (database) subnets. |
| Parameter group | Database settings. Here: `rds.force_ssl = 1`, so only encrypted connections are accepted. |
| DB instance | The PostgreSQL database: encrypted gp3 disk (our KMS key), private, behind the DB guard, daily backups, automatic security patches. |
| Secrets Manager secret (made by AWS) | Created automatically because of `manage_master_user_password = true`. Holds the username and a strong random password, locked with our KMS key, changed automatically. |

The module also returns a ready-made permission (`read_secret_policy_json`)
that the ec2 module attaches to the servers, so the app can read the password.

## dev vs prod (set in the project's .tfvars)

| Setting | dev | prod |
|---|---|---|
| Size | db.t4g.micro | db.t4g.small |
| Standby copy in a second AZ (`multi_az`) | no | yes, takes over automatically |
| Backups kept | 1 day | 7 days |
| Disk grows by itself | no | up to 100 GB |
| Deletion protection | off | on |
| Final backup on destroy | no | yes (`<name>-db-final`) |
| Setting changes | immediately | in the maintenance window |

## Inputs

| Name | Default | Meaning |
|---|---|---|
| `name_prefix` | (required) | e.g. `retailco-webapp-dev` |
| `subnet_ids` | (required) | Database subnets, at least 2 |
| `security_group_ids` | (required) | The DB guard |
| `engine_version` | `17` | PostgreSQL major version |
| `instance_class` | `db.t4g.micro` | Database server size |
| `allocated_storage_gb` | `20` | Starting disk size |
| `max_allocated_storage_gb` | `0` | Automatic disk growth limit (0 = off) |
| `db_name` | `webapp` | Database name inside PostgreSQL |
| `master_username` | `app_admin` | Admin user (password lives in Secrets Manager) |
| `port` | `5432` | Must match the DB guard |
| `kms_key_arn` | `null` | Our key for the disk and the secret |
| `multi_az` | `false` | Standby copy in a second AZ |
| `backup_retention_days` | `7` | 1 to 35 |
| `deletion_protection` | `false` | AWS refuses to delete it |
| `skip_final_snapshot` | `false` | No last backup on destroy |
| `apply_immediately` | `false` | Apply changes now vs maintenance window |
| `tags` | `{}` | Extra labels |

## Outputs

| Name | Used by |
|---|---|
| `address`, `port`, `db_name`, `master_username` | The app (connection details) |
| `master_user_secret_arn` | Where the password is |
| `read_secret_policy_json` | ec2 module: lets the servers read the password |
| `db_instance_identifier` | Monitoring: low disk alarm (step 9) |

## Good to know

- The password is **never** in the code, the .tfvars files or the Terraform outputs.
- The secret's name starts with `rds!`. In a terminal, put its ARN in **single quotes**, because `!` has a special meaning inside double quotes.
- Creating or deleting the database takes about 5 to 10 minutes.
- To destroy prod you must first set `db_deletion_protection = false` and apply.