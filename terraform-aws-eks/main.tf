# Terraform Enterprise No-Code Ready EKS module.
# All managed resources are declared in this root module directory.

provider "aws" {
  region = var.aws_region
}

provider "tls" {}

data "aws_subnet" "selected" {
  for_each = toset(var.subnet_ids)
  id       = each.value
}

data "aws_partition" "current" {}

resource "aws_eks_cluster" "this" {
  name     = var.cluster_name
  role_arn = aws_iam_role.cluster.arn
  version  = var.cluster_version

  access_config {
    authentication_mode = "API"

    bootstrap_cluster_creator_admin_permissions = (
      false
    )
  }

  deletion_protection = var.deletion_protection

  vpc_config {
    subnet_ids         = var.subnet_ids
    security_group_ids = [aws_security_group.cluster.id]

    endpoint_private_access = true
    endpoint_public_access  = false
    public_access_cidrs     = []
  }

  enabled_cluster_log_types = var.cluster_log_types

  tags = local.common_tags

  lifecycle {
    precondition {
      condition = alltrue([
        for subnet in values(data.aws_subnet.selected) : subnet.vpc_id == var.vpc_id
      ])
      error_message = "Every subnet_ids entry must belong to the supplied vpc_id."
    }
    precondition {
      condition = length(distinct([
        for subnet in values(data.aws_subnet.selected) : subnet.availability_zone
      ])) >= 2
      error_message = "The supplied subnet_ids must span at least two Availability Zones."
    }
  }

  depends_on = [
    aws_iam_role_policy_attachment.cluster
  ]
}
data "aws_iam_policy_document" "cluster_assume_role" {
  statement {
    effect = "Allow"

    principals {
      type        = "Service"
      identifiers = ["eks.amazonaws.com"]
    }

    actions = [
      "sts:AssumeRole",
      "sts:TagSession"
    ]
  }
}

resource "aws_iam_role" "cluster" {
  name = "${var.cluster_name}-cluster-role"

  assume_role_policy = data.aws_iam_policy_document.cluster_assume_role.json

  tags = local.common_tags
}

resource "aws_iam_role_policy_attachment" "cluster" {
  role       = aws_iam_role.cluster.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKSClusterPolicy"
}

data "aws_iam_policy_document" "node_assume_role" {
  statement {
    effect = "Allow"

    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }

    actions = [
      "sts:AssumeRole",
      "sts:TagSession"
    ]
  }
}

resource "aws_iam_role" "node" {
  name = "${var.cluster_name}-node-role"

  assume_role_policy = data.aws_iam_policy_document.node_assume_role.json

  tags = local.common_tags
}

resource "aws_iam_role_policy_attachment" "node_worker" {
  role       = aws_iam_role.node.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKSWorkerNodePolicy"
}

resource "aws_iam_role_policy_attachment" "node_ecr" {
  role       = aws_iam_role.node.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryPullOnly"
}

resource "aws_iam_role_policy_attachment" "node_cni" {
  role       = aws_iam_role.node.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKS_CNI_Policy"
}

resource "aws_iam_role_policy_attachment" "cluster_vpc_resource_controller" {
  count = local.windows_nodes_enabled ? 1 : 0

  role       = aws_iam_role.cluster.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKSVPCResourceController"
}

data "tls_certificate" "oidc" {
  count = (contains(keys(local.addons), "ebs_csi") || contains(keys(local.addons), "efs_csi")) ? 1 : 0

  url = aws_eks_cluster.this.identity[0].oidc[0].issuer
}

resource "aws_iam_openid_connect_provider" "this" {
  count = (contains(keys(local.addons), "ebs_csi") || contains(keys(local.addons), "efs_csi")) ? 1 : 0

  url = aws_eks_cluster.this.identity[0].oidc[0].issuer

  client_id_list = [
    "sts.amazonaws.com"
  ]

  thumbprint_list = [
    data.tls_certificate.oidc[0].certificates[0].sha1_fingerprint
  ]

  tags = local.common_tags
}

data "aws_iam_policy_document" "ebs_csi_assume_role" {
  count = contains(keys(local.addons), "ebs_csi") ? 1 : 0

  statement {
    effect = "Allow"

    principals {
      type = "Federated"
      identifiers = [
        aws_iam_openid_connect_provider.this[0].arn
      ]
    }

    actions = [
      "sts:AssumeRoleWithWebIdentity"
    ]

    condition {
      test = "StringEquals"
      variable = "${replace(
        aws_eks_cluster.this.identity[0].oidc[0].issuer,
        "https://",
        ""
      )}:aud"

      values = [
        "sts.amazonaws.com"
      ]
    }

    condition {
      test = "StringEquals"
      variable = "${replace(
        aws_eks_cluster.this.identity[0].oidc[0].issuer,
        "https://",
        ""
      )}:sub"

      values = [
        "system:serviceaccount:kube-system:ebs-csi-controller-sa"
      ]
    }
  }
}

resource "aws_iam_role" "ebs_csi" {
  count = contains(keys(local.addons), "ebs_csi") ? 1 : 0

  name = "${var.cluster_name}-ebs-csi-role"

  assume_role_policy = data.aws_iam_policy_document.ebs_csi_assume_role[0].json

  tags = local.common_tags
}

resource "aws_iam_role_policy_attachment" "ebs_csi" {
  count = contains(keys(local.addons), "ebs_csi") ? 1 : 0

  role = aws_iam_role.ebs_csi[0].name

  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonEBSCSIDriverPolicy"
}

data "aws_iam_policy_document" "efs_csi_assume_role" {
  count = contains(keys(local.addons), "efs_csi") ? 1 : 0

  statement {
    effect = "Allow"

    principals {
      type = "Federated"
      identifiers = [
        aws_iam_openid_connect_provider.this[0].arn
      ]
    }

    actions = [
      "sts:AssumeRoleWithWebIdentity"
    ]

    condition {
      test     = "StringEquals"
      variable = "${replace(aws_iam_openid_connect_provider.this[0].url, "https://", "")}:aud"
      values   = ["sts.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "${replace(aws_iam_openid_connect_provider.this[0].url, "https://", "")}:sub"
      values = [
        "system:serviceaccount:kube-system:efs-csi-controller-sa"
      ]
    }
  }
}

resource "aws_iam_role" "efs_csi" {
  count = contains(keys(local.addons), "efs_csi") ? 1 : 0

  name = "${var.cluster_name}-efs-csi-role"

  assume_role_policy = data.aws_iam_policy_document.efs_csi_assume_role[0].json

  tags = local.common_tags
}

resource "aws_iam_role_policy_attachment" "efs_csi" {
  count = contains(keys(local.addons), "efs_csi") ? 1 : 0

  role = aws_iam_role.efs_csi[0].name

  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonEFSCSIDriverPolicy"
}
resource "aws_security_group" "cluster" {
  name        = "${var.cluster_name}-cluster-sg"
  description = "Security group for EKS cluster ${var.cluster_name}"
  vpc_id      = var.vpc_id

  tags = merge(
    local.common_tags,
    {
      Name = "${var.cluster_name}-cluster-sg"
    }
  )
}

resource "aws_vpc_security_group_ingress_rule" "cluster_from_node" {
  security_group_id = aws_security_group.cluster.id

  referenced_security_group_id = aws_security_group.node.id
  ip_protocol                  = "tcp"
  from_port                    = 443
  to_port                      = 443

  description = "Allow worker nodes to communicate with the private EKS Kubernetes API"
}

resource "aws_security_group" "node" {
  name        = "${var.cluster_name}-node-sg"
  description = "Security group for EKS worker nodes ${var.cluster_name}"
  vpc_id      = var.vpc_id

  tags = merge(
    local.common_tags,
    {
      Name = "${var.cluster_name}-node-sg"
    }
  )
}

resource "aws_vpc_security_group_egress_rule" "node_all" {
  security_group_id = aws_security_group.node.id

  cidr_ipv4   = "0.0.0.0/0"
  ip_protocol = "-1"

  description = "Allow outbound traffic from EKS worker nodes"
}

resource "aws_vpc_security_group_ingress_rule" "node_from_cluster" {
  security_group_id = aws_security_group.node.id

  referenced_security_group_id = aws_security_group.cluster.id
  ip_protocol                  = "tcp"
  from_port                    = 10250
  to_port                      = 10250

  description = "Allow the EKS control plane to reach the kubelet on worker nodes"
}

resource "aws_vpc_security_group_ingress_rule" "node_self" {
  security_group_id = aws_security_group.node.id

  referenced_security_group_id = aws_security_group.node.id
  ip_protocol                  = "-1"

  description = "Allow required node-to-node communication within the worker node security group"
}


# -----------------------------------------------------------------------------
# EC2 Launch Templates for EKS managed node groups
# Attaches the custom node security group and configures root volume sizing.
# -----------------------------------------------------------------------------

resource "aws_launch_template" "node" {
  for_each = local.node_groups

  name = "${var.cluster_name}-${each.key}-node-lt"

  vpc_security_group_ids = [
    aws_security_group.node.id
  ]

  update_default_version = true

  # EKS AL2023 Linux AMIs use /dev/xvda.
  # EKS Windows Server 2022 AMIs use /dev/sda1.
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

  tags = merge(
    local.common_tags,
    {
      Name      = "${var.cluster_name}-${each.key}-node-lt"
      NodeGroup = each.key
    }
  )
}



resource "aws_eks_node_group" "this" {
  for_each = local.node_groups

  cluster_name    = aws_eks_cluster.this.name
  node_group_name = each.key

  node_role_arn = aws_iam_role.node.arn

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

  depends_on = [
    aws_iam_role_policy_attachment.node_worker,
    aws_iam_role_policy_attachment.node_ecr,
    aws_iam_role_policy_attachment.node_cni,
    aws_eks_addon.bootstrap
  ]
}

resource "aws_autoscaling_group_tag" "node_instance_name" {
  for_each = aws_eks_node_group.this

  autoscaling_group_name = each.value.resources[0].autoscaling_groups[0].name

  tag {
    key                 = "Name"
    value               = "${var.cluster_name}-${each.key}"
    propagate_at_launch = true
  }
}


resource "aws_eks_addon" "bootstrap" {
  for_each = local.bootstrap_addons

  cluster_name = aws_eks_cluster.this.name
  addon_name   = local.addon_names[each.key]

  addon_version = each.value.version

  configuration_values = (
    each.key == "vpc_cni"
    ? jsonencode({
        enableWindowsIpam = tostring(
          local.windows_nodes_enabled && local.effective_enable_windows_ipam
        )

        env = {
          ENABLE_PREFIX_DELEGATION = tostring(
            var.vpc_cni_enable_prefix_delegation
          )

          WARM_PREFIX_TARGET = tostring(
            var.vpc_cni_warm_prefix_target
          )
        }
      })
    : each.value.configuration_values
  )

  resolve_conflicts_on_create = "OVERWRITE"
  resolve_conflicts_on_update = "OVERWRITE"

  tags = local.common_tags

  depends_on = [
    aws_eks_cluster.this
  ]
}


resource "aws_eks_addon" "workload" {
  for_each = local.workload_addons

  cluster_name = aws_eks_cluster.this.name
  addon_name   = local.addon_names[each.key]

  addon_version = each.value.version

  configuration_values = each.value.configuration_values

  service_account_role_arn = (
    each.key == "ebs_csi" && each.value.service_account_role_arn == null
    ? aws_iam_role.ebs_csi[0].arn
    : each.key == "efs_csi" && each.value.service_account_role_arn == null
    ? aws_iam_role.efs_csi[0].arn
    : each.value.service_account_role_arn
  )

  resolve_conflicts_on_create = "OVERWRITE"
  resolve_conflicts_on_update = "OVERWRITE"

  tags = local.common_tags

  depends_on = [
    aws_eks_node_group.this,
    aws_iam_role_policy_attachment.ebs_csi,
    aws_iam_role_policy_attachment.efs_csi
  ]
}


moved {
  from = aws_eks_addon.this["vpc_cni"]
  to   = aws_eks_addon.bootstrap["vpc_cni"]
}

moved {
  from = aws_eks_addon.this["kube_proxy"]
  to   = aws_eks_addon.bootstrap["kube_proxy"]
}

moved {
  from = aws_eks_addon.this["coredns"]
  to   = aws_eks_addon.workload["coredns"]
}

moved {
  from = aws_eks_addon.this["ebs_csi"]
  to   = aws_eks_addon.workload["ebs_csi"]
}

moved {
  from = aws_eks_addon.this["efs_csi"]
  to   = aws_eks_addon.workload["efs_csi"]
}
