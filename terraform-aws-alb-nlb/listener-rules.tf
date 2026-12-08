
resource "aws_lb_listener_rule" "this" {
  for_each = (
    var.load_balancer_mode == "create" &&
    var.load_balancer_type == "application"
    ) ? {
    for rule in var.listener_rules : rule.name => rule
  } : {}

  listener_arn = try(
    aws_lb_listener.this[each.value.listener_name].arn,
    null
  )

  priority = each.value.priority

  # Host-based routing
  dynamic "condition" {
    for_each = length(each.value.host_headers) > 0 ? [each.value.host_headers] : []

    content {
      host_header {
        values = condition.value
      }
    }
  }

  # Path-based routing
  dynamic "condition" {
    for_each = length(each.value.path_patterns) > 0 ? [each.value.path_patterns] : []

    content {
      path_pattern {
        values = condition.value
      }
    }
  }

  dynamic "action" {
    for_each = [each.value.action]

    content {
      type = action.value.type

      # Forward action
      dynamic "forward" {
        for_each = action.value.type == "forward" ? [action.value] : []

        content {
          dynamic "target_group" {
            for_each = forward.value.target_groups

            content {
              arn = try(
                aws_lb_target_group.this[target_group.value.name].arn,
                null
              )

              weight = target_group.value.weight
            }
          }
        }
      }

      # Redirect action
      dynamic "redirect" {
        for_each = (
          action.value.type == "redirect" &&
          action.value.redirect != null
        ) ? [action.value.redirect] : []

        content {
          protocol    = redirect.value.protocol
          port        = redirect.value.port
          host        = redirect.value.host
          path        = redirect.value.path
          query       = redirect.value.query
          status_code = redirect.value.status_code
        }
      }

      # Fixed response action
      dynamic "fixed_response" {
        for_each = (
          action.value.type == "fixed-response" &&
          action.value.fixed_response != null
        ) ? [action.value.fixed_response] : []

        content {
          content_type = fixed_response.value.content_type
          message_body = fixed_response.value.message_body
          status_code  = fixed_response.value.status_code
        }
      }
    }
  }

  lifecycle {
    precondition {
      condition = contains(
        [for listener in var.listeners : listener.name],
        each.value.listener_name
      )

      error_message = "The listener_name must match a listener defined in the listeners variable."
    }

    precondition {
      condition = try(
        contains(
          ["HTTP", "HTTPS"],
          [
            for listener in var.listeners : listener.protocol
            if listener.name == each.value.listener_name
          ][0]
        ),
        false
      )

      error_message = "Listener rules can only be associated with HTTP or HTTPS ALB listeners."
    }

    precondition {
      condition = (
        each.value.action.type != "forward" ||
        alltrue([
          for tg in each.value.action.target_groups :
          contains(
            [for target_group in var.target_groups : target_group.name],
            tg.name
          )
        ])
      )

      error_message = "Every target group in a forward action must exist in the target_groups variable."
    }

    precondition {
      condition = (
        each.value.action.type != "redirect" ||
        try(
          each.value.action.redirect != null &&
          contains(
            ["HTTP_301", "HTTP_302"],
            each.value.action.redirect.status_code
          ),
          false
        )
      )

      error_message = "Redirect actions require valid redirect configuration."
    }

    precondition {
      condition = (
        each.value.action.type != "fixed-response" ||
        each.value.action.fixed_response != null
      )

      error_message = "Fixed-response actions require fixed_response configuration."
    }
  }
}
