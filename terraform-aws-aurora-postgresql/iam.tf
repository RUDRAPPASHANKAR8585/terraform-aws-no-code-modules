
data "aws_iam_policy_document" "monitoring_assume_role" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["monitoring.rds.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "monitoring" {
  count = (
    var.aurora_postgresql_monitoring_interval > 0 &&
    var.aurora_postgresql_monitoring_role_arn == null
  ) ? 1 : 0

  name               = local.monitoring_role_name
  assume_role_policy = data.aws_iam_policy_document.monitoring_assume_role.json

  tags = local.common_tags
}

resource "aws_iam_role_policy_attachment" "monitoring" {
  count = (
    var.aurora_postgresql_monitoring_interval > 0 &&
    var.aurora_postgresql_monitoring_role_arn == null
  ) ? 1 : 0

  role       = aws_iam_role.monitoring[0].name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonRDSEnhancedMonitoringRole"
}

locals {
  effective_monitoring_role_arn = (
    var.aurora_postgresql_monitoring_role_arn != null
    ? var.aurora_postgresql_monitoring_role_arn
    : try(aws_iam_role.monitoring[0].arn, null)
  )
}
    