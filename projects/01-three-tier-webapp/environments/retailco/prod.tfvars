# -----------------------------------------------------------------------------
# retailco / prod
# Same code as dev, bigger and more resilient settings.
# -----------------------------------------------------------------------------

# Who and where
client_name  = "retailco"
project_name = "webapp"
environment  = "prod"
aws_region   = "eu-west-2"
owner        = "platform-team"

additional_tags = {
  CostCentre = "retailco-prod"
}

# Network - prod uses 3 AZs and a NAT gateway in each, so losing one AZ
# does not cut the other AZs off from the internet.
vpc_cidr                 = "10.20.0.0/16" # different range from dev, so they could be connected later
az_count                 = 3
nat_gateway_mode         = "per_az"
enable_flow_logs         = true
flow_logs_retention_days = 90

# Storage - prod: never delete a bucket with files in it, keep logs a year
logs_bucket_force_destroy = false
logs_bucket_expire_days   = 365

# Encryption - prod: longest safety wait after destroy
kms_deletion_window_days = 30

# Alerts - who gets the emails (CHANGE to the real team address)
alert_email_addresses = ["you@example.com"]

# Firewalls - prod is a public website, so everyone may reach it
alb_allowed_cidr_blocks = ["0.0.0.0/0"]

# Load balancer - prod: AWS refuses to delete it (turn off on purpose first)
alb_deletion_protection = true

# Web servers - prod: 3 bigger servers (one per AZ), up to 6 when busy
instance_type        = "t3.small"
asg_min_size         = 3
asg_max_size         = 6
asg_desired_capacity = 3

# Database - prod: bigger, standby copy in a second AZ, 7 days of backups,
# disk grows up to 100 GB by itself, protected from deletion, final backup on destroy
db_instance_class           = "db.t4g.small"
db_max_allocated_storage_gb = 100
db_multi_az                 = true
db_backup_retention_days    = 7
db_deletion_protection      = true
db_skip_final_snapshot      = false
db_apply_immediately        = false

# Monitoring - prod: react sooner to errors, keep more free disk
alb_5xx_alarm_threshold  = 5
db_free_storage_alarm_gb = 5