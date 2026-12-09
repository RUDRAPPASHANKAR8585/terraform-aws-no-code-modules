
# -----------------------------------------------------------------------------
# EKS Cluster Outputs
# -----------------------------------------------------------------------------

output "cluster_id" {
  description = "EKS cluster ID."
  value       = aws_eks_cluster.this.id
}

output "cluster_name" {
  description = "EKS cluster name."
  value       = aws_eks_cluster.this.name
}

output "cluster_arn" {
  description = "EKS cluster ARN."
  value       = aws_eks_cluster.this.arn
}

output "cluster_endpoint" {
  description = "EKS Kubernetes API server endpoint."
  value       = aws_eks_cluster.this.endpoint
}

output "cluster_version" {
  description = "EKS Kubernetes version."
  value       = aws_eks_cluster.this.version
}

# -----------------------------------------------------------------------------
# IAM Role Outputs
# Existing roles are supplied by the requester.
# -----------------------------------------------------------------------------

output "cluster_role_arn" {
  description = "Existing IAM role ARN used by the EKS cluster."
  value       = var.cluster_role_arn
}

output "node_role_arn" {
  description = "Existing IAM role ARN used by EKS managed node groups."
  value       = var.node_role_arn
}

output "ebs_csi_role_arn" {
  description = "Existing IAM role ARN supplied for the Amazon EBS CSI driver."
  value       = var.enable_ebs_csi ? var.ebs_csi_role_arn : null
}

output "efs_csi_role_arn" {
  description = "Existing IAM role ARN supplied for the Amazon EFS CSI driver."
  value       = var.enable_efs_csi ? var.efs_csi_role_arn : null
}

# -----------------------------------------------------------------------------
# Security Group Outputs
# Existing security groups are supplied by the requester.
# -----------------------------------------------------------------------------

output "cluster_security_group_ids" {
  description = "Existing additional security group IDs supplied for the EKS cluster."
  value       = var.cluster_security_group_ids
}

output "node_security_group_ids" {
  description = "Existing security group IDs attached to EKS worker nodes."
  value       = var.node_security_group_ids
}

# -----------------------------------------------------------------------------
# OIDC Outputs
# EKS creates the cluster OIDC issuer. The IAM OIDC provider is managed externally.
# -----------------------------------------------------------------------------

output "oidc_issuer_url" {
  description = "OIDC issuer URL for the EKS cluster."
  value       = aws_eks_cluster.this.identity[0].oidc[0].issuer
}

# -----------------------------------------------------------------------------
# Managed Node Group Outputs
# -----------------------------------------------------------------------------

output "linux_node_group_arn" {
  description = "ARN of the Linux managed node group, when enabled."
  value       = try(aws_eks_node_group.this["linux"].arn, null)
}

output "windows_node_group_arn" {
  description = "ARN of the Windows managed node group, when enabled."
  value       = try(aws_eks_node_group.this["windows"].arn, null)
}

output "node_group_arns" {
  description = "ARNs of all enabled EKS managed node groups."
  value = {
    for name, node_group in aws_eks_node_group.this :
    name => node_group.arn
  }
}

# -----------------------------------------------------------------------------
# EKS Add-on Outputs
# -----------------------------------------------------------------------------

output "enabled_addons" {
  description = "Names of the EKS managed add-ons enabled by this module."
  value = {
    for key, addon in aws_eks_addon.this :
    key => addon.addon_name
  }
}

output "addon_arns" {
  description = "ARNs of the enabled EKS managed add-ons."
  value = {
    for key, addon in aws_eks_addon.this :
    key => addon.arn
  }
}
