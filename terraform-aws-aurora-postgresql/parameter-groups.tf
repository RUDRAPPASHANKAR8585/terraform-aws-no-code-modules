
##############################################################################
# AURORA POSTGRESQL - CLUSTER PARAMETER GROUP
##############################################################################

resource "aws_rds_cluster_parameter_group" "this" {
  name        = local.cluster_parameter_name
  family      = local.parameter_group_family
  description = "Aurora PostgreSQL cluster parameter group for ${var.aurora_postgresql_name}"

  tags = merge(
    local.common_tags,
    {
      Name      = local.cluster_parameter_name
      Component = "cluster-parameter-group"
    }
  )
}


##############################################################################
# AURORA POSTGRESQL - INSTANCE PARAMETER GROUP
##############################################################################

resource "aws_db_parameter_group" "this" {
  name        = local.instance_parameter_name
  family      = local.parameter_group_family
  description = "Aurora PostgreSQL instance parameter group for ${var.aurora_postgresql_name}"

  tags = merge(
    local.common_tags,
    {
      Name      = local.instance_parameter_name
      Component = "instance-parameter-group"
    }
  )
}
