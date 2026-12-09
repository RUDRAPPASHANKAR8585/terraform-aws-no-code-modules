
# -----------------------------------------------------------------------------
# General Configuration
# -----------------------------------------------------------------------------

cluster_name = "terraform-nocode-dev"
environment  = "dev"
aws_region   = "ap-southeast-2"

# -----------------------------------------------------------------------------
# Existing VPC and Subnets
# -----------------------------------------------------------------------------

vpc_id = "vpc-09ac464da2befea20"

subnet_ids = [
  "subnet-07f986de75942db84",
  "subnet-02c1c594f9dd6e05e"
]

# -----------------------------------------------------------------------------
# Existing IAM Roles
# These roles must already exist in AWS.
# -----------------------------------------------------------------------------

cluster_role_arn = "arn:aws:iam::998829239076:role/eks-nocode-dev-cluster-role"

node_role_arn = "arn:aws:iam::998829239076:role/eks-nocode-dev-node-role"

ebs_csi_role_arn = null

#ebs_csi_role_arn = "arn:aws:iam::998829239076:role/eks-nocode-dev-ebs-csi-role"

# Not required because EFS CSI is disabled.
efs_csi_role_arn = null

# -----------------------------------------------------------------------------
# Existing Security Groups
# -----------------------------------------------------------------------------

cluster_security_group_ids = [
  "sg-0964399f84b7449a2"
]

node_security_group_ids = [
  "sg-07db141881f4610bc"
]

# -----------------------------------------------------------------------------
# EKS Cluster Configuration
# -----------------------------------------------------------------------------

cluster_version     = "1.36"
deletion_protection = true

cluster_log_types = [
  "api",
  "audit",
  "authenticator",
  "controllerManager",
  "scheduler"
]

# -----------------------------------------------------------------------------
# Node Group Configuration
# -----------------------------------------------------------------------------

node_group_type = "linux"

# Linux Node Group
linux_ami_type      = "AL2023_x86_64_STANDARD"
linux_instance_type = "t3.medium"
linux_min_nodes     = 2
linux_desired_nodes = 2
linux_max_nodes     = 5
linux_disk_size     = 50

# Windows configuration is not required for Linux-only deployment.
# Uncomment and configure these when node_group_type = "windows" or "both".

# windows_ami_type        = "WINDOWS_CORE_2022_x86_64"
# windows_instance_type   = "m6i.large"
# windows_min_nodes       = 1
# windows_desired_nodes   = 1
# windows_max_nodes       = 3
# windows_disk_size       = 80

# -----------------------------------------------------------------------------
# EKS Managed Add-ons
# -----------------------------------------------------------------------------

enable_vpc_cni    = true
enable_coredns    = false
enable_kube_proxy = true
enable_ebs_csi    = false
enable_efs_csi    = false

# null means use the EKS recommended version.
vpc_cni_addon_version    = null
coredns_addon_version    = null
kube_proxy_addon_version = null
ebs_csi_addon_version    = null
efs_csi_addon_version    = null

# VPC CNI Configuration
vpc_cni_enable_prefix_delegation = true
vpc_cni_warm_prefix_target       = 1

# -----------------------------------------------------------------------------
# Additional Tags
# -----------------------------------------------------------------------------

tags = {
  Application = "EKS"
  Environment = "dev"
  Owner       = "CloudOps"
}
