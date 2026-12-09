
##############################################################################
# DATA SOURCES
##############################################################################

data "aws_caller_identity" "current" {}

data "aws_region" "current" {}

##############################################################################
# S3 BUCKET
##############################################################################

resource "aws_s3_bucket" "this" {

  bucket = local.generated_bucket_name

  force_destroy = false

  tags = local.s3_tags

}

##############################################################################
# S3 SERVER-SIDE ENCRYPTION
##############################################################################

resource "aws_s3_bucket_server_side_encryption_configuration" "this" {

  bucket = aws_s3_bucket.this.id

  lifecycle {

    precondition {
      condition = (
        var.kms_key_id != null &&
        length(trimspace(var.kms_key_id)) > 0
      )

      error_message = "An existing customer-managed KMS key ARN, ID or alias must be provided."
    }

  }

  rule {

    ##########################################################################
    # BUCKET KEY
    ##########################################################################

    bucket_key_enabled = (
      var.encryption_type == "aws:kms"
    )

    ##########################################################################
    # DEFAULT ENCRYPTION
    ##########################################################################

    apply_server_side_encryption_by_default {

      sse_algorithm = var.encryption_type

      kms_master_key_id = var.kms_key_id

    }

  }

  depends_on = [
    aws_s3_bucket.this
  ]

}

##############################################################################
# S3 VERSIONING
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
# S3 OBJECT OWNERSHIP CONTROLS
##############################################################################

resource "aws_s3_bucket_ownership_controls" "this" {

  bucket = aws_s3_bucket.this.id

  rule {

    object_ownership = "BucketOwnerEnforced"

  }

  depends_on = [
    aws_s3_bucket.this
  ]

}

##############################################################################
# S3 PUBLIC ACCESS BLOCK
##############################################################################

resource "aws_s3_bucket_public_access_block" "this" {

  bucket = aws_s3_bucket.this.id

  block_public_acls       = true
  ignore_public_acls      = true
  block_public_policy     = true
  restrict_public_buckets = true

  depends_on = [
    aws_s3_bucket.this
  ]

}
