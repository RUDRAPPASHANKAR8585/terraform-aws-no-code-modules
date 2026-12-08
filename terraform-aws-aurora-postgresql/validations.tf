
resource "terraform_data" "validate_inputs" {
  input = {
    name           = var.aurora_postgresql_name
    engine_version = var.aurora_postgresql_engine_version
  }

  lifecycle {
    precondition {
      condition = (
        var.aurora_postgresql_storage_encrypted ||
        var.aurora_postgresql_kms_key_id == null
      )
      error_message = "kms_key_id cannot be set when storage_encrypted is false."
    }

    precondition {
      condition = (
        !var.aurora_postgresql_skip_final_snapshot ||
        var.aurora_postgresql_final_snapshot_identifier == null
      )
      error_message = "Do not specify final_snapshot_identifier when skip_final_snapshot is true."
    }

    precondition {
      condition = (
        var.aurora_postgresql_skip_final_snapshot ||
        var.aurora_postgresql_final_snapshot_identifier != null
      )
      error_message = "A final_snapshot_identifier is required when skip_final_snapshot is false."
    }

    precondition {
      condition = (
        var.aurora_postgresql_performance_insights_enabled ||
        var.aurora_postgresql_performance_insights_kms_key_id == null
      )
      error_message = "Do not set performance_insights_kms_key_id when Performance Insights is disabled."
    }

    precondition {
      condition = (
        lower(var.aurora_postgresql_database_insights_mode) != "advanced" ||
        (
          var.aurora_postgresql_performance_insights_enabled &&
          var.aurora_postgresql_performance_insights_retention_period >= 465
        )
      )

      error_message = "Advanced Database Insights requires Performance Insights to be enabled and retention to be at least 465 days."
    }


    precondition {
      condition = (
        !var.aurora_postgresql_publicly_accessible ||
        var.aurora_postgresql_allow_public_access
      )
      error_message = "Public accessibility requires allow_public_access = true. Confirm organizational security policy before enabling it."
    }


    precondition {
      condition = (
        lower(var.aurora_postgresql_deployment_mode) != "serverless_v2" ||
        var.aurora_postgresql_serverless_v2_min_capacity <= var.aurora_postgresql_serverless_v2_max_capacity
      )
      error_message = "For Serverless v2, minimum capacity must be less than or equal to maximum capacity."
    }


    precondition {
      condition = (
        local.derived_parameter_group_family == null ||
        var.aurora_postgresql_parameter_group_family == null ||
        var.aurora_postgresql_parameter_group_family == local.derived_parameter_group_family
      )
      error_message = "The parameter-group family must match the Aurora PostgreSQL engine version."
    }
  }
}

resource "terraform_data" "validate_cluster_parameters" {
  input = var.aurora_postgresql_cluster_parameters

  lifecycle {
    precondition {
      condition = (
        var.aurora_postgresql_enable_custom_cluster_parameters ||
        length(var.aurora_postgresql_cluster_parameters) == 0
      )

      error_message = "Set enable_custom_cluster_parameters to true when supplying cluster parameter overrides."
    }
  }
}

resource "terraform_data" "validate_instance_parameters" {
  input = var.aurora_postgresql_instance_parameters

  lifecycle {
    precondition {
      condition = (
        var.aurora_postgresql_enable_custom_instance_parameters ||
        length(var.aurora_postgresql_instance_parameters) == 0
      )

      error_message = "Set enable_custom_instance_parameters to true when supplying instance parameter overrides."
    }
  }
}