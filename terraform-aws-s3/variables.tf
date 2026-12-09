
##############################################################################
# AWS ASSUME ROLE
##############################################################################

variable "aws_role_arn" {
  description = "ARN of the IAM role to assume in the target AWS account."
  type        = string

  validation {
    condition = can(regex(
      "^arn:[^:]+:iam::[0-9]{12}:role/.+$",
      var.aws_role_arn
    ))

    error_message = "Provide a valid IAM role ARN."
  }
}

##############################################################################
# AWS REGION
##############################################################################

variable "region" {
  description = "AWS region where the S3 bucket will be created."
  type        = string
  default     = "ap-south-1"
}

##############################################################################
# S3 BUCKET NAME
##############################################################################

variable "bucket_name" {
  description = "S3 bucket name prefix. AWS account ID and region will be appended automatically."
  type        = string

  validation {
    condition = (
      length(var.bucket_name) >= 3 &&
      length(var.bucket_name) <= 30 &&
      can(regex("^[a-z][a-z0-9-]*[a-z0-9]$", var.bucket_name))
    )

    error_message = "Bucket name must contain 3-30 lowercase letters, numbers or hyphens, starting with a letter and ending with a letter or number."
  }

  validation {
    condition = (
      !startswith(var.bucket_name, "xn--") &&
      !startswith(var.bucket_name, "sthree-") &&
      !startswith(var.bucket_name, "amzn-s3-demo-") &&
      !contains(["amazon", "aws", "s3"], var.bucket_name)
    )

    error_message = "Bucket name uses a reserved AWS name or prefix."
  }
}

##############################################################################
# S3 VERSIONING
##############################################################################

variable "enable_versioning" {
  description = "Enable or disable S3 bucket versioning."
  type        = bool
}

##############################################################################
# S3 ENCRYPTION TYPE
##############################################################################

variable "encryption_type" {
  description = "Select AWS KMS encryption or dual-layer AWS KMS encryption."

  type = string

  validation {
    condition = contains(
      [
        "aws:kms",
        "aws:kms:dsse"
      ],
      var.encryption_type
    )

    error_message = "Select either aws:kms or aws:kms:dsse."
  }
}

##############################################################################
# EXISTING CUSTOMER-MANAGED KMS KEY
##############################################################################

variable "kms_key_id" {
  description = "Existing customer-managed KMS key ARN, ID or alias."
  type        = string
  default     = null
  nullable    = true
  sensitive   = true

  validation {
    condition = (
      var.kms_key_id == null
      ? true
      : length(trimspace(var.kms_key_id)) > 0
    )

    error_message = "KMS key ID cannot be an empty string."
  }
}

##############################################################################
# PROJECT NAME
##############################################################################

variable "project_name" {
  description = "Name of the project associated with the S3 bucket."
  type        = string

  validation {
    condition = length(trimspace(var.project_name)) > 0

    error_message = "Project name cannot be empty."
  }
}

##############################################################################
# APPLICATION NAME
##############################################################################

variable "application_name" {
  description = "Application name associated with the S3 bucket."
  type        = string

  validation {
    condition = length(trimspace(var.application_name)) > 0

    error_message = "Application name cannot be empty."
  }
}

##############################################################################
# ENVIRONMENT
##############################################################################

variable "environment" {
  description = "Deployment environment."

  type = string

  validation {
    condition = contains(
      ["DEV", "TEST", "UAT", "PROD"],
      upper(var.environment)
    )

    error_message = "Environment must be DEV, TEST, UAT or PROD."
  }
}
