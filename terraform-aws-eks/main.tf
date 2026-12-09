
# Terraform Enterprise No-Code Ready EKS module.
# Uses existing IAM roles and security groups supplied by the platform team.

provider "aws" {
  region = var.aws_region
}

data "aws_subnet" "selected" {
  for_each = toset(var.subnet_ids)
  id       = each.value
}

# -----------------------------------------------------------------------------
# EKS Cluster
# -----------------------------------------------------------------------------

resource "aws_eks_cluster" "this" {
  name     = var.cluster_name
  role_arn = var.cluster_role_arn
  version  = var.cluster_version

  access_config {
    authentication_mode                         = "API"
    bootstrap_cluster_creator_admin_permissions = false
  }

  deletion_protection = var.deletion_protection

  vpc_config {
    subnet_ids         = var.subnet_ids
    security_group_ids = var.cluster_security_group_ids

    endpoint_private_access = true
    endpoint_public_access  = false
    public_access_cidrs     = []
  }

  enabled_cluster_log_types = var.cluster_log_types

  tags = local.common_tags

  lifecycle {
    precondition {
      condition = alltrue([
        for subnet in values(data.aws_subnet.selected) :
        subnet.vpc_id == var.vpc_id
      ])

      error_message = "Every subnet_ids entry must belong to the supplied vpc_id."
    }

    precondition {
      condition = length(distinct([
        for subnet in values(data.aws_subnet.selected) :
        subnet.availability_zone
      ])) >= 2

      error_message = "The supplied subnet_ids must span at least two Availability Zones."
    }
  }
}

# -----------------------------------------------------------------------------
# EC2 Launch Templates for EKS Managed Node Groups
# Uses existing node security groups and encrypted root volumes.
# -----------------------------------------------------------------------------

resource "aws_launch_template" "node" {
  for_each = local.node_groups

  name = "${var.cluster_name}-${each.key}-node-lt"

  vpc_security_group_ids = var.node_security_group_ids

  update_default_version = true

  block_device_mappings {
    device_name = (
      each.key == "windows"
      ? "/dev/sda1"
      : "/dev/xvda"
    )

    ebs {
      volume_size           = each.value.disk_size
      volume_type           = "gp3"
      encrypted             = true
      delete_on_termination = true
    }
  }

  # Apply tags directly to EC2 instances launched by this template.
  tag_specifications {
    resource_type = "instance"

    tags = merge(
      local.common_tags,
      {
        Name      = "${var.cluster_name}-${each.key}"
        NodeGroup = each.key
      }
    )
  }

  # Tags applied to the launch template itself.
  tags = merge(
    local.common_tags,
    {
      Name      = "${var.cluster_name}-${each.key}-node-lt"
      NodeGroup = each.key
    }
  )
}

# -----------------------------------------------------------------------------
# EKS Managed Node Groups
# Uses the existing worker-node IAM role.
# -----------------------------------------------------------------------------

resource "aws_eks_node_group" "this" {
  for_each = local.node_groups

  cluster_name    = aws_eks_cluster.this.name
  node_group_name = each.key

  node_role_arn = var.node_role_arn

  subnet_ids = coalesce(
    each.value.subnet_ids,
    var.subnet_ids
  )

  ami_type        = each.value.ami_type
  instance_types  = [each.value.instance_type]
  capacity_type   = each.value.capacity_type
  release_version = each.value.release_version

  launch_template {
    id      = aws_launch_template.node[each.key].id
    version = tostring(aws_launch_template.node[each.key].latest_version)
  }

  scaling_config {
    min_size     = each.value.min_size
    max_size     = each.value.max_size
    desired_size = each.value.desired_size
  }

  labels = each.value.labels

  dynamic "taint" {
    for_each = each.value.taints

    content {
      key    = taint.value.key
      value  = taint.value.value
      effect = taint.value.effect
    }
  }

  update_config {
    max_unavailable = 1
  }

  tags = merge(
    local.common_tags,
    {
      Name      = "${var.cluster_name}-${each.key}"
      NodeGroup = each.key
    }
  )
}

# -----------------------------------------------------------------------------
# EKS Managed Add-ons
# One resource manages all independently selected add-ons.
# Uses existing CSI IAM roles supplied by the platform team.
# -----------------------------------------------------------------------------

resource "aws_eks_addon" "this" {
  for_each = local.selected_addons

  cluster_name = aws_eks_cluster.this.name
  addon_name   = each.value.addon_name

  addon_version = each.value.version

  configuration_values = each.value.configuration_values

  service_account_role_arn = each.value.service_account_role_arn

  lifecycle {
    precondition {
      condition = (
        each.key != "ebs_csi" ||
        var.ebs_csi_role_arn != null
      )

      error_message = "Provide an existing ebs_csi_role_arn when EBS CSI is enabled."
    }

    precondition {
      condition = (
        each.key != "efs_csi" ||
        var.efs_csi_role_arn != null
      )

      error_message = "Provide an existing efs_csi_role_arn when EFS CSI is enabled."
    }
  }

  resolve_conflicts_on_create = "OVERWRITE"
  resolve_conflicts_on_update = "OVERWRITE"

  tags = local.common_tags

  # Wait for all selected managed node groups to finish creation
  # before creating the managed add-ons.
  depends_on = [
    aws_eks_node_group.this
  ]
}
