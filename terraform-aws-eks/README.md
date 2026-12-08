# Terraform AWS EKS No-Code Module

A Terraform Enterprise (TFE) private-registry module for self-service provisioning of **one Amazon EKS cluster per workspace**. A requester can create Linux nodes, Windows nodes, or both managed node groups in the same cluster.

This module creates EKS and its supporting IAM, security-group, node-group, launch-template, OIDC, and managed add-on resources. It uses an existing VPC and existing subnets; it does not create VPC networking.



## 1. What this module creates

- One Amazon EKS cluster.
- One cluster IAM role and one worker-node IAM role.
- One custom cluster security group and one custom node security group.
- Linux and/or Windows EKS managed node groups, based on `node_group_type`.
- One EC2 launch template for each selected node group.
- Encrypted `gp3` root EBS volumes for worker nodes.
- An IAM OIDC provider for the cluster.
- EKS managed add-ons:
  - VPC CNI (always enabled)
  - CoreDNS (always enabled)
  - kube-proxy (always enabled)
  - Amazon EBS CSI (optional)
  - Amazon EFS CSI (optional)
- IRSA roles and policy attachments for the EBS CSI and EFS CSI add-ons when enabled.
- CloudWatch control-plane logging for the selected log types.

## 2. Security design

Security is a primary design requirement for this module.

### Kubernetes API endpoint

- Private endpoint: enabled.
- Public endpoint: disabled.
- Public API CIDR allow-list: empty because the public endpoint is disabled.
- Authentication mode: `API`.
- `bootstrap_cluster_creator_admin_permissions`: `false`.
- The module does **not** create `aws_eks_access_entry` resources.
- The module does **not** create `aws_eks_access_policy_association` resources.
- The module does **not** grant Kubernetes administrator access to the Terraform execution identity or to requester-supplied IAM roles.

The platform/customer team must separately configure EKS access entries, EKS access policies, and/or Kubernetes RBAC after provisioning, according to the organization's access-control process.

A private endpoint also requires network connectivity. Administrators and automation must connect from an approved network with routing to the VPC, such as an enterprise VPN, Direct Connect, or an approved management network. Network reachability alone does not grant Kubernetes authorization; IAM authentication and EKS/Kubernetes authorization are separate controls.

### Custom security groups

The module creates two custom security groups in the supplied VPC:

| Security group | Attached to | Purpose |
|---|---|---|
| Cluster SG | EKS control-plane network interfaces | Controls traffic to/from the control plane |
| Node SG | Linux and Windows worker-node ENIs through launch templates | Controls traffic to/from worker nodes |

The security groups do not receive public IP addresses. The module does not add inbound rules from `0.0.0.0/0` or `::/0`.

The intended minimum control-plane/node flows are:

| Direction | Source | Destination | Protocol / port | Purpose |
|---|---|---|---|---|
| Inbound to Cluster SG | Node SG | Cluster SG | TCP 443 | Nodes/kubelets communicate with the Kubernetes API |
| Inbound to Node SG | Cluster SG | Node SG | TCP 10250 | Control plane communicates with kubelet |
| Inbound to Node SG | Node SG itself | Node SG | All protocols/ports | Node-to-node and pod networking |

Node-to-node traffic is restricted to resources associated with the node security group. It is not an internet-wide ingress rule.

The node security group allows all outbound traffic (`0.0.0.0/0`) as configured in the module. This is intentional in the current design and supports access to required AWS APIs, image registries, S3, package repositories, and other destinations subject to the VPC's routing and network controls.

The cluster security group must also have the control-plane egress required for node communication and any admission webhooks/OIDC endpoints used by the cluster. Review the Terraform security-group rules and validate required webhook ports in the target environment before production use.

**Management access:** This module does not currently add an inbound rule for a VPN, bastion, or management security group. When the platform team is ready to provide management connectivity, add an approved source security group and allow TCP 443 to the cluster security group. Do not solve this by opening the API to `0.0.0.0/0`.

Security groups are stateful. Return traffic for an allowed connection is automatically permitted.

### IAM and workload identity

- The EKS cluster and worker nodes use separate IAM roles.
- The module creates an OIDC provider.
- EBS CSI and EFS CSI IRSA trust policies are scoped to their expected Kubernetes service accounts in `kube-system`.
- EBS CSI and EFS CSI roles are created only when their respective add-ons are enabled.
- No Kubernetes user or administrator access entries are created by this module.

The Terraform execution role still needs AWS permissions to provision the resources. That AWS provisioning permission is separate from Kubernetes cluster access.

### Storage and logging

- Worker root volumes use encrypted `gp3` EBS volumes.
- EKS control-plane logging defaults to `api`, `audit`, `authenticator`, `controllerManager`, and `scheduler`.
- EKS deletion protection is enabled by default.

---

## 3. Prerequisites

Before provisioning, confirm:

1. The target AWS account and region are approved for EKS.
2. The VPC already exists in the selected region.
3. At least two unique subnet IDs are supplied, in the same VPC and across at least two Availability Zones.
4. The supplied subnets are private worker/control-plane subnets with sufficient available IP addresses.
5. Route tables, NAT/centralized egress, VPC endpoints, DNS, and network ACLs allow the required EKS, EC2, ECR, S3, and add-on traffic.
6. The platform team has approved the Kubernetes version, AMI type, instance types, node counts, and disk sizes.
7. The Terraform execution identity has permissions to create EKS clusters/node groups/add-ons, IAM roles and policy attachments, OIDC providers, EC2 security groups/rules, launch templates, and related resources.
8. AWS credentials are supplied to the TFE workspace through an approved variable set or dynamic credentials.
9. For Windows workloads, ensure the required Linux-based system workloads have suitable Linux or Fargate capacity. A Windows-only node-group selection does not create a hidden Linux system node group; validate this design before using `node_group_type = "windows"` in production.
10. Confirm the selected EC2 instance types are permitted by the AWS account and available in the selected region.

---

## 4. Input variables

The following table describes the variables declared by this module. Defaults are shown where the module defines them. Required variables have no default.

### Cluster and networking

| Variable | Required / default | Purpose |
|---|---|---|
| `cluster_name` | Required | Unique EKS cluster name. Also used to derive IAM role, security-group, and launch-template names. |
| `environment` | Required | Environment tag. Allowed values: `dev`, `test`, `prod`. |
| `aws_region` | Required | AWS region for the deployment. The AWS provider configuration must use the same region. |
| `vpc_id` | Required | ID of the existing VPC in which the security groups and cluster networking are configured. |
| `subnet_ids` | Required | Existing subnet IDs for the EKS cluster and default node-group placement. Supply at least two unique subnets in the same VPC and across at least two Availability Zones. |
| `cluster_version` | `1.34` | Kubernetes version for the EKS control plane. Use a version approved and supported in the target region. |
| `deletion_protection` | `true` | Enables EKS cluster deletion protection. Disable only through an approved change when deletion is intended. |
| `cluster_log_types` | All five supported types | EKS control-plane log types sent to CloudWatch Logs: `api`, `audit`, `authenticator`, `controllerManager`, `scheduler`. |

### Node-group selection

| Variable | Required / default | Purpose |
|---|---|---|
| `node_group_type` | `linux` | Selects managed node groups: `linux`, `windows`, or `both`. |

### Linux node group

| Variable | Default | Purpose |
|---|---:|---|
| `linux_instance_type` | `m6i.large` | One approved EC2 instance type for Linux worker nodes. |
| `linux_ami_type` | `AL2023_x86_64_STANDARD` | Approved EKS-optimized Amazon Linux AMI type. |
| `linux_ami_release_version` | `null` | Optional pinned EKS-optimized AMI release. `null` lets EKS select its recommended default. |
| `linux_min_nodes` | `2` | Minimum Linux worker-node count. |
| `linux_desired_nodes` | `2` | Desired Linux worker-node count; must be between minimum and maximum. |
| `linux_max_nodes` | `5` | Maximum Linux worker-node count. |
| `linux_disk_size` | `50` | Linux worker root EBS volume size in GiB. The launch template creates an encrypted `gp3` volume. |

### Windows node group

| Variable | Default | Purpose |
|---|---:|---|
| `windows_instance_type` | `m6i.large` | One approved EC2 instance type for Windows worker nodes. |
| `windows_ami_type` | `WINDOWS_CORE_2022_x86_64` | Approved Windows Server 2022 EKS AMI type. `WINDOWS_FULL_2022_x86_64` is also accepted. |
| `windows_ami_release_version` | `null` | Optional pinned EKS-optimized Windows AMI release. `null` lets EKS select its recommended default. |
| `windows_min_nodes` | `1` | Minimum Windows worker-node count. |
| `windows_desired_nodes` | `1` | Desired Windows worker-node count; must be between minimum and maximum. |
| `windows_max_nodes` | `3` | Maximum Windows worker-node count. |
| `windows_disk_size` | `80` | Windows worker root EBS volume size in GiB. The launch template creates an encrypted `gp3` volume. |

When `node_group_type` selects only one operating system, the other operating system's node-group inputs are not used to create a node group.

### EKS add-ons

| Variable | Default | Purpose |
|---|---:|---|
| `vpc_cni_addon_version` | `null` | Optional VPC CNI add-on version. `null` uses the EKS recommended default. VPC CNI is always installed. |
| `coredns_addon_version` | `null` | Optional CoreDNS add-on version. `null` uses the EKS recommended default. CoreDNS is always installed. |
| `kube_proxy_addon_version` | `null` | Optional kube-proxy add-on version. `null` uses the EKS recommended default. kube-proxy is always installed. |
| `enable_ebs_csi` | `true` | Installs the Amazon EBS CSI managed add-on and creates its IRSA role. |
| `ebs_csi_addon_version` | `null` | Optional EBS CSI add-on version. `null` uses the EKS recommended default. |
| `enable_efs_csi` | `false` | Installs the Amazon EFS CSI managed add-on and creates its IRSA role. |
| `efs_csi_addon_version` | `null` | Optional EFS CSI add-on version. `null` uses the EKS recommended default. |
| `vpc_cni_enable_prefix_delegation` | `true` | Enables VPC CNI prefix delegation to improve pod-IP allocation efficiency where supported by the subnet design. |
| `vpc_cni_warm_prefix_target` | `1` | Number of warm prefixes maintained by VPC CNI when prefix delegation is enabled. |

VPC CNI, CoreDNS, and kube-proxy are always installed. EBS CSI and EFS CSI are independently selectable using their Boolean variables.

### Tags

| Variable | Default | Purpose |
|---|---|---|
| `tags` | `{}` | Additional organization-specific tags merged with the module's standard tags (`Name`, `Environment`, `ManagedBy`, `Module`, `Project`). |

---

## 5. Example requester configuration

Create a `terraform.tfvars` file for a test workspace. Replace the example values with approved values from your platform/networking team.


cluster_name = "eks-app-dev"
environment  = "dev"
aws_region   = "ap-south-1"

vpc_id = "vpc-0123456789abcdef0"

subnet_ids = [
  "subnet-0123456789abcdef0",
  "subnet-0abcdef0123456789"
]

cluster_version = "1.34"
deletion_protection = true
node_group_type = "both"

linux_ami_type      = "AL2023_x86_64_STANDARD"
linux_instance_type = "m6i.large"
linux_min_nodes     = 2
linux_desired_nodes = 2
linux_max_nodes     = 4
linux_disk_size     = 50

windows_ami_type      = "WINDOWS_CORE_2022_x86_64"
windows_instance_type = "m6i.large"
windows_min_nodes     = 1
windows_desired_nodes = 1
windows_max_nodes     = 2
windows_disk_size     = 80

enable_ebs_csi = true
enable_efs_csi = false

vpc_cni_enable_prefix_delegation = true
vpc_cni_warm_prefix_target       = 1

tags = {
  Owner      = "PlatformTeam"
  CostCenter = "Example"
}


The example instance types are illustrative only. Confirm that they are permitted by the AWS account and available in the selected region before use.

---

## 6. Outputs

| Output | Description |
|---|---|
| `cluster_id` | EKS cluster ID. |
| `cluster_name` | EKS cluster name. |
| `cluster_arn` | EKS cluster ARN. |
| `cluster_endpoint` | Kubernetes API endpoint URL. The endpoint is private-only and requires private network connectivity. |
| `cluster_version` | EKS Kubernetes version. |
| `cluster_security_group_id` | ID of the custom cluster security group. |
| `node_security_group_id` | ID of the custom node security group attached through the launch templates. |
| `cluster_role_arn` | IAM role ARN used by the EKS control plane. |
| `node_role_arn` | IAM role ARN used by managed worker nodes. |
| `oidc_provider_arn` | IAM OIDC provider ARN for the cluster. |
| `oidc_issuer_url` | OIDC issuer URL for the cluster. |
| `ebs_csi_role_arn` | EBS CSI IRSA role ARN, or `null` when EBS CSI is disabled. |
| `efs_csi_role_arn` | EFS CSI IRSA role ARN, or `null` when EFS CSI is disabled. |
| `linux_node_group_arn` | Linux managed node group ARN, or `null` when Linux is not selected. |
| `windows_node_group_arn` | Windows managed node group ARN, or `null` when Windows is not selected. |


The No-Code form should expose only requester-approved inputs. Keep security-sensitive choices and IAM provisioning permissions under platform-team governance.
