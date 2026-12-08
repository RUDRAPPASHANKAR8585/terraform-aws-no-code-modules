
resource "aws_instance" "this" {
  ami                         = var.ami_id
  instance_type               = var.instance_type
  subnet_id                   = var.subnet_id
  vpc_security_group_ids      = var.vpc_security_group_ids
  key_name                    = local.selected_key_pair_name
  iam_instance_profile        = var.iam_instance_profile
  associate_public_ip_address = var.associate_public_ip_address

  monitoring              = var.monitoring_enabled
  disable_api_termination = var.disable_api_termination

  user_data                   = var.user_data
  user_data_replace_on_change = var.user_data_replace_on_change

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
  }


  root_block_device {
    volume_size           = var.root_volume_size
    volume_type           = var.root_volume_type
    encrypted             = var.root_volume_encrypted
    kms_key_id            = var.root_volume_encrypted ? var.root_volume_kms_key_id : null
    delete_on_termination = true
  }


  tags = local.common_tags


  lifecycle {
    precondition {
      condition = (
        var.key_pair_mode != "existing" ||
        (
          var.existing_key_pair_name != null &&
          trimspace(var.existing_key_pair_name) != ""
        )
      )
      error_message = "Provide an existing key pair name when key_pair_mode is existing."
    }

    precondition {
      condition = (
        var.key_pair_mode != "create" ||
        (
          var.new_key_pair_name != null &&
          trimspace(var.new_key_pair_name) != "" &&
          var.public_key != null &&
          trimspace(var.public_key) != ""
        )
      )
      error_message = "Provide a new key pair name and public key when key_pair_mode is create."
    }

    precondition {
      condition = (
        var.root_volume_encrypted ||
        var.root_volume_kms_key_id == null
      )
      error_message = "Do not provide a root KMS key when root volume encryption is disabled."
    }
  }
}
