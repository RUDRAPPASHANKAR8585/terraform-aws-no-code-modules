
resource "aws_lb_listener" "this" {
  for_each = var.load_balancer_mode == "create" ? {
    for listener in var.listeners : listener.name => listener
  } : {}

  load_balancer_arn = aws_lb.this[0].arn

  port     = each.value.port
  protocol = each.value.protocol

  certificate_arn = each.value.certificate_arn
  ssl_policy      = each.value.ssl_policy

  default_action {
    type = "forward"

    target_group_arn = try(
      aws_lb_target_group.this[each.value.target_group_name].arn,
      null
    )
  }

  lifecycle {
    precondition {
      condition = contains(
        [for tg in var.target_groups : tg.name],
        each.value.target_group_name
      )
      error_message = "The listener target_group_name must match a target group defined in target_groups."
    }

    precondition {
      condition = (
        var.load_balancer_type == "application"
        ? contains(["HTTP", "HTTPS"], each.value.protocol)
        : contains(["TCP", "TLS", "UDP", "TCP_UDP"], each.value.protocol)
      )
      error_message = "The listener protocol must be compatible with the selected load balancer type."
    }

    precondition {
      condition = (
        contains(["HTTPS", "TLS"], each.value.protocol)
        ? try(
          each.value.certificate_arn != null &&
          trimspace(each.value.certificate_arn) != "",
          false
        )
        : each.value.certificate_arn == null
      )
      error_message = "HTTPS and TLS listeners require a certificate ARN. TCP, UDP, TCP_UDP, and HTTP listeners must not specify one."
    }

    precondition {
      condition = try(
        contains(
          (
            var.load_balancer_type == "application"
            ? ["HTTP", "HTTPS"]
            : (
              each.value.protocol == "TCP" ? ["TCP", "TCP_UDP"] :
              each.value.protocol == "TLS" ? ["TCP", "TLS"] :
              each.value.protocol == "UDP" ? ["UDP", "TCP_UDP"] :
              each.value.protocol == "TCP_UDP" ? ["TCP_UDP"] :
              []
            )
          ),
          [
            for tg in var.target_groups : tg.protocol
            if tg.name == each.value.target_group_name
          ][0]
        ),
        false
      )

      error_message = "The target group protocol is incompatible with the selected listener protocol."
    }
  }
}