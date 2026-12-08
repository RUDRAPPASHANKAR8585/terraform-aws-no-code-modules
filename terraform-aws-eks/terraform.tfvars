/*
cluster_name = "eks-nocode-dev"
environment  = "dev"
aws_region   = "ap-southeast-2"

vpc_id = "vpc-09ac464da2befea20"
subnet_ids = [
  "subnet-07f986de75942db84",
  "subnet-02c1c594f9dd6e05e"
]

cluster_version = "1.36"
node_group_type = "both"

linux_ami_type      = "AL2023_x86_64_STANDARD"
linux_instance_type = "m6i.large"
linux_min_nodes     = 2
linux_desired_nodes = 2
linux_max_nodes     = 5
linux_disk_size     = 50

windows_ami_type      = "WINDOWS_CORE_2022_x86_64"
windows_instance_type = "m6i.large"
windows_min_nodes     = 1
windows_desired_nodes = 1
windows_max_nodes     = 3
windows_disk_size     = 80

# Optional add-ons in this version are controlled separately.
enable_ebs_csi = true
enable_efs_csi = false

*/



cluster_name = "eks-nocode-dev"
environment  = "dev"
aws_region   = "ap-southeast-2"

vpc_id = "vpc-09ac464da2befea20"
subnet_ids = [
  "subnet-07f986de75942db84",
  "subnet-02c1c594f9dd6e05e"
]

cluster_version = "1.36"
node_group_type = "linux"

linux_ami_type      = "AL2023_x86_64_STANDARD"
linux_instance_type = "t3.micro"
linux_min_nodes     = 2
linux_desired_nodes = 2
linux_max_nodes     = 5
linux_disk_size     = 50

/*
windows_ami_type      = "WINDOWS_CORE_2022_x86_64"
windows_instance_type = "m6i.large"
windows_min_nodes     = 1
windows_desired_nodes = 1
windows_max_nodes     = 3
windows_disk_size     = 80
*/

# Optional add-ons in this version are controlled separately.
enable_ebs_csi = true
enable_efs_csi = false
