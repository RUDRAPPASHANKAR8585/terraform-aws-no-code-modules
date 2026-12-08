
locals {
  common_tags = merge(
    var.additional_tags,
    {
      Name        = var.instance_name
      Environment = lower(var.environment)
      Owner       = var.owner
      CostCenter  = var.cost_center
      ManagedBy   = "Terraform Enterprise"
    }
  )

  # Select the key pair based on user selection
  selected_key_pair_name = (
    var.key_pair_mode == "create"
    ? aws_key_pair.this[0].key_name
    : var.existing_key_pair_name
  )

  # Automatically assign EBS device names
  ebs_device_names = [
    "/dev/sdf",
    "/dev/sdg",
    "/dev/sdh",
    "/dev/sdi",
    "/dev/sdj",
    "/dev/sdk",
    "/dev/sdl",
    "/dev/sdm",
    "/dev/sdn",
    "/dev/sdo",
    "/dev/sdp"
  ]

  # Convert user volume list into a map for for_each
  additional_ebs_volumes = {
    for index, volume in var.additional_ebs_volumes :
    volume.name => merge(volume, {
      device_name = local.ebs_device_names[index]
    })
  }
}
