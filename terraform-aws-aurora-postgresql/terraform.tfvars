
##############################################################################
# AURORA POSTGRESQL - TERRAFORM VARIABLES EXAMPLE
##############################################################################

##############################################################################
# 1. AWS REGION
##############################################################################

region = "ap-southeast-1"


##############################################################################
# 2. CLUSTER CONFIGURATION
##############################################################################

aurora_postgresql_name                 = "customer-portal-dev"
aurora_postgresql_engine_major_version = "16"
aurora_postgresql_database_name        = "customerdb"
aurora_postgresql_master_username      = "dbadmin"


##############################################################################
# 3. DB INSTANCE CONFIGURATION
##############################################################################

aurora_postgresql_instance_class = "db.r7g.large"
aurora_postgresql_reader_count   = 1


##############################################################################
# 4. NETWORK CONFIGURATION
##############################################################################

aurora_postgresql_subnet_ids = [
  "subnet-07f986de75942db84",
  "subnet-02c1c594f9dd6e05e"
]

aurora_postgresql_vpc_security_group_ids = [
  "sg-065cfb2d81e5dcf7a"
]


##############################################################################
# 5. CUSTOMER-MANAGED KMS ENCRYPTION
##############################################################################

# Replace with the real customer-managed KMS key ARN in ap-southeast-1.
# The same key is used for Aurora storage, the master secret and PI.

aurora_postgresql_kms_key_arn = "REPLACE_WITH_CUSTOMER_MANAGED_KMS_KEY_ARN"


##############################################################################
# 6. STORAGE CONFIGURATION
##############################################################################

aurora_postgresql_storage_type = "aurora"


##############################################################################
# 7. BACKUP AND LIFECYCLE CONFIGURATION
##############################################################################

aurora_postgresql_backup_retention_period = 7

aurora_postgresql_deletion_protection = true

aurora_postgresql_skip_final_snapshot = false

aurora_postgresql_apply_immediately = false

aurora_postgresql_auto_minor_version_upgrade = true


##############################################################################
# 8. ENHANCED MONITORING
##############################################################################

# 0 disables Enhanced Monitoring.
# If enabled, provide the existing IAM monitoring role ARN.

aurora_postgresql_monitoring_interval = 0


##############################################################################
# 9. CLOUDWATCH LOG EXPORTS
##############################################################################

aurora_postgresql_enabled_cloudwatch_logs_exports = [
  "postgresql"
]


##############################################################################
# 10. PERFORMANCE INSIGHTS AND DATABASE INSIGHTS
##############################################################################

aurora_postgresql_performance_insights_enabled = true

aurora_postgresql_performance_insights_retention_period = 7

aurora_postgresql_database_insights_mode = "standard"


##############################################################################
# 11. IAM DATABASE AUTHENTICATION
##############################################################################

aurora_postgresql_iam_database_authentication_enabled = false


##############################################################################
# 12. RESOURCE TAGS
##############################################################################

aurora_postgresql_tags = {
  Project     = "DatabaseModernization"
  Application = "CustomerPortal"
  Environment = "Development"
  Owner       = "CloudOps"
  ManagedBy   = "Terraform"
  CostCenter  = "TBD"
}
