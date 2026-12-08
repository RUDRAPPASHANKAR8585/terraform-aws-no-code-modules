
locals {
  cluster_identifier = var.aurora_postgresql_name

  # Derive the parameter group family from the concrete engine version.
  # Examples:
  # 17.1 -> aurora-postgresql17
  # 17.9 -> aurora-postgresql17
  # 16.4 -> aurora-postgresql16
  derived_parameter_group_family = (
    can(regex("^[0-9]+\\.[0-9]+(\\.[0-9]+)?$", var.aurora_postgresql_engine_version))
    ? "aurora-postgresql${split(".", var.aurora_postgresql_engine_version)[0]}"
    : null
  )

  parameter_group_family = (
    var.aurora_postgresql_parameter_group_family != null
    ? var.aurora_postgresql_parameter_group_family
    : local.derived_parameter_group_family
  )


  writer_instance_class = (
    lower(var.aurora_postgresql_deployment_mode) == "serverless_v2"
    ? "db.serverless"
    : var.aurora_postgresql_instance_class
  )

  reader_instance_class = (
    lower(var.aurora_postgresql_deployment_mode) == "serverless_v2"
    ? "db.serverless"
    : coalesce(var.aurora_postgresql_reader_instance_class, var.aurora_postgresql_instance_class)
  )

  subnet_group_name       = "${var.aurora_postgresql_name}-subnet-group"
  security_group_name     = "${var.aurora_postgresql_name}-sg"
  cluster_parameter_name  = "${var.aurora_postgresql_name}-cluster-pg"
  instance_parameter_name = "${var.aurora_postgresql_name}-instance-pg"
  monitoring_role_name    = "${var.aurora_postgresql_name}-rds-monitoring"

  common_tags = merge(
    var.aurora_postgresql_tags,
    {
      ManagedBy = "Terraform"
      Engine    = "aurora-postgresql"
      Name      = var.aurora_postgresql_name
    }
  )

  reader_indices = toset([
    for i in range(var.aurora_postgresql_reader_count) : tostring(i + 1)
  ])
}
