
##############################################################################
# AURORA POSTGRESQL - DB SUBNET GROUP
##############################################################################

resource "aws_db_subnet_group" "this" {
  name        = local.subnet_group_name
  description = "DB subnet group for Aurora PostgreSQL ${var.aurora_postgresql_name}"

  subnet_ids = var.aurora_postgresql_subnet_ids

  tags = merge(
    local.common_tags,
    {
      Name      = local.subnet_group_name
      Component = "aurora-postgresql-subnet-group"
    }
  )
}
