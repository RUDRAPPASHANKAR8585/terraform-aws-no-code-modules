
##############################################################################
# AURORA POSTGRESQL - WRITER INSTANCE
##############################################################################

resource "aws_rds_cluster_instance" "writer" {
  identifier         = "${var.aurora_postgresql_name}-writer"
  cluster_identifier = aws_rds_cluster.this.id

  engine         = aws_rds_cluster.this.engine
  instance_class = var.aurora_postgresql_instance_class

  db_subnet_group_name = aws_db_subnet_group.this.name
  publicly_accessible  = false

  db_parameter_group_name = aws_db_parameter_group.this.name

  monitoring_interval = var.aurora_postgresql_monitoring_interval

  monitoring_role_arn = (
    var.aurora_postgresql_monitoring_interval > 0
    ? var.aurora_postgresql_monitoring_role_arn
    : null
  )

  auto_minor_version_upgrade = var.aurora_postgresql_auto_minor_version_upgrade
  apply_immediately          = var.aurora_postgresql_apply_immediately

  tags = merge(
    local.common_tags,
    {
      Name      = "${var.aurora_postgresql_name}-writer"
      Component = "aurora-postgresql-writer"
      Role      = "writer"
    }
  )
}


##############################################################################
# AURORA POSTGRESQL - READER INSTANCES
##############################################################################

resource "aws_rds_cluster_instance" "readers" {
  count = var.aurora_postgresql_reader_count

  identifier = format(
    "%s-reader-%02d",
    var.aurora_postgresql_name,
    count.index + 1
  )

  cluster_identifier = aws_rds_cluster.this.id

  engine         = aws_rds_cluster.this.engine
  instance_class = var.aurora_postgresql_instance_class

  db_subnet_group_name = aws_db_subnet_group.this.name
  publicly_accessible  = false

  db_parameter_group_name = aws_db_parameter_group.this.name

  monitoring_interval = var.aurora_postgresql_monitoring_interval

  monitoring_role_arn = (
    var.aurora_postgresql_monitoring_interval > 0
    ? var.aurora_postgresql_monitoring_role_arn
    : null
  )

  promotion_tier = count.index + 1

  auto_minor_version_upgrade = var.aurora_postgresql_auto_minor_version_upgrade
  apply_immediately          = var.aurora_postgresql_apply_immediately

  tags = merge(
    local.common_tags,
    {
      Name      = format("%s-reader-%02d", var.aurora_postgresql_name, count.index + 1)
      Component = "aurora-postgresql-reader"
      Role      = "reader"
    }
  )
}
