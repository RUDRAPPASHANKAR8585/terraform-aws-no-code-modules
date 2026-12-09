
##############################################################################
# AWS Region
##############################################################################

variable "region" {
  description = "AWS region where the S3 bucket will be created."
  type        = string
  default     = "ap-south-1"
}

##############################################################################
# Bucket Configuration
##############################################################################

variable "bucket_name" {
  description = "Bucket name prefix. Account ID and region will be appended automatically."
  type        = string

  validation {
    condition = (
      length(var.bucket_name) >= 3 &&
      length(var.bucket_name) <= 30 &&
      can(regex("^[a-z][a-z0-9-]*[a-z0-9]$", var.bucket_name))
    )

    error_message = "Bucket name must contain only lowercase letters, numbers and hyphens. It must start with a lowercase letter and cannot end with a hyphen."
  }

  validation {
    condition = !contains(
      ["amazon", "aws", "s3"],
      lower(var.bucket_name)
    )

    error_message = "amazon, aws and s3 are reserved bucket names."
  }

  validation {
    condition = (
      !startswith(var.bucket_name, "xn--") &&
      !startswith(var.bucket_name, "sthree-") &&
      !startswith(var.bucket_name, "amzn-s3-demo-")
    )

    error_message = "Bucket name uses an AWS reserved prefix."
  }
}

variable "force_destroy" {
  description = "Allow Terraform to delete all objects in the bucket when destroying it."
  type        = bool
  default     = false
}

##############################################################################
# Default Server-Side Encryption
##############################################################################

variable "encryption_type" {
  description = "S3 server-side encryption algorithm: AES256, aws:kms or aws:kms:dsse."

  type    = string
  default = "AES256"

  validation {
    condition = contains(
      ["AES256", "aws:kms", "aws:kms:dsse"],
      var.encryption_type
    )

    error_message = "Valid values are AES256, aws:kms or aws:kms:dsse."
  }
}

##############################################################################
# KMS Key Selection
##############################################################################

variable "kms_key_type" {
  description = "Select AWS_MANAGED or CUSTOMER_MANAGED KMS key."

  type    = string
  default = "AWS_MANAGED"

  validation {
    condition = contains(
      ["AWS_MANAGED", "CUSTOMER_MANAGED"],
      var.kms_key_type
    )

    error_message = "Valid values are AWS_MANAGED or CUSTOMER_MANAGED."
  }
}

variable "kms_key_alias" {
  description = "Alias of an existing customer-managed KMS key."

  type     = string
  default  = null
  nullable = true

  validation {
    condition = (
      var.kms_key_alias == null ||
      trimspace(var.kms_key_alias) != ""
    )

    error_message = "kms_key_alias cannot be an empty string."
  }
}

##############################################################################
# Amazon S3 Bucket Key
##############################################################################

variable "bucket_key_enabled" {
  description = "Enable S3 Bucket Keys to reduce KMS API requests and costs."

  type    = bool
  default = true
}

##############################################################################
# Versioning
##############################################################################

variable "enable_versioning" {
  description = "Enable versioning for the S3 bucket."
  type        = bool
  default     = true
}

##############################################################################
# Public Access Block
##############################################################################

variable "block_public_acls" {
  description = "Block public ACLs."
  type        = bool
  default     = true
}

variable "ignore_public_acls" {
  description = "Ignore public ACLs."
  type        = bool
  default     = true
}

variable "block_public_policy" {
  description = "Block public bucket policies."
  type        = bool
  default     = true
}

variable "restrict_public_buckets" {
  description = "Restrict public buckets."
  type        = bool
  default     = true
}

##############################################################################
# Object Ownership
##############################################################################

variable "object_ownership" {
  description = "S3 Object Ownership setting."

  type    = string
  default = "BucketOwnerEnforced"

  validation {
    condition = contains(
      [
        "BucketOwnerEnforced",
        "BucketOwnerPreferred",
        "ObjectWriter"
      ],
      var.object_ownership
    )

    error_message = "Valid values are BucketOwnerEnforced, BucketOwnerPreferred or ObjectWriter."
  }
}

##############################################################################
# Resource Tags
##############################################################################

variable "environment" {
  description = "Environment name."
  type        = string
}

variable "project" {
  description = "Project name."
  type        = string
}

variable "application" {
  description = "Application name."
  type        = string
}

variable "additional_tags" {
  description = "Additional custom tags."

  type    = map(string)
  default = {}
}

##############################################################################
# Object Lock
##############################################################################

variable "enable_object_lock" {
  description = "Enable S3 Object Lock."
  type        = bool
  default     = false
}

variable "object_lock_mode" {
  description = "Default retention mode for S3 Object Lock."

  type    = string
  default = "GOVERNANCE"

  validation {
    condition = contains(
      ["GOVERNANCE", "COMPLIANCE"],
      upper(var.object_lock_mode)
    )

    error_message = "Valid values are GOVERNANCE or COMPLIANCE."
  }
}

variable "object_lock_days" {
  description = "Object Lock retention period in days."

  type    = number
  default = null

  validation {
    condition = (
      var.object_lock_days == null ?
      true :
      var.object_lock_days > 0
    )

    error_message = "Retention days must be greater than zero."
  }
}

##############################################################################
# Static Website Hosting
##############################################################################

variable "static_website_type" {
  description = "Static website hosting type: null, website or redirect."

  type    = string
  default = null

  validation {
    condition = (
      var.static_website_type == null ?
      true :
      contains(
        ["website", "redirect"],
        lower(var.static_website_type)
      )
    )

    error_message = "Valid values are website or redirect."
  }
}

variable "website_index_document" {
  description = "Index document for S3 static website hosting."

  type    = string
  default = null
}

variable "website_error_document" {
  description = "Error document for S3 static website hosting."

  type    = string
  default = null
}

##############################################################################
# Website Redirect Hosting
##############################################################################

variable "redirect_host_name" {
  description = "Destination hostname for website redirects."

  type    = string
  default = null
}

variable "redirect_protocol" {
  description = "Protocol for website redirects: http or https."

  type    = string
  default = null

  validation {
    condition = (
      var.redirect_protocol == null ?
      true :
      contains(
        ["http", "https"],
        lower(var.redirect_protocol)
      )
    )

    error_message = "Valid values are http or https."
  }
}

##############################################################################
# Transfer Acceleration
##############################################################################

variable "enable_transfer_acceleration" {
  description = "Enable S3 Transfer Acceleration."
  type        = bool
  default     = false
}

##############################################################################
# Requester Pays
##############################################################################

variable "enable_requester_pays" {
  description = "Enable Requester Pays for the S3 bucket."
  type        = bool
  default     = false
}
