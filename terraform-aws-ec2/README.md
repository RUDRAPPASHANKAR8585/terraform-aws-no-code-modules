
# AWS EC2 No-Code Terraform Module

## Overview

Reusable AWS EC2 module designed for
Terraform Enterprise No-Code provisioning.

## Features

- Linux and Windows AMI support
- Configurable EC2 instance types
- Existing subnet and security group support
- Optional IAM instance profile
- Encrypted root EBS volume
- Additional EBS volumes
- IMDSv2 enforcement
- Detailed monitoring
- Termination protection
- Mandatory resource tags

## Default Region

eu-west-1

## Authentication

Uses Terraform Enterprise AWS dynamic
credentials with IAM Role and OIDC.

No static AWS credentials are stored
inside the module.

## Provisioning

1. Publish the module to TFE Private Registry.
2. Select a version.
3. Enable No-Code Ready.
4. Configure the required variable options.
5. Provision a new workspace.
6. Review the Terraform plan.
7. Approve and apply.

## Version

1.0.0
