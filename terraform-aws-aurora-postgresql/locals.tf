
##############################################################################
# AURORA POSTGRESQL - LOCAL VALUES
##############################################################################

locals {

  # --------------------------------------------------------------------------
  # CLUSTER IDENTIFIER
  # --------------------------------------------------------------------------

  cluster_identifier = var.aurora_postgresql_name


  # --------------------------------------------------------------------------
  # PARAMETER GROUP FAMILY
  # --------------------------------------------------------------------------

  parameter_group_family = (
    "aurora-postgresql${var.aurora_postgresql_engine_major_version}"
  )


  # --------------------------------------------------------------------------
  # DB SUBNET GROUP NAME
  # --------------------------------------------------------------------------

  subnet_group_name = (
    "${local.cluster_identifier}-subnet-group"
  )


  # --------------------------------------------------------------------------
  # CLUSTER PARAMETER GROUP NAME
  # --------------------------------------------------------------------------

  cluster_parameter_name = (
    "${local.cluster_identifier}-cluster-pg"
  )


  # --------------------------------------------------------------------------
  # INSTANCE PARAMETER GROUP NAME
  # --------------------------------------------------------------------------

  instance_parameter_name = (
    "${local.cluster_identifier}-instance-pg"
  )


  # --------------------------------------------------------------------------
  # FINAL SNAPSHOT IDENTIFIER
  # --------------------------------------------------------------------------

  final_snapshot_identifier = (
    "${local.cluster_identifier}-final-snapshot"
  )


  # --------------------------------------------------------------------------
  # COMMON RESOURCE TAGS
  # --------------------------------------------------------------------------

  common_tags = merge(
    var.aurora_postgresql_tags,
    {
      Name      = local.cluster_identifier
      ManagedBy = "Terraform"
      Engine    = "aurora-postgresql"
    }
  )
}
