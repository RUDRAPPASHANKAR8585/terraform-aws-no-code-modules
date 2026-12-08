
locals {
  # --------------------------------------------------
  # Common tags
  # --------------------------------------------------

  common_tags = merge(
    var.additional_tags,
    {
      Name      = var.load_balancer_name
      ManagedBy = "Terraform Enterprise"
    }
  )

  # --------------------------------------------------
  # Selected subnet and security group VPC IDs
  # --------------------------------------------------

  selected_subnet_vpc_ids = toset([
    for subnet in data.aws_subnet.selected :
    subnet.vpc_id
  ])

  selected_security_group_vpc_ids = toset([
    for sg in data.aws_security_group.selected :
    sg.vpc_id
  ])

  # --------------------------------------------------
  # Selected load balancer details
  # --------------------------------------------------

  selected_load_balancer_arn = (
    var.load_balancer_mode == "create"
    ? aws_lb.this[0].arn
    : data.aws_lb.existing[0].arn
  )

  selected_load_balancer_dns_name = (
    var.load_balancer_mode == "create"
    ? aws_lb.this[0].dns_name
    : data.aws_lb.existing[0].dns_name
  )

  selected_load_balancer_zone_id = (
    var.load_balancer_mode == "create"
    ? aws_lb.this[0].zone_id
    : data.aws_lb.existing[0].zone_id
  )

  # --------------------------------------------------
  # Target group attachments
  # --------------------------------------------------

  target_group_attachments = {
    for item in flatten([
      for tg in var.target_groups : [
        for index, target in tg.targets : {
          target_group_name = tg.name
          target_id         = target.target_id
          port              = target.port
          availability_zone = target.availability_zone
          key               = "${tg.name}-${index}"
        }
      ]
    ]) : item.key => item
    if var.load_balancer_mode == "create"
  }
}
