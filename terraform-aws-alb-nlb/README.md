# Terraform AWS ALB and NLB Module

## 1. Overview

This Terraform module provisions AWS Application Load Balancers (ALB) and Network Load Balancers (NLB).

It supports configurable listeners, target groups, health checks, ALB listener rules, access logging, and integration with existing AWS networking resources.

### Supported Features

- Application Load Balancer (ALB)
- Network Load Balancer (NLB)
- HTTP and HTTPS listeners
- TCP, TLS, UDP, and TCP_UDP listeners
- Multiple target groups
- Instance, IP, and Lambda target types where supported
- Optional target registration
- Configurable target group health checks
- ALB host-based and path-based routing
- Weighted target group forwarding
- Redirect and fixed-response actions
- Access logging to an existing S3 bucket
- Existing VPC, subnet, and security group integration
- Deletion protection
- Cross-zone load balancing
- IPv4 and dual-stack address types
- Additional resource tags
- Terraform Enterprise integration

## 2. Module Structure

```text
terraform-aws-alb-nlb/
├── versions.tf
├── variables.tf
├── locals.tf
├── data.tf
├── main.tf
├── security-groups.tf
├── target-groups.tf
├── listeners.tf
├── listener-rules.tf
├── logging.tf
├── outputs.tf
├── README.md
└── examples/
```

## 3. Prerequisites

- Terraform version >= 1.5.0
- AWS provider version >= 5.0 and < 7.0
- Existing AWS VPC
- Existing subnets
- Existing security groups
- Appropriate AWS IAM permissions
- ACM certificate for HTTPS or TLS listeners
- Existing S3 bucket and appropriate bucket permissions when access logging is enabled

The AWS provider and authentication are configured by the root module or Terraform Enterprise workspace.

## 4. Input Variables

### 4.1 Load Balancer Configuration

| Variable | Type | Default | Description |
|---|---|---|---|
| `load_balancer_mode` | `string` | `"create"` | Selects whether to create a new load balancer or reference an existing one. Allowed values: `create`, `existing`. |
| `load_balancer_name` | `string` | Required | Name of the Application or Network Load Balancer. Must be 1–32 characters and use letters, numbers, and hyphens. |
| `load_balancer_type` | `string` | `"application"` | Selects the load balancer type: `application` or `network`. |
| `existing_load_balancer_name` | `string` | `null` | Name of the existing load balancer when existing mode is selected. |
| `internal` | `bool` | `false` | Determines whether the load balancer is internal or internet-facing. |
| `ip_address_type` | `string` | `"ipv4"` | IP address type. Allowed values: `ipv4`, `dualstack`. |

### 4.2 Networking Configuration

| Variable | Type | Default | Description |
|---|---|---|---|
| `subnet_ids` | `list(string)` | `[]` | Existing subnet IDs in which to deploy the load balancer. Duplicate IDs are not allowed. |
| `security_group_ids` | `list(string)` | `[]` | Existing security group IDs associated with the load balancer. Duplicate IDs are not allowed. Required when creating a new load balancer according to the module configuration. |

**Important:** The module does not create VPCs, subnets, security groups, or security group rules. The supplied resources must already exist and be configured appropriately.

### 4.3 Load Balancer Attributes

| Variable | Type | Default | Description |
|---|---|---|---|
| `enable_deletion_protection` | `bool` | `false` | Enables deletion protection for the load balancer. |
| `enable_cross_zone_load_balancing` | `bool` | `true` | Enables cross-zone load balancing. |

### 4.4 Access Logging Configuration

| Variable | Type | Default | Description |
|---|---|---|---|
| `enable_access_logs` | `bool` | `false` | Enables load balancer access logging to S3. |
| `access_logs_bucket` | `string` | `null` | Name of the existing S3 bucket used for access logs. |
| `access_logs_prefix` | `string` | `null` | Optional prefix under which access logs are stored. |

**Logging requirements:**

- The S3 bucket must already exist.
- The bucket must be in the same AWS Region as the load balancer.
- The bucket policy must allow the required ELB log delivery.
- NLB access logging requires a TLS listener.

### 4.5 Resource Tags

| Variable | Type | Default | Description |
|---|---|---|---|
| `additional_tags` | `map(string)` | `{}` | Additional tags applied to the load balancer and supported resources. |

The module also applies the following standard tags:

- `Name`
- `ManagedBy = Terraform Enterprise`

---

## 5. Target Group Configuration

### Variable: `target_groups`

**Type:** `list(object(...))`

**Default:** `[]`

Allows multiple target groups to be created for the selected load balancer.

| Attribute | Type | Default | Description |
|---|---|---|---|
| `name` | `string` | Required | Target group name. Must be 1–32 valid characters. |
| `port` | `number` | Required | Target group traffic port. Range: 1–65535. |
| `protocol` | `string` | Required | Target group protocol. |
| `target_type` | `string` | Required | Target type: `instance`, `ip`, or `lambda` where supported. |
| `health_check` | `object` | `{}` | Target group health check configuration. |
| `targets` | `list(object)` | `[]` | Optional target registrations. |

### 5.1 Health Check Attributes

| Attribute | Type | Default | Description |
|---|---|---|---|
| `enabled` | `bool` | `true` | Enables or disables health checks. |
| `protocol` | `string` | `null` | Health check protocol. |
| `port` | `string` | `"traffic-port"` | Port used for health checks. |
| `path` | `string` | `null` | HTTP/HTTPS health check path. |
| `matcher` | `string` | `null` | Expected HTTP response codes. |
| `interval` | `number` | `30` | Health check interval in seconds. Allowed range: 5–300. |
| `timeout` | `number` | `5` | Health check timeout in seconds. Allowed range: 2–120. |
| `healthy_threshold` | `number` | `3` | Consecutive successful health checks. Allowed range: 2–10. |
| `unhealthy_threshold` | `number` | `3` | Consecutive failed health checks. Allowed range: 2–10. |

### 5.2 Target Registration Attributes

| Attribute | Type | Default | Description |
|---|---|---|---|
| `target_id` | `string` | Required | EC2 instance ID, IP address, or supported target identifier. |
| `port` | `number` | `null` | Optional target-specific port. |
| `availability_zone` | `string` | `null` | Optional Availability Zone for the target. |

### Target Group Notes

- Multiple target groups can be configured.
- Target registration is optional.
- Empty target groups can be created by specifying `targets = []`.
- Lambda target groups are supported only for ALB.
- Lambda target groups use HTTP protocol and support at most one registered target.
- Lambda targets cannot specify a target port or Availability Zone.
- UDP and TCP_UDP target groups must use IP targets in this module.
- Lambda target groups require health checks to be disabled in the resource configuration.

---

## 6. Listener Configuration

### Variable: `listeners`

**Type:** `list(object(...))`

**Default:** `[]`

Allows multiple listeners to be configured.

| Attribute | Type | Default | Description |
|---|---|---|---|
| `name` | `string` | Required | Listener identifier. |
| `port` | `number` | Required | Listener port. Range: 1–65535. |
| `protocol` | `string` | Required | Listener protocol. |
| `target_group_name` | `string` | Required | Target group name defined in `target_groups`. |
| `certificate_arn` | `string` | `null` | ACM certificate ARN for HTTPS or TLS listeners. |
| `ssl_policy` | `string` | `null` | SSL policy for HTTPS or TLS listeners. |

### Supported Listener Protocols

| Load Balancer | Supported Protocols |
|---|---|
| ALB | HTTP, HTTPS |
| NLB | TCP, TLS, UDP, TCP_UDP |

### Certificate Requirements

- HTTPS listeners require an ACM certificate ARN.
- TLS listeners require an ACM certificate ARN.
- HTTP, TCP, UDP, and TCP_UDP listeners do not require an ACM certificate.
- SSL policy can only be specified for HTTPS or TLS listeners.

---

## 7. ALB Listener Rules

### Variable: `listener_rules`

**Type:** `list(object(...))`

**Default:** `[]`

Supports host-based routing, path-based routing, weighted forwarding, redirects, and fixed responses.

| Attribute | Type | Default | Description |
|---|---|---|---|
| `name` | `string` | Required | Listener rule identifier. |
| `listener_name` | `string` | Required | Name of the listener to which the rule belongs. |
| `priority` | `number` | Required | Rule priority. Range: 1–50000. |
| `host_headers` | `list(string)` | `[]` | Host header matching conditions. |
| `path_patterns` | `list(string)` | `[]` | URL path matching conditions. |
| `action` | `object` | `{}` | Rule action configuration. |

At least one host header or path pattern must be specified.

### 7.1 Action Configuration

| Attribute | Type | Default | Description |
|---|---|---|---|
| `type` | `string` | `"forward"` | Action type: `forward`, `redirect`, or `fixed-response`. |
| `target_groups` | `list(object)` | `[]` | Target groups and weights for forwarding. |
| `redirect` | `object` | `null` | Redirect configuration. |
| `fixed_response` | `object` | `null` | Fixed response configuration. |

### 7.2 Weighted Forwarding

| Attribute | Type | Default | Description |
|---|---|---|---|
| `name` | `string` | Required | Target group name. |
| `weight` | `number` | `1` | Forwarding weight. Allowed range: 0–999. |

Forward actions must contain between 1 and 5 unique target groups, and their total weight must be greater than zero.

### 7.3 Redirect Configuration

| Attribute | Type | Default | Description |
|---|---|---|---|
| `protocol` | `string` | `null` | Redirect protocol. |
| `port` | `string` | `null` | Redirect port. |
| `host` | `string` | `null` | Redirect hostname. |
| `path` | `string` | `null` | Redirect path. |
| `query` | `string` | `null` | Redirect query string. |
| `status_code` | `string` | Required | Redirect status code: `HTTP_301` or `HTTP_302`. |

### 7.4 Fixed Response Configuration

| Attribute | Type | Default | Description |
|---|---|---|---|
| `content_type` | `string` | Required | Response content type. |
| `message_body` | `string` | `null` | Optional response body. |
| `status_code` | `string` | Required | Numeric HTTP status code between 200 and 599. |

Supported content types in the current variable validation:

- `text/plain`
- `text/css`
- `text/html`
- `application/javascript`
- `application/json`

**Important:** Listener rules are supported only when creating an Application Load Balancer. NLB does not support ALB listener rules.

---

## 8. Usage Examples

### 8.1 Application Load Balancer

```hcl
load_balancer_mode = "create"
load_balancer_name = "demo-application-alb"
load_balancer_type = "application"

internal = false

subnet_ids = [
  "subnet-xxxxxxxx",
  "subnet-yyyyyyyy"
]

security_group_ids = [
  "sg-xxxxxxxx"
]

target_groups = [
  {
    name        = "demo-alb-tg"
    port        = 80
    protocol    = "HTTP"
    target_type = "instance"

    targets = []
  }
]

listeners = [
  {
    name              = "http-listener"
    port              = 80
    protocol          = "HTTP"
    target_group_name = "demo-alb-tg"
  }
]

listener_rules = []

enable_access_logs = false

additional_tags = {
  Environment = "Development"
  Project     = "ALB-NLB-Module"
  Owner       = "CloudOps"
}
```

### 8.2 Network Load Balancer - TCP

```hcl
load_balancer_mode = "create"
load_balancer_name = "demo-network-nlb"
load_balancer_type = "network"

internal = false

subnet_ids = [
  "subnet-xxxxxxxx",
  "subnet-yyyyyyyy"
]

security_group_ids = [
  "sg-xxxxxxxx"
]

target_groups = [
  {
    name        = "demo-nlb-tcp-tg"
    port        = 80
    protocol    = "TCP"
    target_type = "ip"

    health_check = {
      enabled  = true
      protocol = "TCP"
      port     = "traffic-port"
    }

    targets = []
  }
]

listeners = [
  {
    name              = "tcp-listener"
    port              = 80
    protocol          = "TCP"
    target_group_name = "demo-nlb-tcp-tg"
  }
]

listener_rules = []

enable_access_logs = false
```

### 8.3 Network Load Balancer - UDP

```hcl
load_balancer_mode = "create"
load_balancer_name = "demo-network-nlb"
load_balancer_type = "network"

internal = false

subnet_ids = [
  "subnet-xxxxxxxx",
  "subnet-yyyyyyyy"
]

security_group_ids = [
  "sg-xxxxxxxx"
]

target_groups = [
  {
    name        = "demo-nlb-udp-tg"
    port        = 53
    protocol    = "UDP"
    target_type = "ip"

    health_check = {
      enabled  = true
      protocol = "TCP"
      port     = "traffic-port"
    }

    targets = []
  }
]

listeners = [
  {
    name              = "udp-listener"
    port              = 53
    protocol          = "UDP"
    target_group_name = "demo-nlb-udp-tg"
  }
]

listener_rules = []

enable_access_logs = false
```

---

## 9. Outputs

The module currently exposes the following outputs.

| Output | Description |
|---|---|
| `load_balancer_arn` | ARN of the selected load balancer. |
| `load_balancer_dns_name` | DNS name of the selected load balancer. |
| `load_balancer_zone_id` | Canonical hosted zone ID of the selected load balancer. |
| `listener_rule_arns` | Map of listener rule names to their ARNs. |
| `listener_rule_priorities` | Map of listener rule names to their configured priorities. |
| `target_group_names` | Names of the created target groups. |

---

## 10. Terraform Commands

Format the Terraform configuration:

```powershell
terraform fmt -recursive
```

Initialize the module:

```powershell
terraform init
```

Validate the configuration:

```powershell
terraform validate
```

Review the execution plan:

```powershell
terraform plan
```

Deploy after reviewing and approving the plan:

```powershell
terraform apply
```

---

## 11. Terraform Enterprise Integration

The module is intended for publication in the Terraform Enterprise Private Module Registry.

Suggested workflow:

1. Maintain the module source in Bitbucket.
2. Connect the repository to Terraform Enterprise.
3. Publish the module in the Private Module Registry.
4. Create and publish a module version.
5. Mark a tested version as No-Code Ready.
6. Create a workspace using the No-Code module.
7. Configure the required input variables.
8. Run Terraform plan and review the proposed changes.
9. Apply after approval.

## 12. Scope and Limitations

- VPCs and subnets are not created by this module.
- Security groups and security group rules are not created by this module.
- ACM certificates are not created by this module.
- S3 access-log buckets and bucket policies are not created by this module.
- ALB listener rules are not supported for NLB.
- HTTPS and TLS listeners require an existing ACM certificate.
- Lambda target groups are supported only for ALB.
- Existing load balancer mode should be used only for the resources and operations implemented for that mode.

## 13. Version Compatibility

| Component | Supported Version |
|---|---|
| Terraform | >= 1.5.0 |
| AWS Provider | >= 5.0, < 7.0 |

## 14. License

Specify the license applicable to this repository.
