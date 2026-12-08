
resource "aws_key_pair" "this" {
  count = var.key_pair_mode == "create" ? 1 : 0

  key_name   = var.new_key_pair_name
  public_key = var.public_key

  tags = local.common_tags

  lifecycle {
    precondition {
      condition = (
        var.new_key_pair_name != null &&
        trimspace(var.new_key_pair_name) != "" &&
        var.public_key != null &&
        trimspace(var.public_key) != ""
      )
      error_message = "New key pair name and public key are required."
    }
  }
}
