
##############################################################################
# AURORA POSTGRESQL - ROOT VARIABLES
# Terraform Enterprise No-Code Ready Module
##############################################################################


##############################################################################
# 1. AWS REGION
##############################################################################

variable "region" {
  description = "AWS Region in which Aurora PostgreSQL will be deployed."
  type        = string

  validation {
    condition = can(regex(
      "^[a-z]{2}(-gov)?-[a-z]+-[0-9]+$",
      var.region
    ))

    error_message = "Provide a valid AWS Region, for example ap-southeast-1."
  }
}


##############################################################################
# 2. CLUSTER CONFIGURATION
##############################################################################

variable "aurora_postgresql_name" {
  description = "Aurora PostgreSQL cluster identifier. Maximum 48 characters to accommodate generated instance and snapshot identifiers."
  type        = string

  validation {
    condition = (
      length(var.aurora_postgresql_name) >= 1 &&
      length(var.aurora_postgresql_name) <= 48 &&
      can(regex(
        "^[a-z]([a-z0-9-]*[a-z0-9])?$",
        var.aurora_postgresql_name
      )) &&
      !strcontains(var.aurora_postgresql_name, "--")
    )

    error_message = "Cluster name must be 1-48 characters, start with a lowercase letter, contain only lowercase letters, numbers and hyphens, and cannot contain consecutive or trailing hyphens."
  }
}

variable "aurora_postgresql_engine_major_version" {
  description = "Aurora PostgreSQL major engine version."
  type        = string

  validation {
    condition = contains(
      ["16", "17", "18"],
      var.aurora_postgresql_engine_major_version
    )

    error_message = "Supported major versions are 16, 17, and 18. Availability depends on the selected AWS Region."
  }
}

variable "aurora_postgresql_database_name" {
  description = "Initial database name created in the Aurora PostgreSQL cluster."
  type        = string

  validation {
    condition = can(regex(
      "^[A-Za-z][A-Za-z0-9_]{0,62}$",
      var.aurora_postgresql_database_name
    ))

    error_message = "Database name must start with a letter and contain only letters, numbers, and underscores, with a maximum length of 63 characters."
  }
}

variable "aurora_postgresql_master_username" {
  description = "Master database username. RDS generates and manages the password in AWS Secrets Manager."
  type        = string

  validation {
  condition = can(regex(
    "^[A-Za-z][A-Za-z0-9_]{0,15}$",
    var.aurora_postgresql_master_username
  ))

  error_message = "Master username must start with a letter and contain only letters, numbers, and underscores, with a maximum length of 16 characters."
 }
}


##############################################################################
# 3. DB INSTANCE CONFIGURATION
##############################################################################

variable "aurora_postgresql_instance_class" {
  description = "DB instance class used by the writer and all reader instances."
  type        = string

  validation {
    condition = can(regex(
      "^db\\.[a-z0-9]+\\.[a-z0-9]+$",
      var.aurora_postgresql_instance_class
    ))

    error_message = "Provide a valid RDS DB instance class, for example db.r7g.large."
  }
}

variable "aurora_postgresql_reader_count" {
  description = "Number of reader instances in addition to the single writer. Valid range is 0-15."
  type        = number

  validation {
    condition = (
      var.aurora_postgresql_reader_count >= 0 &&
      var.aurora_postgresql_reader_count <= 15 &&
      var.aurora_postgresql_reader_count == floor(var.aurora_postgresql_reader_count)
    )

    error_message = "Reader count must be a whole number between 0 and 15."
  }
}


##############################################################################
# 4. NETWORK CONFIGURATION
##############################################################################


variable "aurora_postgresql_subnet_ids" {
  description = "Existing private subnet IDs for the Aurora DB subnet group. Subnets must span at least two Availability Zones."
  type        = list(string)

  validation {
    condition = (
      length(var.aurora_postgresql_subnet_ids) >= 2 &&
      length(distinct(var.aurora_postgresql_subnet_ids)) ==
      length(var.aurora_postgresql_subnet_ids) &&
      alltrue([
        for subnet_id in var.aurora_postgresql_subnet_ids :
        can(regex("^subnet-[0-9a-f]+$", subnet_id))
      ])
    )

    error_message = "Provide at least two unique valid subnet IDs."
  }
}

variable "aurora_postgresql_vpc_security_group_ids" {
  description = "Existing security group IDs associated with the Aurora cluster."
  type        = list(string)

  validation {
    condition = (
      length(var.aurora_postgresql_vpc_security_group_ids) >= 1 &&
      length(distinct(var.aurora_postgresql_vpc_security_group_ids)) ==
      length(var.aurora_postgresql_vpc_security_group_ids) &&
      alltrue([
        for security_group_id in var.aurora_postgresql_vpc_security_group_ids :
        can(regex("^sg-[0-9a-f]+$", security_group_id))
      ])
    )

    error_message = "Provide at least one unique valid security group ID."
  }
}


##############################################################################
# 5. CUSTOMER-MANAGED KMS ENCRYPTION
##############################################################################

variable "aurora_postgresql_kms_key_alias" {
  description = "Alias of the existing customer-managed KMS key."
  type        = string

  validation {
    condition     = can(regex("^alias/[A-Za-z0-9/_-]+$", var.aurora_postgresql_kms_key_alias))
    error_message = "Provide a valid KMS alias starting with alias/."
  }
}


##############################################################################
# 6. STORAGE CONFIGURATION
##############################################################################

variable "aurora_postgresql_storage_type" {
  description = "Aurora storage configuration: aurora or aurora-iopt1."
  type        = string

  validation {
    condition = contains(
      ["aurora", "aurora-iopt1"],
      var.aurora_postgresql_storage_type
    )

    error_message = "Choose aurora or aurora-iopt1."
  }
}


##############################################################################
# 7. BACKUP AND LIFECYCLE CONFIGURATION
##############################################################################

variable "aurora_postgresql_backup_retention_period" {
  description = "Number of days to retain automated cluster backups. Valid range is 1-35 days."
  type        = number

  default = 7

  validation {
    condition = (
      var.aurora_postgresql_backup_retention_period >= 1 &&
      var.aurora_postgresql_backup_retention_period <= 35 &&
      var.aurora_postgresql_backup_retention_period == floor(var.aurora_postgresql_backup_retention_period)
    )

    error_message = "Backup retention must be a whole number between 1 and 35 days."
  }
}

variable "aurora_postgresql_deletion_protection" {
  description = "Enable or disable deletion protection for the Aurora cluster."
  type        = bool
  default     = true
}

variable "aurora_postgresql_skip_final_snapshot" {
  description = "Whether to skip the final snapshot when deleting the Aurora cluster."
  type        = bool
  default     = false
}

variable "aurora_postgresql_apply_immediately" {
  description = "Apply eligible modifications immediately instead of during the maintenance window."
  type        = bool
  default     = false
}

variable "aurora_postgresql_auto_minor_version_upgrade" {
  description = "Enable automatic minor engine version upgrades for DB instances."
  type        = bool
  default     = true
}


##############################################################################
# 8. ENHANCED MONITORING
##############################################################################

variable "aurora_postgresql_monitoring_interval" {
  description = "Enhanced Monitoring interval in seconds. Use 0 to disable monitoring."
  type        = number
  default     = 0

  validation {
    condition = contains(
      [0, 1, 5, 10, 15, 30, 60],
      var.aurora_postgresql_monitoring_interval
    )

    error_message = "Monitoring interval must be 0, 1, 5, 10, 15, 30, or 60 seconds."
  }
}

variable "aurora_postgresql_monitoring_role_arn" {
  description = "Existing IAM role ARN for RDS Enhanced Monitoring. Required only when monitoring interval is greater than 0."
  type        = string
  default     = null

  validation {
    condition = (
      (
        var.aurora_postgresql_monitoring_role_arn == null ||
        can(regex(
          "^arn:aws(-[a-z]+)?:iam::[0-9]{12}:role/.+$",
          coalesce(var.aurora_postgresql_monitoring_role_arn, "")
        ))
      ) &&
      (
        var.aurora_postgresql_monitoring_interval == 0 ||
        var.aurora_postgresql_monitoring_role_arn != null
      )
    )

    error_message = "Provide a valid existing IAM monitoring role ARN when Enhanced Monitoring is enabled."
  }
}


##############################################################################
# 9. CLOUDWATCH LOG EXPORTS
##############################################################################

variable "aurora_postgresql_enabled_cloudwatch_logs_exports" {
  description = "Aurora PostgreSQL log types to export to CloudWatch Logs."
  type        = list(string)

  default = ["postgresql"]

  validation {
    condition = (
      length(distinct(var.aurora_postgresql_enabled_cloudwatch_logs_exports)) ==
      length(var.aurora_postgresql_enabled_cloudwatch_logs_exports) &&
      alltrue([
        for log_type in var.aurora_postgresql_enabled_cloudwatch_logs_exports :
        contains(
          ["postgresql", "instance", "iam-db-auth-error"],
          log_type
        )
      ])
    )

    error_message = "Supported log exports are postgresql, instance, and iam-db-auth-error. Duplicate values are not allowed."
  }
}


##############################################################################
# 10. PERFORMANCE INSIGHTS AND DATABASE INSIGHTS
##############################################################################

variable "aurora_postgresql_performance_insights_enabled" {
  description = "Enable or disable Performance Insights."
  type        = bool
  default     = true
}

variable "aurora_postgresql_performance_insights_retention_period" {
  description = "Performance Insights retention period in days."
  type        = number
  default     = 7

  validation {
    condition = (
      var.aurora_postgresql_performance_insights_retention_period == 7 ||
      var.aurora_postgresql_performance_insights_retention_period == 731 ||
      (
        var.aurora_postgresql_performance_insights_retention_period >= 31 &&
        var.aurora_postgresql_performance_insights_retention_period <= 713 &&
        var.aurora_postgresql_performance_insights_retention_period % 31 == 0
      )
    )

    error_message = "Performance Insights retention must be 7, a multiple of 31 between 31 and 713, or 731 days."
  }
}

variable "aurora_postgresql_database_insights_mode" {
  description = "Database Insights mode: standard or advanced."
  type        = string
  default     = "standard"

  validation {
    condition = contains(
      ["standard", "advanced"],
      lower(var.aurora_postgresql_database_insights_mode)
    )

    error_message = "Choose standard or advanced."
  }

  validation {
    condition = (
      lower(var.aurora_postgresql_database_insights_mode) != "advanced" ||
      (
        var.aurora_postgresql_performance_insights_enabled &&
        (
          var.aurora_postgresql_performance_insights_retention_period == 731 ||
          (
            var.aurora_postgresql_performance_insights_retention_period >= 465 &&
            var.aurora_postgresql_performance_insights_retention_period <= 713 &&
            var.aurora_postgresql_performance_insights_retention_period % 31 == 0
          )
        )
      )
    )

    error_message = "Advanced Database Insights requires Performance Insights to be enabled with a supported retention period of at least 465 days."
  }
}


##############################################################################
# 11. IAM DATABASE AUTHENTICATION
##############################################################################

variable "aurora_postgresql_iam_database_authentication_enabled" {
  description = "Enable IAM database authentication."
  type        = bool
  default     = false
}


##############################################################################
# 12. RESOURCE TAGS
##############################################################################

variable "aurora_postgresql_tags" {
  description = "Required business and operational tags. Project, Application, and Environment are mandatory."
  type        = map(string)

  validation {
    condition = alltrue([
      for required_tag in ["Project", "Application", "Environment"] :
      contains(keys(var.aurora_postgresql_tags), required_tag) &&
      length(trimspace(lookup(var.aurora_postgresql_tags, required_tag, ""))) > 0
    ])

    error_message = "Tags must include non-empty Project, Application, and Environment values."
  }
}
