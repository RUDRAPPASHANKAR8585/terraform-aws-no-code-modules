
# Retrieve existing subnets
data "aws_subnet" "selected" {
  for_each = (
    var.load_balancer_mode == "create"
    ? toset(var.subnet_ids)
    : toset([])
  )

  id = each.value
}

# Retrieve existing security groups
data "aws_security_group" "selected" {
  for_each = (
    var.load_balancer_mode == "create"
    ? toset(var.security_group_ids)
    : toset([])
  )

  id = each.value
}
