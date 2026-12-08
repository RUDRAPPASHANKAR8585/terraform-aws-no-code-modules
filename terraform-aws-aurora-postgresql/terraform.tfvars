
# Copy to terraform.tfvars for local testing, or enter values in the TFE No-Code form.
# Replace all example network identifiers with approved values from the target AWS account.

# AWS Region
aws_region = "ap-southeast-2"

# Aurora PostgreSQL Cluster
aurora_postgresql_name           = "dev-aurora-pg"
aurora_postgresql_engine_version = "17.9"

# Provisioned Instance Configuration
aurora_postgresql_instance_class        = "db.r7g.large"
aurora_postgresql_reader_instance_class = null
aurora_postgresql_reader_count          = 1

# VPC and Networking
aurora_postgresql_vpc_id = "vpc-09ac464da2befea20"

aurora_postgresql_subnet_ids = [
  "subnet-07f986de75942db84",
  "subnet-02c1c594f9dd6e05e"
]

# Security Group Ingress Rules
# Prefer security-group source rules over broad CIDR ranges.
# Empty means no inbound rules are created.
aurora_postgresql_ingress_rules = {}

# Database Configuration
aurora_postgresql_database_name   = "appdb"
aurora_postgresql_master_username = "dbadmin"

# Encryption Configuration
aurora_postgresql_storage_encrypted = true
aurora_postgresql_kms_key_id        = null
aurora_postgresql_secret_kms_key_id = null
aurora_postgresql_storage_type      = "aurora"

# Backup and Deletion Protection
aurora_postgresql_backup_retention_period = 1
aurora_postgresql_deletion_protection     = true

# Final Snapshot Configuration
aurora_postgresql_skip_final_snapshot       = false
aurora_postgresql_final_snapshot_identifier = "dev-aurora-pg-final-snapshot"

# Public Accessibility
aurora_postgresql_publicly_accessible = false
aurora_postgresql_allow_public_access = false

# Resource Tags
aurora_postgresql_tags = {
  Environment = "Dev"
  ManagedBy   = "Terraform"
  Project     = "Aurora-PostgreSQL"
}
