# Terraform AWS S3 – No-Code Module

## 1. Introduction

This Terraform module provisions and manages Amazon S3 buckets in AWS using configurable S3 features.

The module is designed for Terraform Enterprise (TFE) No-Code provisioning. Users can configure S3 bucket settings through workspace variables without modifying Terraform code.

The module uses a flat-file structure with all resources and configurations maintained at the root level.

## 2. Supported Features

| Feature | Supported |
|---|---|
| S3 Bucket Creation | Yes |
| Automatic Bucket Naming | Yes |
| Server-Side Encryption | Yes |
| AWS-Managed KMS Encryption | Yes |
| Existing Customer-Managed KMS Key | Yes |
| S3 Bucket Key | Yes |
| Versioning | Yes |
| Object Ownership Controls | Yes |
| Public Access Block | Yes |
| Static Website Hosting | Yes |
| Website Redirect | Yes |
| Transfer Acceleration | Yes |
| Requester Pays | Yes |
| Object Lock | Yes |
| Custom Tags | Yes |
| SNS/SQS/Lambda Notifications | No |
| EventBridge Notifications | No |

## 3. Unsupported Features

The following features are not included in the current release:

- SNS, SQS and Lambda Event Notifications
- Amazon EventBridge Notifications
- Lifecycle Rules
- Replication Rules
- Bucket Policies
- Cross-Origin Resource Sharing (CORS)
- Inventory Configurations
- Intelligent Tiering
- Analytics Configurations
- S3 Access Points
- Multi-Region Access Points
- Storage Lens

These features can be considered for future enhancements.

## 4. Requirements

| Component | Version |
|---|---|
| Terraform | >= 1.5.0, < 2.0.0 |
| AWS Provider | ~> 6.0 |

AWS credentials and permissions must be configured through the Terraform Enterprise execution environment.

## 5. Module Structure

```text
terraform-aws-s3/
│
├── README.md
├── locals.tf
├── main.tf
├── outputs.tf
├── terraform.tfvars
├── variables.tf
└── versions.tf
```

No nested modules or additional root wrapper are required.

## 6. Bucket Naming Convention

The module automatically generates the bucket name using the following format:

```text
<bucket_name>-<account_id>-<region>
```

Example:

```text
company-app-data-123456789012-ap-south-1
```

The account ID and AWS region are retrieved dynamically.

This helps maintain unique bucket names across AWS accounts and regions.

## 7. Server-Side Encryption

The module supports the following encryption configurations:

| Encryption Type | Description |
|---|---|
| AES256 | S3-managed encryption (SSE-S3) |
| aws:kms | AWS KMS encryption (SSE-KMS) |
| aws:kms:dsse | Dual-layer server-side encryption (DSSE-KMS) |

### KMS Key Selection

Two KMS key selection options are supported:

**AWS Managed Key**

```hcl
encryption_type = "aws:kms"
kms_key_type    = "AWS_MANAGED"
```

**Existing Customer-Managed Key**

```hcl
encryption_type = "aws:kms"
kms_key_type    = "CUSTOMER_MANAGED"
kms_key_alias   = "alias/my-s3-key"
```

The module does not create new KMS keys. It references an existing customer-managed KMS key when selected.

## 8. Versioning

Enable or disable S3 bucket versioning.

```hcl
enable_versioning = true
```

Supported values:

- `true` – Enable versioning.
- `false` – Suspend versioning.

## 9. Public Access Block

The module supports all four S3 public access block settings.

```hcl
block_public_acls       = true
ignore_public_acls      = true
block_public_policy     = true
restrict_public_buckets = true
```

All settings default to `true` to maintain secure bucket configurations.

## 10. Object Ownership

Supported ownership configurations:

- BucketOwnerEnforced
- BucketOwnerPreferred
- ObjectWriter

Example:

```hcl
object_ownership = "BucketOwnerEnforced"
```

## 11. Static Website Hosting

Static website hosting supports two configurations.

### Website Hosting

```hcl
static_website_type      = "website"
website_index_document  = "index.html"
website_error_document  = "error.html"
```

### Website Redirect

```hcl
static_website_type = "redirect"
redirect_host_name  = "www.example.com"
redirect_protocol   = "https"
```

To disable website hosting:

```hcl
static_website_type = null
```

## 12. Transfer Acceleration

Enable S3 Transfer Acceleration:

```hcl
enable_transfer_acceleration = true
```

Default:

```hcl
enable_transfer_acceleration = false
```

## 13. Requester Pays

Enable Requester Pays:

```hcl
enable_requester_pays = true
```

Default:

```hcl
enable_requester_pays = false
```

## 14. Object Lock

Object Lock supports GOVERNANCE and COMPLIANCE retention modes.

Example:

```hcl
enable_object_lock = true
object_lock_mode   = "GOVERNANCE"
object_lock_days   = 30
```

Object Lock requires an appropriate bucket creation configuration and versioning. Retention settings should be reviewed before deployment.

## 15. Tags

The module supports mandatory tags and additional custom tags.

Example:

```hcl
environment = "DEV"
project     = "POC"
application = "S3"

additional_tags = {
  Owner      = "CloudOps"
  CostCenter = "12345"
}
```

## 16. Terraform Enterprise No-Code Deployment

The module is intended to be published as a Terraform Enterprise No-Code module.

Deployment process:

1. Upload the module source to the configured VCS repository.
2. Configure the module in Terraform Enterprise.
3. Publish it as a No-Code module.
4. Create a workspace using the No-Code module.
5. Configure the required variables in workspace variables.
6. Review the Terraform plan.
7. Apply the configuration after approval.

The temporary `terraform.tfvars` file is intended for local testing. Production workspace configuration will be maintained through TFE workspace variables.

## 17. Inputs

| Name | Type | Default | Required |
|---|---|---|---|
| region | string | ap-south-1 | No |
| bucket_name | string | - | Yes |
| force_destroy | bool | false | No |
| encryption_type | string | AES256 | No |
| kms_key_type | string | AWS_MANAGED | No |
| kms_key_alias | string | null | No |
| bucket_key_enabled | bool | true | No |
| enable_versioning | bool | true | No |
| block_public_acls | bool | true | No |
| ignore_public_acls | bool | true | No |
| block_public_policy | bool | true | No |
| restrict_public_buckets | bool | true | No |
| object_ownership | string | BucketOwnerEnforced | No |
| environment | string | - | Yes |
| project | string | - | Yes |
| application | string | - | Yes |
| additional_tags | map(string) | {} | No |
| enable_object_lock | bool | false | No |
| object_lock_mode | string | GOVERNANCE | No |
| object_lock_days | number | null | No |
| static_website_type | string | null | No |
| website_index_document | string | null | No |
| website_error_document | string | null | No |
| redirect_host_name | string | null | No |
| redirect_protocol | string | null | No |
| enable_transfer_acceleration | bool | false | No |
| enable_requester_pays | bool | false | No |

## 18. Outputs

| Name | Description |
|---|---|
| bucket_name | S3 bucket name |
| bucket_id | S3 bucket ID |
| bucket_arn | S3 bucket ARN |
| bucket_region | AWS region |
| bucket_domain_name | Global bucket domain name |
| bucket_regional_domain_name | Regional bucket domain name |
| hosted_zone_id | S3 hosted zone ID |
| bucket_tags | S3 bucket tags |

## 19. Security Considerations

- Public access blocking is enabled by default.
- Server-side encryption is configured by default.
- Existing customer-managed KMS keys can be referenced.
- No IAM roles or policies are created by this module.
- No AWS credentials or secrets are hardcoded.
- AWS permissions are managed through the Terraform Enterprise execution role.
- Bucket deletion with object removal is disabled by default.

## 20. Validation

Before publishing the module, validate the Terraform configuration:

```bash
terraform fmt -recursive

terraform init

terraform validate

terraform plan
```

Test the supported S3 configurations before publishing the No-Code module.

## 21. Future Enhancements

Potential future enhancements:

- Lifecycle Rules
- Replication Rules
- Bucket Policies
- CORS Rules
- Inventory Configurations
- Intelligent Tiering
- Analytics Configurations
- Event Notifications
- CloudWatch Log Delivery
- S3 Access Points
- Storage Lens

## 22. License

MIT License
