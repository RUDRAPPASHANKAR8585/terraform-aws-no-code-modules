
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

  linux_nodes_enabled = contains(
    ["linux", "both"],
    local.normalized_node_group_type
  )

  windows_nodes_enabled = contains(
    ["windows", "both"],
    local.normalized_node_group_type
  )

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

  # VPC CNI configuration
  vpc_cni_configuration = {
    env = merge(
      {
        ENABLE_PREFIX_DELEGATION = tostring(var.vpc_cni_enable_prefix_delegation)
        WARM_PREFIX_TARGET       = tostring(var.vpc_cni_warm_prefix_target)
      },
      local.windows_nodes_enabled ? {
        ENABLE_WINDOWS_IPAM = "true"
      } : {}
    )
  }

  # Available EKS add-ons
  addons = {
    vpc_cni = {
      enabled                  = var.enable_vpc_cni
      addon_name               = "vpc-cni"
      version                  = var.vpc_cni_addon_version
      configuration_values     = jsonencode(local.vpc_cni_configuration)
      service_account_role_arn = null
    }

    coredns = {
      enabled                  = var.enable_coredns
      addon_name               = "coredns"
      version                  = var.coredns_addon_version
      configuration_values     = null
      service_account_role_arn = null
    }

    kube_proxy = {
      enabled                  = var.enable_kube_proxy
      addon_name               = "kube-proxy"
      version                  = var.kube_proxy_addon_version
      configuration_values     = null
      service_account_role_arn = null
    }

    ebs_csi = {
      enabled                  = var.enable_ebs_csi
      addon_name               = "aws-ebs-csi-driver"
      version                  = var.ebs_csi_addon_version
      configuration_values     = null
      service_account_role_arn = var.ebs_csi_role_arn
    }

    efs_csi = {
      enabled                  = var.enable_efs_csi
      addon_name               = "aws-efs-csi-driver"
      version                  = var.efs_csi_addon_version
      configuration_values     = null
      service_account_role_arn = var.efs_csi_role_arn
    }
  }

  # Only selected add-ons will be created
  selected_addons = {
    for key, addon in local.addons :
    key => addon
    if addon.enabled
  }
}
