# Module: backup

Daily backups with **AWS Backup**: a vault encrypted with the client's key, a
daily plan (`schedule`, `retention_days`), a selection of resources
(`resource_arns`, e.g. the database), and the role AWS Backup uses.

`force_destroy = true` (dev) lets destroy remove the vault with its backups;
keep it `false` in prod.

Used by: `projects/03-ecs-fargate` (Step 9).