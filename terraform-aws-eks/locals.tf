locals {
  common_tags = merge(
    var.tags,
    {
      Name        = var.cluster_name
      Environment = title(lower(var.environment))
      ManagedBy   = "Terraform"
      Module      = "EKS"
      Project     = "EKS"
    }
  )

  normalized_node_group_type = lower(var.node_group_type)
  linux_nodes_enabled        = contains(["linux", "both"], local.normalized_node_group_type)
  windows_nodes_enabled      = contains(["windows", "both"], local.normalized_node_group_type)

  node_groups = merge(
    local.linux_nodes_enabled ? {
      linux = {
        ami_type        = var.linux_ami_type
        instance_type   = var.linux_instance_type
        release_version = var.linux_ami_release_version
        capacity_type   = "ON_DEMAND"
        min_size        = var.linux_min_nodes
        desired_size    = var.linux_desired_nodes
        max_size        = var.linux_max_nodes
        disk_size       = var.linux_disk_size
        subnet_ids      = null
        labels          = { "workload-os" = "linux" }
        taints          = []
      }
    } : {},
    local.windows_nodes_enabled ? {
      windows = {
        ami_type        = var.windows_ami_type
        instance_type   = var.windows_instance_type
        release_version = var.windows_ami_release_version
        capacity_type   = "ON_DEMAND"
        min_size        = var.windows_min_nodes
        desired_size    = var.windows_desired_nodes
        max_size        = var.windows_max_nodes
        disk_size       = var.windows_disk_size
        subnet_ids      = null
        labels          = { "workload-os" = "windows" }
        taints          = []
      }
    } : {}
  )

  addons = merge(
    {
      vpc_cni    = { version = var.vpc_cni_addon_version, configuration_values = null, service_account_role_arn = null }
      coredns    = { version = var.coredns_addon_version, configuration_values = null, service_account_role_arn = null }
      kube_proxy = { version = var.kube_proxy_addon_version, configuration_values = null, service_account_role_arn = null }
    },
    var.enable_ebs_csi ? { ebs_csi = { version = var.ebs_csi_addon_version, configuration_values = null, service_account_role_arn = null } } : {},
    var.enable_efs_csi ? { efs_csi = { version = var.efs_csi_addon_version, configuration_values = null, service_account_role_arn = null } } : {}
  )

  # Windows worker nodes require Windows IPAM configuration in VPC CNI.
  effective_enable_windows_ipam = local.windows_nodes_enabled

  # Add-ons required before worker nodes are created.
  bootstrap_addons = {
    for name, addon in local.addons :
    name => addon
    if contains(["vpc_cni", "kube_proxy"], name)
  }

  # Add-ons that should be installed after worker nodes are available.
  workload_addons = {
    for name, addon in local.addons :
    name => addon
    if contains(["coredns", "ebs_csi", "efs_csi"], name)
  }


  addon_names = {
    vpc_cni    = "vpc-cni"
    coredns    = "coredns"
    kube_proxy = "kube-proxy"
    ebs_csi    = "aws-ebs-csi-driver"
    efs_csi    = "aws-efs-csi-driver"
  }
}
