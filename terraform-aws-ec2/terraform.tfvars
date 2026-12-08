# AWS Configuration
aws_region    = "eu-west-1"
instance_name = "demo-ec2-01"

ami_id        = "ami-0447ae07d2969fb2e"
instance_type = "t3.micro"

subnet_id = "subnet-07f986de75942db84"

vpc_security_group_ids = [
  "sg-01373aeba363e5ab0"
]

# Key Pair
#key_pair_mode          = "existing"
#existing_key_pair_name = "your-existing-keypair"

# For creating a new key pair instead:
key_pair_mode     = "create"
new_key_pair_name = "demo-ec2-key"
public_key        = "ssh-rsa AAAA..."

iam_instance_profile = "arn:aws:iam::998829239076:role/poc-test"

associate_public_ip_address = false

# Root EBS
root_volume_size      = 30
root_volume_type      = "gp3"
root_volume_encrypted = true

# Existing KMS key (optional)
root_volume_kms_key_id = "arn:aws:kms:ap-southeast-2:998829239076:key/218b68d1-fa65-4bdf-a717-790d11cb3308"

# Additional EBS Volumes
additional_ebs_volumes = [
  {
    name        = "data"
    size        = 30
    type        = "gp3"
    encrypted   = true
    kms_key_arn = "arn:aws:kms:ap-southeast-2:998829239076:key/218b68d1-fa65-4bdf-a717-790d11cb3308"
  },
  {
    name        = "application"
    size        = 40
    type        = "gp3"
    encrypted   = true
    kms_key_arn = "arn:aws:kms:ap-southeast-2:998829239076:key/218b68d1-fa65-4bdf-a717-790d11cb3308"
  },
  {
    name      = "logs"
    size      = 50
    type      = "gp3"
    encrypted = false
  }
]

monitoring_enabled      = false
disable_api_termination = false

environment = "dev"
owner       = "CloudOps"
cost_center = "CC1001"

additional_tags = {
  Project = "Terraform-NoCode-POC"
}
