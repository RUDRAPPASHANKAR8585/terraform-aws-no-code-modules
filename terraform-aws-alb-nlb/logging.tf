
# Look up the existing S3 bucket used for ALB/NLB access logs.
# The bucket is not created or managed by this module.

data "aws_s3_bucket" "access_logs" {
  count = (
    var.enable_access_logs &&
    var.access_logs_bucket != null &&
    trimspace(var.access_logs_bucket) != ""
  ) ? 1 : 0

  bucket = var.access_logs_bucket
}

# Retrieve the AWS region configured for this module's provider.
data "aws_region" "current" {}
