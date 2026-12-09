
##############################################################################
# S3 BUCKET OUTPUTS
##############################################################################

output "bucket_name" {
  description = "The name of the S3 bucket."
  value       = aws_s3_bucket.this.bucket
}

output "bucket_id" {
  description = "The ID of the S3 bucket."
  value       = aws_s3_bucket.this.id
}

output "bucket_arn" {
  description = "The Amazon Resource Name (ARN) of the S3 bucket."
  value       = aws_s3_bucket.this.arn
}

output "bucket_region" {
  description = "The AWS region where the S3 bucket is created."
  value       = aws_s3_bucket.this.bucket_region
}

output "bucket_domain_name" {
  description = "The bucket's global domain name."
  value       = aws_s3_bucket.this.bucket_domain_name
}

output "bucket_regional_domain_name" {
  description = "The bucket's regional domain name."
  value       = aws_s3_bucket.this.bucket_regional_domain_name
}

output "hosted_zone_id" {
  description = "The Route 53 hosted zone ID associated with the S3 bucket's regional endpoint."
  value       = aws_s3_bucket.this.hosted_zone_id
}

output "bucket_tags" {
  description = "A map of tags associated with the S3 bucket."
  value       = aws_s3_bucket.this.tags_all
}
