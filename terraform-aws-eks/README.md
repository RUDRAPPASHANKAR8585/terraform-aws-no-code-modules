# Terraform AWS EKS No-Code Module

## Overview

A Terraform Enterprise (TFE) private-registry No-Code module for provisioning **one Amazon EKS cluster per workspace**.

The module supports the following managed node group configurations:

- Linux node group only.
- Windows node group only.
- Both Linux and Windows node groups in the same EKS cluster.

The module uses an existing VPC, existing subnets, existing IAM roles, and existing security groups.

**Important:** This module does not create IAM roles, IAM policies, security groups, or VPC networking resources. These resources must be provisioned separately and supplied as inputs.

---

## 1. Module Scope

### Resources created by this module

- One Amazon EKS cluster.
- Linux and/or Windows EKS managed node groups.
- One EC2 launch template for each selected node group.
- Encrypted GP3 root EBS volumes for worker nodes.
- Five independently selectable EKS managed add-ons:
  - Amazon VPC CNI
  - CoreDNS
  - kube-proxy
  - Amazon EBS CSI Driver
  - Amazon EFS CSI Driver
- EKS control-plane logging configuration.
- EC2 instance Name tags and standard resource tags.

### Existing resources supplied as inputs

The following resources must already exist:

- VPC.
- Private subnets.
- EKS cluster IAM role.
- EKS worker node IAM role.
- EBS CSI IAM role, when EBS CSI is enabled.
- EFS CSI IAM role, when EFS CSI is enabled.
- Cluster security group.
- Worker node security group.

### Resources not created by this module

- VPCs and subnets.
- Route tables, NAT gateways, Internet gateways, and VPC endpoints.
- IAM roles and IAM policy attachments.
- IAM OIDC providers.
- Security groups and security-group rules.
- EKS access entries.
- EKS access-policy associations.
- Kubernetes RBAC resources.

These resources remain under the responsibility of the platform, networking, and security teams.

---

## 2. Architecture and Security Design

### EKS cluster endpoint

The module uses a private-only Kubernetes API endpoint.

| Configuration | Setting |
|---|---|
| Private endpoint access | Enabled |
| Public endpoint access | Disabled |
| Authentication mode | API |
| Bootstrap cluster creator admin permissions | Disabled |
| EKS access entries | Not created |
| EKS access-policy associations | Not created |

The EKS cluster is not publicly accessible through its Kubernetes API endpoint.

Administrators and automation must connect from an approved network that has connectivity to the VPC, such as an enterprise VPN, Direct Connect, or an approved management network.

The platform team is responsible for configuring EKS access entries, access policies, and/or Kubernetes RBAC separately after cluster provisioning.

Network connectivity alone does not grant Kubernetes authorization.

### Existing IAM roles

The module accepts existing IAM role ARNs.

| Variable | Purpose |
|---|---|
| `cluster_role_arn` | Existing IAM role assumed by the EKS control plane. |
| `node_role_arn` | Existing IAM role used by Linux and Windows managed worker nodes. |
| `ebs_csi_role_arn` | Existing IAM role used by the EBS CSI add-on. Required when EBS CSI is enabled. |
| `efs_csi_role_arn` | Existing IAM role used by the EFS CSI add-on. Required when EFS CSI is enabled. |

The platform team must ensure that these roles have the required IAM permissions and trust relationships.

For CSI add-ons, the supplied roles must have the appropriate permissions and OIDC-based trust configuration for the cluster's service accounts.

The module exposes the cluster OIDC issuer URL as an output but does not create an IAM OIDC provider.

### Existing security groups

The module accepts existing security group IDs.

| Variable | Purpose |
|---|---|
| `cluster_security_group_ids` | Existing security groups supplied for the EKS cluster. |
| `node_security_group_ids` | Existing security groups supplied to worker nodes through launch templates. |

The platform/networking team must ensure that the security groups contain the required communication rules.

At minimum, review:

| Direction | Source | Destination | Protocol / Port | Purpose |
|---|---|---|---|---|
| Inbound to cluster | Worker node SG | Cluster SG | TCP 443 | Worker node communication with Kubernetes API |
| Inbound to nodes | Cluster SG | Worker node SG | TCP 10250 | Control plane communication with kubelet |
| Inbound to nodes | Worker node SG itself | Worker node SG | Required node-to-node traffic | Node and pod communication |

The exact rules must be validated against the organization's network and security requirements.

The module does not create or modify these rules.

### Private subnet connectivity

The worker nodes must have network connectivity to the EKS control plane and the AWS services required for node bootstrap, image pulls, and add-on operation.

The networking team must provide the required connectivity through approved NAT/centralized egress or VPC endpoints.

For private clusters using VPC endpoints, review the requirements for:

- ECR API.
- ECR Docker registry.
- S3.
- EC2.
- STS, where required by the workload or identity configuration.
- EKS cluster API connectivity.
- Other AWS services required by the selected add-ons.

Interface endpoints must have suitable security-group rules, private DNS configuration, and endpoint policies.

The module does not create VPC endpoints or modify route tables.

---

## 3. Prerequisites

Before provisioning an EKS cluster, confirm the following:

1. The target AWS account and region are approved for EKS.
2. An existing VPC is available in the selected region.
3. At least two unique subnet IDs are supplied.
4. The supplied subnets belong to the same VPC and span at least two Availability Zones.
5. The subnets have sufficient available IP addresses for the EKS cluster and worker nodes.
6. The supplied IAM cluster role and worker node role already exist.
7. The supplied cluster and node security groups already exist.
8. The IAM roles have the required trust relationships and permissions.
9. The security groups allow the required control-plane and worker-node communication.
10. Private subnet routing, DNS, NAT or VPC endpoints, network ACLs, and firewall rules support the required AWS service connectivity.
11. The selected Kubernetes version is supported in the target AWS region.
12. The selected EC2 instance types are available and permitted in the AWS account.
13. The Terraform Enterprise execution identity has permissions to provision EKS clusters, managed node groups, add-ons, and launch templates using the supplied roles and resources.
14. AWS credentials are configured through an approved Terraform Enterprise variable set or dynamic credentials.

### Windows node-group consideration

Windows workloads require Linux-based system components in the cluster.

If `node_group_type = "windows"`, this module does not automatically create an additional Linux system node group. The platform team must provide suitable Linux system workload capacity through an approved design.

---

## 4. Input Variables

The following sections describe the module input variables and their expected values.

### 4.1 Cluster and networking variables

| Variable | Required / Default | Description |
|---|---|---|
| `cluster_name` | Required | Unique name of the EKS cluster. |
| `environment` | Required | Deployment environment, such as `dev`, `test`, or `prod`. |
| `aws_region` | Required | AWS region where the EKS cluster will be deployed. |
| `vpc_id` | Required | Existing VPC ID. |
| `subnet_ids` | Required | List of existing subnet IDs used by the EKS cluster and node groups. |
| `cluster_version` | `1.34` | Kubernetes version for the EKS cluster. |
| `deletion_protection` | `true` | Enables EKS cluster deletion protection. |
| `cluster_log_types` | All five supported types | EKS control-plane log types enabled for CloudWatch logging. |

Supported control-plane log types:

- `api`
- `audit`
- `authenticator`
- `controllerManager`
- `scheduler`

Example:

```hcl
cluster_name = "eks-app-dev"
environment  = "dev"
aws_region   = "ap-south-1"

vpc_id = "vpc-0123456789abcdef0"

subnet_ids = [
  "subnet-0123456789abcdef0",
  "subnet-0abcdef0123456789"
]

cluster_version    = "1.34"
deletion_protection = true
```

### 4.2 Existing IAM role variables

| Variable | Required / Default | Description |
|---|---|---|
| `cluster_role_arn` | Required | ARN of the existing EKS cluster IAM role. |
| `node_role_arn` | Required | ARN of the existing EKS worker node IAM role. |
| `ebs_csi_role_arn` | Required when EBS CSI is enabled | ARN of the existing EBS CSI IAM role. |
| `efs_csi_role_arn` | Required when EFS CSI is enabled | ARN of the existing EFS CSI IAM role. |

Example:

```hcl
cluster_role_arn = "arn:aws:iam::123456789012:role/eks-cluster-role"

node_role_arn = "arn:aws:iam::123456789012:role/eks-node-role"

ebs_csi_role_arn = "arn:aws:iam::123456789012:role/eks-ebs-csi-role"

efs_csi_role_arn = null
```

The EBS and EFS CSI role ARNs must be supplied when their respective add-ons are enabled.

The module does not create these roles or attach policies to them.

### 4.3 Existing security group variables

| Variable | Required / Default | Description |
|---|---|---|
| `cluster_security_group_ids` | Required | List of existing cluster security group IDs. |
| `node_security_group_ids` | Required | List of existing worker node security group IDs. |

Example:

```hcl
cluster_security_group_ids = [
  "sg-0123456789abcdef0"
]

node_security_group_ids = [
  "sg-0abcdef0123456789"
]
```

These must be valid security groups in the supplied VPC.

The platform/networking team is responsible for configuring the required inbound and outbound rules.

### 4.4 Node-group selection

| Variable | Default | Description |
|---|---|---|
| `node_group_type` | `linux` | Selects the node-group operating system configuration. |

Supported values:

| Value | Result |
|---|---|
| `linux` | Creates a Linux managed node group. |
| `windows` | Creates a Windows managed node group. |
| `both` | Creates Linux and Windows managed node groups. |

### 4.5 Linux node-group variables

| Variable | Default | Description |
|---|---|---|
| `linux_instance_type` | `m6i.large` | EC2 instance type for Linux worker nodes. |
| `linux_ami_type` | `AL2023_x86_64_STANDARD` | EKS-optimized Amazon Linux AMI type. |
| `linux_ami_release_version` | `null` | Optional AMI release version. `null` allows EKS to select the recommended version. |
| `linux_min_nodes` | `2` | Minimum Linux worker-node count. |
| `linux_desired_nodes` | `2` | Desired Linux worker-node count. |
| `linux_max_nodes` | `5` | Maximum Linux worker-node count. |
| `linux_disk_size` | `50` | Linux worker root EBS volume size in GiB. |

The root volume uses encrypted GP3 storage through the EC2 launch template.

Example:

```hcl
linux_instance_type = "m6i.large"
linux_ami_type      = "AL2023_x86_64_STANDARD"

linux_min_nodes     = 2
linux_desired_nodes = 2
linux_max_nodes     = 5

linux_disk_size = 50
```

### 4.6 Windows node-group variables

| Variable | Default | Description |
|---|---|---|
| `windows_instance_type` | `m6i.large` | EC2 instance type for Windows worker nodes. |
| `windows_ami_type` | `WINDOWS_CORE_2022_x86_64` | Windows Server 2022 EKS AMI type. |
| `windows_ami_release_version` | `null` | Optional Windows AMI release version. |
| `windows_min_nodes` | `1` | Minimum Windows worker-node count. |
| `windows_desired_nodes` | `1` | Desired Windows worker-node count. |
| `windows_max_nodes` | `3` | Maximum Windows worker-node count. |
| `windows_disk_size` | `80` | Windows worker root EBS volume size in GiB. |

Supported Windows AMI types include:

- `WINDOWS_CORE_2022_x86_64`
- `WINDOWS_FULL_2022_x86_64`

Example:

```hcl
windows_instance_type = "m6i.large"
windows_ami_type      = "WINDOWS_CORE_2022_x86_64"

windows_min_nodes     = 1
windows_desired_nodes = 1
windows_max_nodes     = 3

windows_disk_size = 80
```

The Windows node-group variables are used only when Windows is selected through `node_group_type`.

### 4.7 EKS managed add-on variables

The module supports five independently selectable EKS managed add-ons.

| Add-on | Enable variable | Default | Version variable |
|---|---|---:|---|
| VPC CNI | `enable_vpc_cni` | `true` | `vpc_cni_addon_version` |
| CoreDNS | `enable_coredns` | `true` | `coredns_addon_version` |
| kube-proxy | `enable_kube_proxy` | `true` | `kube_proxy_addon_version` |
| EBS CSI | `enable_ebs_csi` | `true` | `ebs_csi_addon_version` |
| EFS CSI | `enable_efs_csi` | `false` | `efs_csi_addon_version` |

Each add-on can be enabled or disabled independently.

Example:

```hcl
enable_vpc_cni    = true
enable_coredns    = true
enable_kube_proxy = true
enable_ebs_csi    = true
enable_efs_csi    = false
```

### Add-on version variables

| Variable | Default | Description |
|---|---|---|
| `vpc_cni_addon_version` | `null` | Optional VPC CNI add-on version. |
| `coredns_addon_version` | `null` | Optional CoreDNS add-on version. |
| `kube_proxy_addon_version` | `null` | Optional kube-proxy add-on version. |
| `ebs_csi_addon_version` | `null` | Optional EBS CSI add-on version. |
| `efs_csi_addon_version` | `null` | Optional EFS CSI add-on version. |

When an add-on version is set to `null`, EKS selects the recommended compatible version.

If a specific version is supplied, the selected version must be compatible with the cluster Kubernetes version and AWS region.

### CSI add-on IAM roles

The EBS CSI and EFS CSI add-ons use the existing IAM roles supplied through:

- `ebs_csi_role_arn`
- `efs_csi_role_arn`

The platform team must configure the required permissions and OIDC trust relationships.

The module does not create CSI IAM roles, policy attachments, or an OIDC provider.

### VPC CNI configuration

| Variable | Default | Description |
|---|---:|---|
| `vpc_cni_enable_prefix_delegation` | `true` | Enables VPC CNI prefix delegation where supported. |
| `vpc_cni_warm_prefix_target` | `1` | Number of warm prefixes maintained by VPC CNI when prefix delegation is enabled. |

Example:

```hcl
vpc_cni_enable_prefix_delegation = true
vpc_cni_warm_prefix_target       = 1
```

### 4.8 Tags

| Variable | Default | Description |
|---|---|---|
| `tags` | `{}` | Additional custom tags applied to supported resources. |

The module merges the supplied tags with its standard tags.

Example:

```hcl
tags = {
  Owner      = "CloudOps"
  CostCenter = "IT"
  Application = "EKS"
}
```

---

## 5. Terraform Enterprise Workspace Configuration

The module is published in the Terraform Enterprise private module registry and configured as a No-Code module.

Each workspace provisions one EKS cluster.

### Workspace variable configuration

Configure the required inputs through the workspace variables or an approved variable set.

| Variable | TFE variable type | Example |
|---|---|---|
| `cluster_name` | String | `eks-app-dev` |
| `environment` | String | `dev` |
| `aws_region` | String | `ap-south-1` |
| `vpc_id` | String | `vpc-0123456789abcdef0` |
| `subnet_ids` | HCL | `["subnet-aaa", "subnet-bbb"]` |
| `cluster_role_arn` | String | Existing role ARN |
| `node_role_arn` | String | Existing role ARN |
| `cluster_security_group_ids` | HCL | `["sg-aaa"]` |
| `node_security_group_ids` | HCL | `["sg-bbb"]` |
| `ebs_csi_role_arn` | String | Existing CSI role ARN |
| `efs_csi_role_arn` | String | Existing CSI role ARN or `null` |
| `enable_vpc_cni` | Boolean | `true` |
| `enable_coredns` | Boolean | `true` |
| `enable_kube_proxy` | Boolean | `true` |
| `enable_ebs_csi` | Boolean | `true` |
| `enable_efs_csi` | Boolean | `false` |
| `tags` | HCL | Map of tags |

**Important for TFE:**

- Set list and map variables to HCL mode.
- Do not enter subnet IDs or security group IDs as comma-separated strings.
- Set Boolean values as `true` or `false`.
- Supply IAM role ARNs as strings.
- Use `null` for optional values when no value is required and the workspace variable configuration supports it.

---

## 6. Example Configuration

The following example demonstrates a Linux and Windows cluster with EBS CSI enabled and EFS CSI disabled.

Replace the sample resource IDs and IAM role ARNs with approved values from the target AWS account.

```hcl
cluster_name = "eks-app-dev"
environment  = "dev"
aws_region   = "ap-south-1"

vpc_id = "vpc-0123456789abcdef0"

subnet_ids = [
  "subnet-0123456789abcdef0",
  "subnet-0abcdef0123456789"
]

cluster_version     = "1.34"
deletion_protection = true

cluster_role_arn = "arn:aws:iam::123456789012:role/eks-cluster-role"
node_role_arn    = "arn:aws:iam::123456789012:role/eks-node-role"

cluster_security_group_ids = [
  "sg-0123456789abcdef0"
]

node_security_group_ids = [
  "sg-0abcdef0123456789"
]

node_group_type = "both"

linux_instance_type = "m6i.large"
linux_min_nodes     = 2
linux_desired_nodes = 2
linux_max_nodes     = 4
linux_disk_size     = 50

windows_instance_type = "m6i.large"
windows_min_nodes     = 1
windows_desired_nodes = 1
windows_max_nodes     = 2
windows_disk_size     = 80

enable_vpc_cni    = true
enable_coredns    = true
enable_kube_proxy = true
enable_ebs_csi    = true
enable_efs_csi    = false

ebs_csi_role_arn = "arn:aws:iam::123456789012:role/eks-ebs-csi-role"
efs_csi_role_arn = null

vpc_cni_enable_prefix_delegation = true
vpc_cni_warm_prefix_target       = 1

tags = {
  Owner       = "CloudOps"
  CostCenter  = "IT"
  Application = "EKS"
}
```

The instance types, Kubernetes version, subnet IDs, security group IDs, and role ARNs are examples. Confirm their availability and approval before deployment.

---

## 7. Module Outputs

The module exposes the following outputs.

| Output | Description |
|---|---|
| `cluster_id` | EKS cluster ID. |
| `cluster_name` | EKS cluster name. |
| `cluster_arn` | EKS cluster ARN. |
| `cluster_endpoint` | Private Kubernetes API endpoint URL. |
| `cluster_version` | Kubernetes version of the cluster. |
| `cluster_role_arn` | Existing IAM cluster role ARN supplied to the module. |
| `node_role_arn` | Existing IAM worker node role ARN supplied to the module. |
| `cluster_security_group_ids` | Existing cluster security group IDs supplied to the module. |
| `node_security_group_ids` | Existing worker node security group IDs supplied to the module. |
| `oidc_issuer_url` | EKS cluster OIDC issuer URL. |
| `linux_node_group_arn` | Linux managed node group ARN, when Linux is selected. |
| `windows_node_group_arn` | Windows managed node group ARN, when Windows is selected. |
| `node_group_arns` | Map of selected managed node group ARNs. |
| `enabled_addons` | List of enabled EKS managed add-ons. |
| `addon_arns` | Map of enabled EKS managed add-on ARNs. |

The module does not output IAM roles or security groups created by the module because these resources are externally managed and supplied as inputs.

---

## 8. Deployment Workflow

The standard Terraform Enterprise deployment workflow is:

1. Platform/networking team provisions the VPC, subnets, IAM roles, and security groups.
2. Platform/networking team configures routing, endpoints, DNS, and required security-group rules.
3. The requester selects the EKS No-Code module in Terraform Enterprise.
4. The requester supplies the approved cluster, network, IAM, and node-group inputs.
5. Terraform Enterprise generates the execution plan.
6. The plan is reviewed and approved according to the organization's change process.
7. Terraform provisions the EKS cluster, managed node groups, launch templates, and selected managed add-ons.
8. The platform team configures Kubernetes access entries and authorization separately.
9. The cluster and worker nodes are validated.

---

## 9. Operational Considerations

- The EKS API endpoint is private-only. Access requires private network connectivity.
- Existing IAM roles must have the required permissions and trust relationships.
- Existing security groups must allow the required control-plane and worker-node communication.
- Private subnets must have connectivity to the AWS services required by EKS and the selected add-ons.
- Windows workloads require suitable Linux-based system workload capacity.
- CoreDNS and other system workloads require schedulable worker capacity.
- EC2 instance types must provide sufficient CPU and memory for system pods and application workloads.
- Add-on versions must be compatible with the selected Kubernetes version.
- Disabling an add-on through Terraform can cause the corresponding managed add-on to be removed.
- Cluster deletion protection must be disabled through an approved change before cluster deletion.
- Changes to launch templates may affect future worker instances; existing instances are not necessarily updated immediately.

---

## 10. Ownership and Responsibilities

| Responsibility | Platform / Networking Team | EKS Module |
|---|---|---|
| VPC and subnet provisioning | Yes | No |
| Route tables and NAT | Yes | No |
| VPC endpoints | Yes | No |
| Cluster IAM role | Yes | No |
| Worker node IAM role | Yes | No |
| CSI IAM roles and trust policies | Yes | No |
| Cluster security group | Yes | No |
| Worker node security group | Yes | No |
| EKS cluster provisioning | No | Yes |
| Managed node groups | No | Yes |
| EC2 launch templates | No | Yes |
| Managed EKS add-ons | No | Yes |
| Control-plane logging configuration | No | Yes |
| EKS access entries and Kubernetes authorization | Yes | No |

---

## 11. Important Design Note

This module follows a separation-of-responsibility approach.

The platform and networking teams own the foundational AWS resources, including IAM roles, security groups, VPC networking, and access governance.

The EKS No-Code module consumes those existing resources and provisions the EKS cluster, managed node groups, launch templates, and selected managed add-ons.

This approach avoids duplicating centrally managed IAM and networking resources and allows requesters to provision EKS clusters through Terraform Enterprise using approved infrastructure inputs.