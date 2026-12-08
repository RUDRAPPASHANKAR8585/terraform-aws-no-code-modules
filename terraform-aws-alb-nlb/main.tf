
resource "aws_lb" "this" {
  count = var.load_balancer_mode == "create" ? 1 : 0

  name               = var.load_balancer_name
  load_balancer_type = var.load_balancer_type
  internal           = var.internal

  subnets         = var.subnet_ids
  security_groups = var.security_group_ids

  ip_address_type = var.ip_address_type

  enable_deletion_protection = var.enable_deletion_protection

  enable_cross_zone_load_balancing = (
    var.enable_cross_zone_load_balancing
  )

  dynamic "access_logs" {
    for_each = var.enable_access_logs ? [1] : []

    content {
      bucket  = var.access_logs_bucket
      prefix  = var.access_logs_prefix
      enabled = true
    }
  }

  tags = local.common_tags

  lifecycle {

    # Validate minimum subnet requirements
    precondition {
      condition = (
        length(var.subnet_ids) >=
        (var.load_balancer_type == "application" ? 2 : 1)
      )

      error_message = "ALB requires at least two subnet IDs. NLB requires at least one."
    }

    # Require existing security groups for both ALB and NLB
    precondition {
      condition = (
        length(var.security_group_ids) > 0
      )

      error_message = "At least one existing security group is required when creating a load balancer."
    }

    # Validate access logging configuration

    # Access logging requires an existing S3 bucket.
    precondition {
      condition = (
        !var.enable_access_logs ||
        (
          var.access_logs_bucket != null &&
          trimspace(var.access_logs_bucket) != ""
        )
      )

      error_message = "An existing S3 bucket name is required when access logging is enabled."
    }

    # The S3 bucket must be in the same region as the load balancer.
    precondition {
      condition = (
        !var.enable_access_logs
        ? true
        : (
          length(data.aws_s3_bucket.access_logs) == 1
          ? data.aws_s3_bucket.access_logs[0].region == data.aws_region.current.region
          : false
        )
      )

      error_message = "The access logs S3 bucket must exist in the same AWS region as the load balancer."
    }

    # NLB access logging requires at least one TLS listener.
    precondition {
      condition = (
        !var.enable_access_logs ||
        var.load_balancer_type != "network" ||
        anytrue([
          for listener in var.listeners :
          listener.protocol == "TLS"
        ])
      )

      error_message = "NLB access logging requires at least one TLS listener. Disable access logging for TCP/UDP-only NLBs."
    }


    # Validate that all subnets belong to the same VPC
    precondition {
      condition = (
        length(local.selected_subnet_vpc_ids) == 1
      )

      error_message = "All selected subnets must belong to the same VPC."
    }

    # Validate that security groups belong to the same VPC
    precondition {
      condition = (
        local.selected_security_group_vpc_ids ==
        local.selected_subnet_vpc_ids
      )

      error_message = "All selected security groups must belong to the same VPC as the load balancer subnets."
    }

  }
}
