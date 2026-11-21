# -----------------------------------------------------------------------------
# retailco / dev
# All the settings for this client's DEV environment.
# To onboard a new client: copy this whole "retailco" folder, rename it,
# and change the values. No .tf code changes needed.
# -----------------------------------------------------------------------------

# Who and where
client_name  = "retailco"
project_name = "webapp"
environment  = "dev"
aws_region   = "eu-west-2"
owner        = "platform-team"

additional_tags = {
  CostCentre = "retailco-dev"
}

# Network - dev is small and cheap
vpc_cidr                 = "10.10.0.0/16"
az_count                 = 2
nat_gateway_mode         = "single" # one NAT gateway (~$35/month) - destroy when not practising
enable_flow_logs         = true
flow_logs_retention_days = 7

# Storage - dev: easy clean-up, keep logs a short time
logs_bucket_force_destroy = true
logs_bucket_expire_days   = 30

# Encryption - dev: shortest safety wait after destroy
kms_deletion_window_days = 7

# Alerts - who gets the emails (CHANGE to a real address you can open)
alert_email_addresses = ["monika.rajoriya13@gmail.com", "shashanksen28@gmail.com"]

# Firewalls - who may reach the website. ["0.0.0.0/0"] = everyone.
# To make dev visible only to you, use ["<your IP>/32"] (find it at https://checkip.amazonaws.com)
alb_allowed_cidr_blocks = ["0.0.0.0/0"]

# Load balancer - dev: no deletion protection, so destroy works
alb_deletion_protection = false

# Web servers - dev: 2 small servers (one per AZ), up to 3 when busy
instance_type        = "t3.micro"
asg_min_size         = 2
asg_max_size         = 3
asg_desired_capacity = 2

# Database - dev: smallest size, single copy, 1 day of backups, easy to destroy
db_instance_class        = "db.t4g.micro"
db_multi_az              = false
db_backup_retention_days = 1
db_deletion_protection   = false
db_skip_final_snapshot   = true
db_apply_immediately     = true

# Monitoring - when to email the team
alb_5xx_alarm_threshold  = 10
db_free_storage_alarm_gb = 2