# Aurora PostgreSQL resources (defined directly in the No-Code root module).


resource "aws_rds_cluster" "this" {
  cluster_identifier = local.cluster_identifier

  engine         = "aurora-postgresql"
  engine_version = var.aurora_postgresql_engine_version

  database_name   = var.aurora_postgresql_database_name
  master_username = var.aurora_postgresql_master_username

  manage_master_user_password   = true
  master_user_secret_kms_key_id = var.aurora_postgresql_secret_kms_key_id

  db_subnet_group_name   = aws_db_subnet_group.this.name
  vpc_security_group_ids = [aws_security_group.this.id]

  availability_zones = (
    var.aurora_postgresql_enable_availability_zones &&
    length(var.aurora_postgresql_availability_zones) > 0
    ? var.aurora_postgresql_availability_zones
    : null
  )
  db_cluster_parameter_group_name = (
    var.aurora_postgresql_use_custom_parameter_groups
    ? aws_rds_cluster_parameter_group.this[0].name
    : null
  )

  storage_encrypted = var.aurora_postgresql_storage_encrypted
  kms_key_id        = var.aurora_postgresql_storage_encrypted ? var.aurora_postgresql_kms_key_id : null
  storage_type      = var.aurora_postgresql_storage_type

  backup_retention_period      = var.aurora_postgresql_backup_retention_period
  preferred_backup_window      = var.aurora_postgresql_preferred_backup_window
  preferred_maintenance_window = var.aurora_postgresql_preferred_maintenance_window

  enabled_cloudwatch_logs_exports = (
    var.aurora_postgresql_enabled_cloudwatch_logs_exports
  )

  iam_database_authentication_enabled = (
    var.aurora_postgresql_iam_database_authentication_enabled
  )

  enable_http_endpoint = var.aurora_postgresql_enable_http_endpoint

  deletion_protection = var.aurora_postgresql_deletion_protection

  copy_tags_to_snapshot = true
  apply_immediately     = var.aurora_postgresql_apply_immediately

  skip_final_snapshot       = var.aurora_postgresql_skip_final_snapshot
  final_snapshot_identifier = var.aurora_postgresql_skip_final_snapshot ? null : var.aurora_postgresql_final_snapshot_identifier
  database_insights_mode    = lower(var.aurora_postgresql_database_insights_mode)

  network_type = upper(var.aurora_postgresql_network_type)


  dynamic "serverlessv2_scaling_configuration" {
    for_each = lower(var.aurora_postgresql_deployment_mode) == "serverless_v2" ? [1] : []

    content {
      min_capacity = var.aurora_postgresql_serverless_v2_min_capacity
      max_capacity = var.aurora_postgresql_serverless_v2_max_capacity
    }
  }



  tags = merge(local.common_tags, {
    Name = local.cluster_identifier
  })

  depends_on = [
    aws_iam_role_policy_attachment.monitoring
  ]
}
