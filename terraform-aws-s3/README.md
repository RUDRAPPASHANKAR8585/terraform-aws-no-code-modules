# Terraform AWS S3 – No-Code Module

## 1. Overview

This Terraform module provisions Amazon S3 buckets in AWS using Terraform Enterprise (TFE) No-Code provisioning.

The module is designed to provide a simplified and standardized S3 provisioning experience. Users can configure the required bucket settings through the TFE No-Code interface without modifying Terraform code.

The initial release focuses on:

- S3 bucket creation
- AWS IAM Assume Role
- Bucket versioning
- AWS KMS encryption (SSE-KMS)
- Dual-layer AWS KMS encryption (DSSE-KMS)
- Mandatory organizational resource tagging
- Secure default bucket configurations

## 2. Supported Features

| Feature | Configuration |
|---|---|
| S3 Bucket Creation | Supported |
| IAM Assume Role | Supported through AWS provider configuration |
| Bucket Naming | Automatically generated |
| Versioning | Enabled / Suspended |
| SSE-KMS Encryption | Supported |
| DSSE-KMS Encryption | Supported |
| Existing Customer-Managed KMS Key | Supported |
| S3 Bucket Key | Enabled for SSE-KMS |
| Object Ownership | BucketOwnerEnforced |
| Public Access Block | All four settings enabled |
| Project Tag | Supported |
| Application Tag | Supported |
| Environment Tag | Supported |
| Terraform Management Tag | Automatically applied |

## 3. Terraform Requirements

| Component | Version |
|---|---|
| Terraform | >= 1.5.0, < 2.0.0 |
| AWS Provider | ~> 6.0 |

AWS credentials must be configured in the Terraform Enterprise execution environment.

## 4. Module Structure

```text
terraform-aws-s3/
│
├── README.md
├── locals.tf
├── main.tf
├── outputs.tf
├── variables.tf
└── versions.tf
```

`terraform.tfvars` can be maintained temporarily for local testing. It should not be included in the published No-Code module when users will configure their values through TFE.

No nested modules are required.

## 5. No-Code User Inputs

The module exposes the following eight required user inputs.

| Variable | Type | Description |
|---|---|---|
| aws_role_arn | string | Target AWS account IAM role ARN |
| bucket_name | string | S3 bucket name prefix |
| enable_versioning | bool | Enable or suspend bucket versioning |
| encryption_type | string | Select encryption type |
| kms_key_id | string | Existing customer-managed KMS key identifier |
| project_name | string | Project name for resource tagging |
| application_name | string | Application name for resource tagging |
| environment | string | Deployment environment |

The AWS region is configurable through the `region` variable and defaults to `ap-south-1`.

## 6. TFE Dropdown Configuration

Configure the following options in the Terraform Enterprise No-Code module settings.

### Versioning

Variable: `enable_versioning`

| Option | Value |
|---|---|
| Enabled | true |
| Suspended | false |

### Encryption Type

Variable: `encryption_type`

| Option | Value |
|---|---|
| AWS KMS | aws:kms |
| AWS KMS Dual-Layer Encryption | aws:kms:dsse |

### Environment

Variable: `environment`

| Option | Value |
|---|---|
| Development | DEV |
| Testing | TEST |
| User Acceptance Testing | UAT |
| Production | PROD |

Other variables are provided as text inputs.

## 7. S3 Bucket Naming Convention

The module automatically generates the bucket name using:

```text
<bucket_name>-<account_id>-<region>
```

Example:

```text
company-app-data-123456789012-ap-south-1
```

The account ID and region are retrieved dynamically using AWS data sources.

This naming convention helps maintain globally unique bucket names across AWS accounts and regions.

## 8. Encryption Configuration

The module supports two encryption configurations.

### 8.1 AWS KMS – SSE-KMS

Terraform value:

```hcl
encryption_type = "aws:kms"
```

The user must provide an existing customer-managed KMS key through `kms_key_id`.

Example:

```hcl
kms_key_id = "arn:aws:kms:ap-south-1:123456789012:key/example-key-id"
```

S3 Bucket Keys are enabled for this encryption configuration.

### 8.2 AWS KMS – DSSE-KMS

Terraform value:

```hcl
encryption_type = "aws:kms:dsse"
```

The user must provide an existing customer-managed KMS key through `kms_key_id`.

DSSE-KMS provides dual-layer server-side encryption.

S3 Bucket Keys are disabled for this configuration because DSSE-KMS does not support S3 Bucket Keys.

### 8.3 KMS Key Requirements

- Only existing customer-managed KMS keys are supported.
- The module does not create new KMS keys.
- AWS-managed KMS keys are not offered as a selection in this release.
- The KMS key must be in the same AWS Region as the S3 bucket.
- The target IAM role must have the required KMS permissions.
- The KMS key policy must authorize the target IAM role.

Supported KMS key references include key ARN, key ID and alias.

## 9. Versioning Configuration

The module supports two versioning configurations.

| Value | Behaviour |
|---|---|
| true | Enable bucket versioning |
| false | Suspend bucket versioning |

Example:

```hcl
enable_versioning = true
```

Versioning helps preserve multiple versions of objects stored in the bucket.

## 10. Security Configuration

The module applies the following security defaults internally.

### Object Ownership

```hcl
object_ownership = "BucketOwnerEnforced"
```

ACLs are disabled, and the bucket owner owns all objects.

### Public Access Block

All four public access block settings are enabled:

```hcl
block_public_acls       = true
ignore_public_acls      = true
block_public_policy     = true
restrict_public_buckets = true
```

These settings are not exposed as user inputs in the initial release.

### Bucket Deletion Protection

The module uses:

```hcl
force_destroy = false
```

This prevents Terraform from automatically deleting non-empty buckets during destruction.

## 11. Resource Tagging

The module automatically applies mandatory organizational tags.

| Tag Key | Source |
|---|---|
| Name | Generated bucket name |
| Project | project_name |
| Application | application_name |
| Environment | environment |
| ManagedBy | Terraform |

Example:

```text
Project     = NOVARTIS
Application = S3
Environment = DEV
ManagedBy   = Terraform
```

Environment values are normalized to uppercase.

## 12. AWS IAM Assume Role

The module is designed to provision resources in the target AWS account using an IAM role ARN provided through the No-Code interface.

The target IAM role must:

- Trust the TFE source AWS identity.
- Allow the required S3 bucket creation and configuration operations.
- Allow the required KMS encryption operations.
- Have the appropriate permissions for the selected encryption configuration.

The TFE source identity must have permission to call `sts:AssumeRole`.

No IAM roles or IAM policies are created by this module.

## 13. Terraform Outputs

| Output | Description |
|---|---|
| bucket_name | Generated S3 bucket name |
| bucket_id | S3 bucket ID |
| bucket_arn | S3 bucket ARN |
| bucket_region | AWS region |
| bucket_domain_name | Global bucket domain name |
| bucket_regional_domain_name | Regional bucket domain name |
| hosted_zone_id | S3 hosted zone ID |
| bucket_tags | Tags associated with the bucket |

## 14. Local Testing

For local testing, configure the required values in `terraform.tfvars`.

Example:

```hcl
aws_role_arn = "arn:aws:iam::123456789012:role/S3ProvisionRole"

region      = "ap-south-1"
bucket_name = "company-app-data"

enable_versioning = true

encryption_type = "aws:kms"

kms_key_id = "arn:aws:kms:ap-south-1:123456789012:key/example-key-id"

project_name     = "NOVARTIS"
application_name = "S3"
environment      = "DEV"
```

Replace the example IAM role and KMS key identifiers with valid values from the target AWS account.

For DSSE-KMS testing, change:

```hcl
encryption_type = "aws:kms:dsse"
```

## 15. Terraform Validation

Run the following commands before deployment:

```bash
terraform fmt -recursive

terraform init

terraform validate

terraform plan
```

Review the Terraform plan before applying the configuration.

## 16. TFE No-Code Publishing

The module is intended to be published through the Terraform Enterprise private module registry.

Deployment workflow:

1. Commit the finalized Terraform module files to the configured VCS repository.
2. Connect the repository to the Terraform Enterprise private module registry.
3. Publish a new module version.
4. Configure the No-Code provisioning settings.
5. Configure dropdown options for versioning, encryption and environment.
6. Create a No-Code workspace.
7. Provide the required eight user inputs.
8. Review the Terraform plan.
9. Apply the configuration after approval.

The temporary `terraform.tfvars` file should be excluded from the published module source.

## 17. Excluded Features

The following features are outside the scope of this initial release:

- AES256 / SSE-S3 encryption
- AWS-managed KMS key selection
- KMS key creation
- SNS/SQS/Lambda notifications
- EventBridge notifications
- Bucket policies
- Lifecycle rules
- Replication rules
- Static website hosting
- Object Lock
- Transfer Acceleration
- Requester Pays
- CORS configuration

These features may be considered for future module releases.

## 18. Security Considerations

- Public access blocking is enabled by default.
- Bucket ownership is enforced.
- Encryption is configured using an existing customer-managed KMS key.
- No IAM roles or policies are created by the module.
- No AWS credentials are hardcoded.
- Terraform state must be protected because it can contain sensitive infrastructure information.
- The target role and KMS key policies must be reviewed before production deployment.

## 19. Future Enhancements

Potential future enhancements include:

- S3 Lifecycle Management
- Cross-Region Replication
- Bucket Policies
- CORS Configuration
- S3 Event Notifications
- S3 Access Logging
- Intelligent Tiering
- S3 Inventory

## 20. License

Internal organizational use.
