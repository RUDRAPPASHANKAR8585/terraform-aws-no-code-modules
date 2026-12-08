# -----------------------------------------------------------------------------
# Required requester inputs
# -----------------------------------------------------------------------------
variable "cluster_name" {
  description = "Unique EKS cluster name (1-50 characters; IAM role names are derived from this value)."
  type        = string
  validation {
    condition     = can(regex("^[0-9A-Za-z][0-9A-Za-z-]{0,49}$", var.cluster_name))
    error_message = "Use 1-50 letters, numbers, or hyphens; the first character must be alphanumeric."
  }
}

variable "environment" {
  description = "Deployment environment."
  type        = string
  validation {
    condition     = contains(["dev", "test", "prod"], lower(var.environment))
    error_message = "environment must be dev, test, or prod."
  }
}

variable "aws_region" {
  description = "AWS region in which to deploy the EKS cluster."
  type        = string
  validation {
    condition     = can(regex("^[a-z]{2}(-[a-z]+)?-[a-z]+-[0-9]+$", var.aws_region))
    error_message = "aws_region must be a valid AWS region identifier, such as ap-south-1."
  }
}

variable "vpc_id" {
  description = "ID of the existing VPC. The VPC must already exist in aws_region."
  type        = string
  validation {
    condition     = can(regex("^vpc-[0-9a-f]+$", var.vpc_id))
    error_message = "vpc_id must be a valid VPC ID."
  }
}

variable "subnet_ids" {
  description = "Existing private subnet IDs in the selected VPC, spanning at least two Availability Zones."
  type        = list(string)
  validation {
    condition     = length(var.subnet_ids) >= 2 && length(distinct(var.subnet_ids)) == length(var.subnet_ids) && alltrue([for id in var.subnet_ids : can(regex("^subnet-[0-9a-f]+$", id))])
    error_message = "Provide at least two unique, valid subnet IDs."
  }
}

# -----------------------------------------------------------------------------
# Cluster configuration
# -----------------------------------------------------------------------------
variable "cluster_version" {
  description = "Approved Kubernetes version for the EKS control plane."
  type        = string
  default     = "1.34"
}

variable "deletion_protection" {
  description = "Enable EKS cluster deletion protection."
  type        = bool
  default     = true
}

variable "cluster_log_types" {
  description = "EKS control-plane log types to publish to CloudWatch Logs."
  type        = set(string)
  default     = ["api", "audit", "authenticator", "controllerManager", "scheduler"]
  validation {
    condition     = length(setsubtract(var.cluster_log_types, toset(["api", "audit", "authenticator", "controllerManager", "scheduler"]))) == 0
    error_message = "Unsupported EKS control-plane log type."
  }
}

# -----------------------------------------------------------------------------
# Node group selection and sizing (both groups are enabled by default)
# -----------------------------------------------------------------------------
variable "node_group_type" {
  description = "Managed node groups to create: linux, windows, or both. The no-code default creates both."
  type        = string
  default     = "linux"
  validation {
    condition     = contains(["linux", "windows", "both"], lower(var.node_group_type))
    error_message = "node_group_type must be linux, windows, or both."
  }
}

variable "linux_instance_type" {
  description = "Select one approved EC2 instance type for Linux worker nodes."
  type        = string
  default     = "m6i.large"

  validation {
    condition     = length(trimspace(var.linux_instance_type)) > 0
    error_message = "A Linux EC2 instance type must be provided."
  }
}

variable "linux_ami_type" {
  description = "Select the EKS-managed Amazon Linux AMI type for Linux worker nodes."
  type        = string
  default     = "AL2023_x86_64_STANDARD"

  validation {
    condition     = contains(["AL2023_x86_64_STANDARD"], var.linux_ami_type)
    error_message = "The selected Linux AMI type is not currently approved."
  }
}
variable "linux_ami_release_version" {
  description = "Optional pinned EKS-optimized Linux AMI release version; null uses the EKS default."
  type        = string
  default     = null
  nullable    = true
}
variable "linux_min_nodes" {
  description = "Minimum number of Linux worker nodes."
  type        = number
  default     = 2
  validation {
    condition     = var.linux_min_nodes >= 1 && var.linux_min_nodes == floor(var.linux_min_nodes)
    error_message = "linux_min_nodes must be a positive whole number."
  }
}
variable "linux_desired_nodes" {
  description = "Desired number of Linux worker nodes."
  type        = number
  default     = 2
  validation {
    condition     = var.linux_desired_nodes >= var.linux_min_nodes && var.linux_desired_nodes <= var.linux_max_nodes && var.linux_desired_nodes == floor(var.linux_desired_nodes)
    error_message = "Linux desired size must be a whole number between min and max."
  }
}
variable "linux_max_nodes" {
  description = "Maximum number of Linux worker nodes."
  type        = number
  default     = 5
  validation {
    condition     = var.linux_max_nodes >= var.linux_min_nodes && var.linux_max_nodes == floor(var.linux_max_nodes)
    error_message = "linux_max_nodes must be a whole number greater than or equal to min."
  }
}
variable "linux_disk_size" {
  description = "Linux worker node root volume size in GiB."
  type        = number
  default     = 50
  validation {
    condition     = var.linux_disk_size >= 20 && var.linux_disk_size <= 1024 && var.linux_disk_size == floor(var.linux_disk_size)
    error_message = "linux_disk_size must be a whole number between 20 and 1024 GiB."
  }
}

variable "windows_instance_type" {
  description = "Select one approved EC2 instance type for Windows worker nodes."
  type        = string
  default     = "m6i.large"

  validation {
    condition     = length(trimspace(var.windows_instance_type)) > 0
    error_message = "A Windows EC2 instance type must be provided."
  }
}

variable "windows_ami_type" {
  description = "Select the EKS-managed Windows AMI type for Windows worker nodes."
  type        = string
  default     = "WINDOWS_CORE_2022_x86_64"

  validation {
    condition = contains([
      "WINDOWS_CORE_2022_x86_64",
      "WINDOWS_FULL_2022_x86_64"
    ], var.windows_ami_type)
    error_message = "Select an approved Windows Server 2022 AMI type."
  }
}
variable "windows_ami_release_version" {
  description = "Optional pinned EKS-optimized Windows AMI release version; null uses the EKS default."
  type        = string
  default     = null
  nullable    = true
}
variable "windows_min_nodes" {
  description = "Minimum number of Windows worker nodes."
  type        = number
  default     = 1
  validation {
    condition     = var.windows_min_nodes >= 1 && var.windows_min_nodes == floor(var.windows_min_nodes)
    error_message = "windows_min_nodes must be a positive whole number."
  }
}
variable "windows_desired_nodes" {
  description = "Desired number of Windows worker nodes."
  type        = number
  default     = 1
  validation {
    condition     = var.windows_desired_nodes >= var.windows_min_nodes && var.windows_desired_nodes <= var.windows_max_nodes && var.windows_desired_nodes == floor(var.windows_desired_nodes)
    error_message = "Windows desired size must be a whole number between min and max."
  }
}
variable "windows_max_nodes" {
  description = "Maximum number of Windows worker nodes."
  type        = number
  default     = 3
  validation {
    condition     = var.windows_max_nodes >= var.windows_min_nodes && var.windows_max_nodes == floor(var.windows_max_nodes)
    error_message = "windows_max_nodes must be a whole number greater than or equal to min."
  }
}
variable "windows_disk_size" {
  description = "Windows worker node root volume size in GiB."
  type        = number
  default     = 80
  validation {
    condition     = var.windows_disk_size >= 20 && var.windows_disk_size <= 1024 && var.windows_disk_size == floor(var.windows_disk_size)
    error_message = "windows_disk_size must be a whole number between 20 and 1024 GiB."
  }
}

# -----------------------------------------------------------------------------
# EKS add-ons. Core networking/DNS/proxy add-ons are always installed.
# -----------------------------------------------------------------------------
variable "vpc_cni_addon_version" {
  description = "Optional VPC CNI add-on version; null selects the EKS recommended default."
  type        = string
  default     = null
  nullable    = true
}

variable "coredns_addon_version" {
  description = "Optional CoreDNS add-on version; null selects the EKS recommended default."
  type        = string
  default     = null
  nullable    = true
}

variable "kube_proxy_addon_version" {
  description = "Optional kube-proxy add-on version; null selects the EKS recommended default."
  type        = string
  default     = null
  nullable    = true
}

variable "enable_ebs_csi" {
  description = "Install the Amazon EBS CSI managed add-on and create its IRSA role."
  type        = bool
  default     = true
}

variable "ebs_csi_addon_version" {
  description = "Optional EBS CSI add-on version; null selects the EKS recommended default."
  type        = string
  default     = null
  nullable    = true
}

variable "enable_efs_csi" {
  description = "Install the Amazon EFS CSI managed add-on and create its IRSA role."
  type        = bool
  default     = false
}

variable "efs_csi_addon_version" {
  description = "Optional EFS CSI add-on version; null selects the EKS recommended default."
  type        = string
  default     = null
  nullable    = true
}

variable "vpc_cni_enable_prefix_delegation" {
  description = "Enable VPC CNI prefix delegation."
  type        = bool
  default     = true
}

variable "vpc_cni_warm_prefix_target" {
  description = "Number of warm prefixes maintained by VPC CNI."
  type        = number
  default     = 1
  validation {
    condition     = var.vpc_cni_warm_prefix_target >= 1 && var.vpc_cni_warm_prefix_target == floor(var.vpc_cni_warm_prefix_target)
    error_message = "vpc_cni_warm_prefix_target must be a positive whole number."
  }
}

variable "tags" {
  description = "Additional organizational tags."
  type        = map(string)
  default     = {}
}
