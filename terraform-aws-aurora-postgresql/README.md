# Aurora PostgreSQL – Terraform Enterprise No-Code Module

This repository is a dedicated **Aurora PostgreSQL No-Code Ready root module**. It is based on the supplied working `RDS/modules/aurora-postgresql` implementation. The PostgreSQL resources have been moved into the repository root so that the No-Code module's resource configuration is defined directly in the root module.

## Repository structure

```text
terraform-aws-aurora-postgresql-no-code/
├── main.tf                         # Aurora PostgreSQL cluster
├── variables.tf                    # No-Code input variables
├── outputs.tf                      # Cluster, instance, network and parameter outputs
├── versions.tf                     # Terraform/provider constraints and AWS provider
├── terraform.tfvars.example        # Local testing example only
├── README.md
├── iam.tf
├── instances.tf
├── locals.tf
├── parameter-groups.tf
├── security-groups.tf
├── subnet-groups.tf
└── validations.tf
```

There is intentionally **no `modules/aurora-postgresql` child-module call** in this No-Code root. HashiCorp's No-Code module design guidance says to define the module's resources in the root directory. A `modules/` directory is valid for ordinary nested modules, but keeping the entire database implementation only inside a child module is not the layout we should use for this No-Code Ready module. See [HashiCorp's No-Code module design requirements](https://docs.hashicorp.com/terraform/enterprise/workspaces/no-code-provisioning/module-design) and [official tutorial](https://developer.hashicorp.com/terraform/tutorials/cloud/no-code-provisioning).

## Resources and capabilities

- Aurora PostgreSQL cluster and writer instance.
- Configurable reader instances.
- Provisioned and Aurora Serverless v2 deployment modes.
- Existing VPC and subnet integration, with subnet/VPC/AZ validation.
- Database security group with explicit CIDR or source-security-group ingress rules.
- Optional custom cluster and instance parameter groups.
- RDS-managed master credentials in AWS Secrets Manager.
- Storage encryption and optional customer-managed KMS keys.
- Backup retention, maintenance/backup windows, deletion protection and final snapshots.
- Enhanced Monitoring, CloudWatch log exports, Performance Insights and Database Insights.
- IAM database authentication, optional Data API HTTP endpoint, and resource tags.

The module does not create a VPC or subnets. Supply an existing VPC ID and at least two subnet IDs spanning at least two Availability Zones.

## No-Code inputs

The input names retain the `aurora_postgresql_` prefix from the supplied working root module. `aws_region` defaults to `ap-south-1`. Variables without defaults, such as cluster name, engine version, VPC ID and subnet IDs, must be supplied in the No-Code provisioning form or by an approved workspace variable set.

## Security defaults and controls

- Storage encryption is enabled by default. If no customer-managed KMS key is supplied, AWS-managed encryption is used.
- Public accessibility is disabled by default. The instance configuration requires both `aurora_postgresql_publicly_accessible` and `aurora_postgresql_allow_public_access` to be true before setting instances publicly accessible. Keep both false unless an approved exception exists.
- Ingress rules default to an empty map. Add only approved source security group IDs or narrowly scoped CIDRs; do not use `0.0.0.0/0`.
- RDS manages the master password and stores the secret in Secrets Manager; no plaintext master password input is exposed.
- Deletion protection is enabled by default. A final snapshot identifier is required when `aurora_postgresql_skip_final_snapshot = false`.
- AWS credentials must be made available to No-Code workspaces through your organization's approved TFE variable-set or dynamic-credentials mechanism. Do not commit credentials.

## Local validation

Copy `terraform.tfvars.example` to `terraform.tfvars`, replace the example VPC/subnet IDs, and run from this repository root:

```shell
terraform fmt -recursive
terraform init
terraform validate
terraform plan -var-file=terraform.tfvars
```

Review the plan before applying, especially the subnet selection, ingress sources, encryption, deletion protection, and final snapshot behavior.

## Publishing to Terraform Enterprise

1. Commit the contents of this directory at the root of a dedicated VCS repository (or configure the TFE module working directory to this directory).
2. Publish the repository as a private AWS module in the private registry using a valid module name.
3. Enable the **No-Code Ready** allowlist option for the published module.
4. Confirm that newly created No-Code workspaces receive AWS provider credentials through the approved organization configuration. The AWS provider block is declared directly in this module, as required for No-Code provisioning.
5. Test with a non-production account and review the plan before applying.

## State-address note

The resources are now defined directly in the root module instead of under `module.aurora_postgresql`. If a previous version of the child-module layout has already been applied to a workspace, do not simply replace the code and apply. The Terraform resource addresses will change; plan and perform an explicit state migration (or use `moved` blocks where appropriate) before adopting this flattened layout. If this module has not yet been applied, no state migration is needed.
