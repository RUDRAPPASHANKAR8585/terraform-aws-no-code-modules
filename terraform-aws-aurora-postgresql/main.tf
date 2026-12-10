
##############################################################################
# AURORA POSTGRESQL - ENGINE VERSION LOOKUP
##############################################################################

data "aws_rds_engine_version" "selected" {
  engine  = "aurora-postgresql"
  version = var.aurora_postgresql_engine_major_version
  latest  = true
}


##############################################################################
# CUSTOMER-MANAGED KMS KEY VALIDATION
##############################################################################

data "aws_kms_key" "selected" {
  key_id = var.aurora_postgresql_kms_key_alias
}


##############################################################################
# AURORA POSTGRESQL - CLUSTER
##############################################################################

resource "aws_rds_cluster" "this" {

  # --------------------------------------------------------------------------
  # CLUSTER IDENTIFICATION
  # --------------------------------------------------------------------------

  cluster_identifier = local.cluster_identifier

  engine         = "aurora-postgresql"
  engine_version = data.aws_rds_engine_version.selected.version_actual


  # --------------------------------------------------------------------------
  # DATABASE CONFIGURATION
  # --------------------------------------------------------------------------

  database_name   = var.aurora_postgresql_database_name
  master_username = var.aurora_postgresql_master_username

  # RDS generates and manages the master password.
  # Credentials are stored in AWS Secrets Manager.

  manage_master_user_password = true


  # --------------------------------------------------------------------------
  # CUSTOMER-MANAGED KMS ENCRYPTION
  # --------------------------------------------------------------------------

  # Same customer-managed KMS key for storage and master credentials.

  storage_encrypted = true

  kms_key_id = data.aws_kms_key.selected.arn

  master_user_secret_kms_key_id = data.aws_kms_key.selected.arn


  # --------------------------------------------------------------------------
  # STORAGE CONFIGURATION
  # --------------------------------------------------------------------------

  storage_type = var.aurora_postgresql_storage_type


  # --------------------------------------------------------------------------
  # NETWORK CONFIGURATION
  # --------------------------------------------------------------------------

  db_subnet_group_name = aws_db_subnet_group.this.name

  vpc_security_group_ids = (
    var.aurora_postgresql_vpc_security_group_ids
  )

  # IPv4-only deployment.
  network_type = "IPV4"


  # --------------------------------------------------------------------------
  # CLUSTER PARAMETER GROUP
  # --------------------------------------------------------------------------

  db_cluster_parameter_group_name = (
    aws_rds_cluster_parameter_group.this.name
  )


  # --------------------------------------------------------------------------
  # BACKUP CONFIGURATION
  # --------------------------------------------------------------------------

  backup_retention_period = (
    var.aurora_postgresql_backup_retention_period
  )


  # --------------------------------------------------------------------------
  # LIFECYCLE AND MAINTENANCE
  # --------------------------------------------------------------------------

  deletion_protection = (
    var.aurora_postgresql_deletion_protection
  )

  apply_immediately = (
    var.aurora_postgresql_apply_immediately
  )


  # --------------------------------------------------------------------------
  # FINAL SNAPSHOT CONFIGURATION
  # --------------------------------------------------------------------------

  skip_final_snapshot = (
    var.aurora_postgresql_skip_final_snapshot
  )

  final_snapshot_identifier = (
    var.aurora_postgresql_skip_final_snapshot
    ? null
    : local.final_snapshot_identifier
  )


  # --------------------------------------------------------------------------
  # CLOUDWATCH LOG EXPORTS
  # --------------------------------------------------------------------------

  enabled_cloudwatch_logs_exports = (
    var.aurora_postgresql_enabled_cloudwatch_logs_exports
  )


  # --------------------------------------------------------------------------
  # PERFORMANCE INSIGHTS
  # --------------------------------------------------------------------------

  performance_insights_enabled = (
    var.aurora_postgresql_performance_insights_enabled
  )

  # Reuse the same customer-managed KMS key.

  performance_insights_kms_key_id = (
    var.aurora_postgresql_performance_insights_enabled
    ? data.aws_kms_key.selected.arn
    : null
  )

  performance_insights_retention_period = (
    var.aurora_postgresql_performance_insights_enabled
    ? var.aurora_postgresql_performance_insights_retention_period
    : null
  )


  # --------------------------------------------------------------------------
  # DATABASE INSIGHTS
  # --------------------------------------------------------------------------

  database_insights_mode = (
    var.aurora_postgresql_performance_insights_enabled
    ? lower(var.aurora_postgresql_database_insights_mode)
    : null
  )


  # --------------------------------------------------------------------------
  # IAM DATABASE AUTHENTICATION
  # --------------------------------------------------------------------------

  iam_database_authentication_enabled = (
    var.aurora_postgresql_iam_database_authentication_enabled
  )


  # --------------------------------------------------------------------------
  # AURORA DATA API
  # --------------------------------------------------------------------------

  # Disabled by default in this module.

  enable_http_endpoint = false


  # --------------------------------------------------------------------------
  # RESOURCE TAGS
  # --------------------------------------------------------------------------

  lifecycle {
  precondition {
    condition = (
      data.aws_kms_key.selected.key_manager == "CUSTOMER" &&
      data.aws_kms_key.selected.enabled &&
      data.aws_kms_key.selected.key_usage == "ENCRYPT_DECRYPT" &&
      data.aws_kms_key.selected.key_spec == "SYMMETRIC_DEFAULT" &&
      split(":", data.aws_kms_key.selected.arn)[3] == var.region
    )

    error_message = "The supplied KMS key must be an enabled, customer-managed, symmetric encryption key in the selected AWS Region."
  }
}

  tags = merge(
    local.common_tags,
    {
      Component = "aurora-postgresql-cluster"
    }
  )
}
