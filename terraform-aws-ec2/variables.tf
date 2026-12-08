
variable "aws_region" {
  description = "AWS deployment region"
  type        = string
  default     = "eu-west-1"
}

variable "instance_name" {
  description = "Name of the EC2 instance"
  type        = string

  validation {
    condition     = length(trimspace(var.instance_name)) > 0
    error_message = "Instance name cannot be empty."
  }
}

variable "ami_id" {
  description = "Existing AWS AMI ID"
  type        = string

  validation {
    condition     = can(regex("^ami-[0-9a-f]+$", var.ami_id))
    error_message = "Provide a valid AMI ID."
  }
}

variable "instance_type" {
  description = "EC2 instance type"
  type        = string
  default     = "t3.micro"
}

variable "subnet_id" {
  description = "Existing subnet ID"
  type        = string
}

variable "vpc_security_group_ids" {
  description = "Existing security group IDs"
  type        = list(string)

  validation {
    condition = (
      length(var.vpc_security_group_ids) > 0 &&
      alltrue([
        for id in var.vpc_security_group_ids :
        can(regex("^sg-[0-9a-f]+$", id))
      ])
    )
    error_message = "Provide at least one valid security group ID."
  }
}


variable "key_pair_mode" {
  description = "Choose whether to create a new key pair or use an existing one"
  type        = string
  default     = "existing"

  validation {
    condition     = contains(["create", "existing"], var.key_pair_mode)
    error_message = "key_pair_mode must be create or existing."
  }
}

variable "existing_key_pair_name" {
  description = "Name of an existing EC2 key pair"
  type        = string
  default     = null
}

variable "new_key_pair_name" {
  description = "Name of the new EC2 key pair"
  type        = string
  default     = null
}

variable "public_key" {
  description = "SSH public key material for creating a new key pair"
  type        = string
  default     = null
  sensitive   = true
}


variable "iam_instance_profile" {
  description = "Existing IAM instance profile name"
  type        = string
  default     = null
}

variable "associate_public_ip_address" {
  description = "Whether to associate a public IP"
  type        = bool
  default     = false
}

variable "root_volume_size" {
  description = "Root EBS volume size in GB"
  type        = number
  default     = 30

  validation {
    condition     = var.root_volume_size >= 8 && var.root_volume_size <= 16384
    error_message = "Root volume size must be between 8 and 16384 GB."
  }
}

variable "root_volume_type" {
  description = "Root EBS volume type"
  type        = string
  default     = "gp3"

  validation {
    condition = contains(
      ["gp2", "gp3", "io1", "io2", "st1", "sc1"],
      var.root_volume_type
    )
    error_message = "Unsupported root EBS volume type."
  }
}


variable "root_volume_encrypted" {
  description = "Enable encryption for the root EBS volume"
  type        = bool
  default     = true
}

variable "root_volume_kms_key_id" {
  description = "Existing KMS key ARN or ID for root volume encryption"
  type        = string
  default     = null
}



variable "additional_ebs_volumes" {
  description = "Additional EBS volumes to attach to the EC2 instance"

  type = list(object({
    name        = string
    size        = number
    type        = optional(string, "gp3")
    encrypted   = optional(bool, true)
    kms_key_arn = optional(string)
  }))

  default = []

  validation {
    condition = (
      length(var.additional_ebs_volumes) <= 11 &&
      length(distinct([
        for volume in var.additional_ebs_volumes : volume.name
      ])) == length(var.additional_ebs_volumes)
    )
    error_message = "Provide up to 11 volumes with unique names."
  }

  validation {
    condition = alltrue([
      for volume in var.additional_ebs_volumes :
      length(trimspace(volume.name)) > 0 &&
      volume.size >= 1 &&
      volume.size == floor(volume.size) &&
      contains(
        ["gp2", "gp3", "io1", "io2", "st1", "sc1"],
        volume.type
      )
    ])
    error_message = "Check volume names, sizes and supported volume types."
  }

  validation {
    condition = alltrue([
      for volume in var.additional_ebs_volumes :
      volume.encrypted || volume.kms_key_arn == null
    ])
    error_message = "A KMS key can only be supplied for an encrypted volume."
  }
}


variable "monitoring_enabled" {
  description = "Enable detailed EC2 monitoring"
  type        = bool
  default     = false
}

variable "disable_api_termination" {
  description = "Enable EC2 termination protection"
  type        = bool
  default     = false
}

variable "user_data" {
  description = "Optional EC2 bootstrap script"
  type        = string
  default     = null
  sensitive   = true
}

variable "user_data_replace_on_change" {
  description = "Replace instance when user data changes"
  type        = bool
  default     = false
}

variable "environment" {
  description = "Environment name"
  type        = string

  validation {
    condition     = contains(["dev", "test", "uat", "prod"], lower(var.environment))
    error_message = "Environment must be dev, test, uat, or prod."
  }
}

variable "owner" {
  description = "Resource owner"
  type        = string
}

variable "cost_center" {
  description = "Cost center"
  type        = string
}

variable "additional_tags" {
  description = "Additional resource tags"
  type        = map(string)
  default     = {}
}
