
resource "aws_lb_target_group" "this" {
  for_each = (
    var.load_balancer_mode == "create"
    ? {
      for tg in var.target_groups : tg.name => tg
    }
    : {}
  )

  name        = each.value.name
  port        = each.value.port
  protocol    = each.value.protocol
  target_type = each.value.target_type

  vpc_id = (
    each.value.target_type == "lambda"
    ? null
    : one(local.selected_subnet_vpc_ids)
  )

  dynamic "health_check" {
    for_each = [each.value.health_check]

    content {
      enabled = health_check.value.enabled

      protocol = coalesce(
        health_check.value.protocol,
        contains(["HTTP", "HTTPS"], each.value.protocol)
        ? each.value.protocol
        : "TCP"
      )

      port                = health_check.value.port
      path                = health_check.value.path
      matcher             = health_check.value.matcher
      interval            = health_check.value.interval
      timeout             = health_check.value.timeout
      healthy_threshold   = health_check.value.healthy_threshold
      unhealthy_threshold = health_check.value.unhealthy_threshold
    }
  }

  tags = merge(
    local.common_tags,
    {
      Name = each.value.name
    }
  )

  lifecycle {
    precondition {
      condition = (
        each.value.target_type != "lambda" ||
        each.value.health_check.enabled == false
      )

      error_message = "Health checks must be disabled for Lambda target groups."
    }

    precondition {
      condition = (
        each.value.target_type != "ip" ||
        each.value.protocol != "UDP" ||
        true
      )

      error_message = "Invalid target group configuration."
    }
  }
}

# Register targets only when users provide target IDs.
resource "aws_lb_target_group_attachment" "this" {
  for_each = local.target_group_attachments

  target_group_arn = aws_lb_target_group.this[each.value.target_group_name].arn

  target_id = each.value.target_id
  port      = each.value.port

  availability_zone = each.value.availability_zone
}
