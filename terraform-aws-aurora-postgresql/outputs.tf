
##############################################################################
# AURORA POSTGRESQL - CLUSTER OUTPUTS
##############################################################################

output "aurora_postgresql_cluster_identifier" {
  description = "Aurora PostgreSQL cluster identifier"
  value       = aws_rds_cluster.this.id
}

output "aurora_postgresql_cluster_arn" {
  description = "Aurora PostgreSQL cluster ARN"
  value       = aws_rds_cluster.this.arn
}

output "aurora_postgresql_engine_version" {
  description = "Actual Aurora PostgreSQL engine version selected by AWS"
  value       = data.aws_rds_engine_version.selected.version_actual
}

output "aurora_postgresql_cluster_endpoint" {
  description = "Aurora PostgreSQL writer endpoint"
  value       = aws_rds_cluster.this.endpoint
}

output "aurora_postgresql_reader_endpoint" {
  description = "Aurora PostgreSQL reader endpoint"
  value       = aws_rds_cluster.this.reader_endpoint
}

output "aurora_postgresql_port" {
  description = "Aurora PostgreSQL database port"
  value       = aws_rds_cluster.this.port
}


##############################################################################
# AURORA POSTGRESQL - CREDENTIALS
##############################################################################

output "aurora_postgresql_master_user_secret_arn" {
  description = "ARN of the RDS-managed master credentials secret"
  value       = try(aws_rds_cluster.this.master_user_secret[0].secret_arn, null)
}


##############################################################################
# AURORA POSTGRESQL - INSTANCE OUTPUTS
##############################################################################

output "aurora_postgresql_writer_instance_id" {
  description = "Writer DB instance identifier"
  value       = aws_rds_cluster_instance.writer.id
}

output "aurora_postgresql_writer_instance_endpoint" {
  description = "Writer DB instance endpoint"
  value       = aws_rds_cluster_instance.writer.endpoint
}

output "aurora_postgresql_reader_instance_ids" {
  description = "Reader DB instance identifiers"
  value       = [for reader in aws_rds_cluster_instance.readers : reader.id]
}

output "aurora_postgresql_reader_instance_endpoints" {
  description = "Reader DB instance endpoints"
  value       = [for reader in aws_rds_cluster_instance.readers : reader.endpoint]
}


##############################################################################
# AURORA POSTGRESQL - NETWORK OUTPUTS
##############################################################################

output "aurora_postgresql_db_subnet_group_name" {
  description = "Aurora DB subnet group name"
  value       = aws_db_subnet_group.this.name
}

output "aurora_postgresql_security_group_ids" {
  description = "Existing security group IDs associated with the cluster"
  value       = var.aurora_postgresql_vpc_security_group_ids
}


##############################################################################
# AURORA POSTGRESQL - PARAMETER GROUP OUTPUTS
##############################################################################

output "aurora_postgresql_cluster_parameter_group_name" {
  description = "Aurora cluster parameter group name"
  value       = aws_rds_cluster_parameter_group.this.name
}

output "aurora_postgresql_instance_parameter_group_name" {
  description = "Aurora instance parameter group name"
  value       = aws_db_parameter_group.this.name
}

output "aurora_postgresql_parameter_group_family" {
  description = "Aurora PostgreSQL parameter group family"
  value       = local.parameter_group_family
}


##############################################################################
# AURORA POSTGRESQL - ENCRYPTION OUTPUT
##############################################################################

output "aurora_postgresql_kms_key_arn" {
  description = "Customer-managed KMS key ARN used by the Aurora deployment"
  value       = var.aurora_postgresql_kms_key_arn
}
