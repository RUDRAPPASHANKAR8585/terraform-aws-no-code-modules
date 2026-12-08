
output "instance_id" {
  description = "EC2 instance ID"
  value       = aws_instance.this.id
}

output "instance_arn" {
  description = "EC2 instance ARN"
  value       = aws_instance.this.arn
}

output "instance_private_ip" {
  description = "Private IP address"
  value       = aws_instance.this.private_ip
}

output "instance_public_ip" {
  description = "Public IP address, if assigned"
  value       = aws_instance.this.public_ip
}

output "availability_zone" {
  description = "EC2 availability zone"
  value       = aws_instance.this.availability_zone
}

output "additional_ebs_volume_ids" {
  description = "Additional EBS volume IDs"
  value = {
    for key, volume in aws_ebs_volume.additional :
    key => volume.id
  }
}
