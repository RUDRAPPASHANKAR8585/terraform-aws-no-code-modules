
data "aws_lb" "existing" {
  count = var.load_balancer_mode == "existing" ? 1 : 0

  name = var.existing_load_balancer_name
}
