
##############################################################################
# S3 BUCKET OUTPUTS
##############################################################################

output "bucket_name" {
  description = "Generated S3 bucket name."
  value       = aws_s3_bucket.this.bucket
}

output "bucket_id" {
  description = "S3 bucket ID."
  value       = aws_s3_bucket.this.id
}

output "bucket_arn" {
  description = "Amazon Resource Name of the S3 bucket."
  value       = aws_s3_bucket.this.arn
}

output "bucket_region" {
  description = "AWS region where the S3 bucket is created."
  value       = aws_s3_bucket.this.bucket_region
}

output "bucket_domain_name" {
  description = "Global domain name of the S3 bucket."
  value       = aws_s3_bucket.this.bucket_domain_name
}

output "bucket_regional_domain_name" {
  description = "Regional domain name of the S3 bucket."
  value       = aws_s3_bucket.this.bucket_regional_domain_name
}

output "hosted_zone_id" {
  description = "Route 53 hosted zone ID associated with the S3 bucket."
  value       = aws_s3_bucket.this.hosted_zone_id
}

output "bucket_tags" {
  description = "Tags associated with the S3 bucket."
  value       = aws_s3_bucket.this.tags_all
}
