
##############################################################################
# DATA SOURCES
##############################################################################

data "aws_caller_identity" "current" {}

data "aws_region" "current" {}

##############################################################################
# CUSTOMER-MANAGED KMS KEY LOOKUP
##############################################################################

data "aws_kms_key" "customer" {
  count = (
    var.kms_key_type == "CUSTOMER_MANAGED" &&
    local.kms_key_alias != null
  ) ? 1 : 0

  key_id = local.kms_key_alias
}

##############################################################################
# S3 BUCKET CONFIGURATION
##############################################################################

resource "aws_s3_bucket" "this" {

  bucket = local.generated_bucket_name

  force_destroy = var.force_destroy

  tags = merge(
    var.additional_tags,
    {
      Environment = var.environment
      Project     = var.project
      Application = var.application
    },
    {
      Name      = var.bucket_name
      ManagedBy = "Terraform"
      Terraform = "true"
    }
  )
}

##############################################################################
# SERVER-SIDE ENCRYPTION CONFIGURATION
##############################################################################

resource "aws_s3_bucket_server_side_encryption_configuration" "this" {

  bucket = aws_s3_bucket.this.id

  lifecycle {

    ##########################################################################
    # CUSTOMER-MANAGED KMS KEY VALIDATION
    ##########################################################################

    precondition {
      condition = !(
        var.kms_key_type == "CUSTOMER_MANAGED" &&
        (
          var.encryption_type == "aws:kms" ||
          var.encryption_type == "aws:kms:dsse"
        ) &&
        try(length(trimspace(var.kms_key_alias)) == 0, true)
      )

      error_message = "kms_key_alias must be provided when using a customer-managed KMS key."
    }

    ##########################################################################
    # PREVENT UNNECESSARY KMS OPTIONS FOR SSE-S3
    ##########################################################################

    precondition {
      condition = !(
        var.encryption_type == "AES256" &&
        (
          var.kms_key_type != "AWS_MANAGED" ||
          var.kms_key_alias != null
        )
      )

      error_message = "kms_key_type and kms_key_alias are not applicable when encryption_type is AES256."
    }
  }

  rule {

    ##########################################################################
    # BLOCK SSE-C UPLOADS
    ##########################################################################

    blocked_encryption_types = ["SSE-C"]

    ##########################################################################
    # AMAZON S3 BUCKET KEYS
    ##########################################################################

    bucket_key_enabled = (
      var.encryption_type == "aws:kms"
      ? var.bucket_key_enabled
      : false
    )

    ##########################################################################
    # DEFAULT ENCRYPTION
    ##########################################################################

    apply_server_side_encryption_by_default {

      sse_algorithm = var.encryption_type

      kms_master_key_id = (
        var.encryption_type == "AES256"
        ? null
        : (
          var.kms_key_type == "CUSTOMER_MANAGED"
          ? data.aws_kms_key.customer[0].arn
          : null
        )
      )
    }
  }

  depends_on = [
    aws_s3_bucket.this
  ]
}

##############################################################################
# BUCKET VERSIONING CONFIGURATION
##############################################################################

resource "aws_s3_bucket_versioning" "this" {

  bucket = aws_s3_bucket.this.id

  versioning_configuration {
    status = (
      var.enable_versioning
      ? "Enabled"
      : "Suspended"
    )
  }

  depends_on = [
    aws_s3_bucket.this
  ]
}

##############################################################################
# OWNERSHIP CONTROLS CONFIGURATION
##############################################################################

resource "aws_s3_bucket_ownership_controls" "this" {

  bucket = aws_s3_bucket.this.id

  rule {
    object_ownership = var.object_ownership
  }

  depends_on = [
    aws_s3_bucket.this
  ]
}

##############################################################################
# PUBLIC ACCESS BLOCK CONFIGURATION
##############################################################################

resource "aws_s3_bucket_public_access_block" "this" {

  bucket = aws_s3_bucket.this.id

  block_public_acls       = var.block_public_acls
  ignore_public_acls      = var.ignore_public_acls
  block_public_policy     = var.block_public_policy
  restrict_public_buckets = var.restrict_public_buckets

  depends_on = [
    aws_s3_bucket.this
  ]
}

##############################################################################
# STATIC WEBSITE CONFIGURATION
##############################################################################

resource "aws_s3_bucket_website_configuration" "this" {

  count = var.static_website_type != null ? 1 : 0

  bucket = aws_s3_bucket.this.id

  lifecycle {

    ##########################################################################
    # WEBSITE HOSTING VALIDATION
    ##########################################################################

    precondition {
      condition = (
        var.static_website_type == null ||
        var.static_website_type == "redirect" ||
        (
          var.static_website_type == "website" &&
          try(
            length(trimspace(var.website_index_document)) > 0,
            false
          )
        )
      )

      error_message = "website_index_document must be provided when static_website_type is website."
    }

    ##########################################################################
    # REDIRECT HOSTING VALIDATION
    ##########################################################################

    precondition {
      condition = (
        var.static_website_type == null ||
        var.static_website_type == "website" ||
        (
          var.static_website_type == "redirect" &&
          try(
            length(trimspace(var.redirect_host_name)) > 0,
            false
          )
        )
      )

      error_message = "redirect_host_name must be provided when static_website_type is redirect."
    }

    ##########################################################################
    # MUTUAL EXCLUSIVITY VALIDATION
    ##########################################################################

    precondition {
      condition = (
        var.static_website_type == null ||
        (
          var.static_website_type == "website" &&
          var.redirect_host_name == null &&
          var.redirect_protocol == null
        ) ||
        (
          var.static_website_type == "redirect" &&
          var.website_index_document == null &&
          var.website_error_document == null
        )
      )

      error_message = "Only one hosting type can be configured. Either website or redirect."
    }
  }

  ##########################################################################
  # WEBSITE INDEX DOCUMENT
  ##########################################################################

  dynamic "index_document" {
    for_each = (
      var.static_website_type == "website"
      ? [1]
      : []
    )

    content {
      suffix = var.website_index_document
    }
  }

  ##########################################################################
  # WEBSITE ERROR DOCUMENT
  ##########################################################################

  dynamic "error_document" {
    for_each = (
      var.static_website_type == "website" &&
      try(
        length(trimspace(var.website_error_document)) > 0,
        false
      )
      ? [1]
      : []
    )

    content {
      key = var.website_error_document
    }
  }

  ##########################################################################
  # REDIRECT HOSTING
  ##########################################################################

  dynamic "redirect_all_requests_to" {
    for_each = (
      var.static_website_type == "redirect"
      ? [1]
      : []
    )

    content {
      host_name = var.redirect_host_name
      protocol  = var.redirect_protocol
    }
  }

  depends_on = [
    aws_s3_bucket.this
  ]
}

##############################################################################
# TRANSFER ACCELERATION CONFIGURATION
##############################################################################

resource "aws_s3_bucket_accelerate_configuration" "this" {

  count = var.enable_transfer_acceleration ? 1 : 0

  bucket = aws_s3_bucket.this.id

  status = (
    var.enable_transfer_acceleration
    ? "Enabled"
    : "Suspended"
  )

  depends_on = [
    aws_s3_bucket.this
  ]
}

##############################################################################
# REQUESTER PAYS CONFIGURATION
##############################################################################

resource "aws_s3_bucket_request_payment_configuration" "this" {

  count = var.enable_requester_pays ? 1 : 0

  bucket = aws_s3_bucket.this.id

  payer = (
    var.enable_requester_pays
    ? "Requester"
    : "BucketOwner"
  )

  depends_on = [
    aws_s3_bucket.this
  ]
}

##############################################################################
# OBJECT LOCK CONFIGURATION
##############################################################################

resource "aws_s3_bucket_object_lock_configuration" "this" {

  count = var.enable_object_lock ? 1 : 0

  bucket = aws_s3_bucket.this.id

  lifecycle {

    precondition {
      condition = (
        var.object_lock_days != null &&
        var.object_lock_days > 0
      )

      error_message = "object_lock_days must be greater than zero when Object Lock is enabled."
    }
  }

  rule {
    default_retention {
      mode = var.object_lock_mode
      days = var.object_lock_days
    }
  }

  depends_on = [
    aws_s3_bucket.this,
    aws_s3_bucket_versioning.this
  ]
}
