
resource "aws_ebs_volume" "additional" {
  for_each = local.additional_ebs_volumes

  availability_zone = data.aws_subnet.selected.availability_zone

  size      = each.value.size
  type      = each.value.type
  encrypted = each.value.encrypted

  kms_key_id = (
    each.value.encrypted
    ? each.value.kms_key_arn
    : null
  )

  tags = merge(
    local.common_tags,
    {
      Name = "${var.instance_name}-${each.value.name}"
    }
  )
}

resource "aws_volume_attachment" "additional" {
  for_each = local.additional_ebs_volumes

  device_name = each.value.device_name
  volume_id   = aws_ebs_volume.additional[each.key].id
  instance_id = aws_instance.this.id
}
