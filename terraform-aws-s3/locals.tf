
##############################################################################
# LOCAL VALUES
##############################################################################

locals {

  ##########################################################################
  # Generate S3 Bucket Name
  ##########################################################################

  generated_bucket_name = format(
    "%s-%s-%s",
    var.bucket_name,
    data.aws_caller_identity.current.account_id,
    data.aws_region.current.region
  )

  ##########################################################################
  # Standard S3 Resource Tags
  ##########################################################################

  s3_tags = {
    Name        = local.generated_bucket_name
    Project     = var.project_name
    Application = var.application_name
    Environment = upper(var.environment)
    ManagedBy   = "Terraform"
  }

}
