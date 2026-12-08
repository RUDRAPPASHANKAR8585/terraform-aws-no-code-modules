
output "load_balancer_arn" {
  description = "ARN of the selected load balancer."
  value       = local.selected_load_balancer_arn
}

output "load_balancer_dns_name" {
  description = "DNS name of the selected load balancer."
  value       = local.selected_load_balancer_dns_name
}

output "load_balancer_zone_id" {
  description = "Canonical hosted zone ID."
  value       = local.selected_load_balancer_zone_id
}



output "listener_rule_arns" {
  description = "Map of listener rule names to their ARNs."

  value = {
    for name, rule in aws_lb_listener_rule.this :
    name => rule.arn
  }
}

output "listener_rule_priorities" {
  description = "Map of listener rule names to their configured priorities."

  value = {
    for name, rule in aws_lb_listener_rule.this :
    name => rule.priority
  }
}


output "target_group_names" {
  description = "Names of created target groups."

  value = keys(aws_lb_target_group.this)
}
