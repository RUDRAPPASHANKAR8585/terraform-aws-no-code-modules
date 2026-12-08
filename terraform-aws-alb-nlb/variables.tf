
variable "load_balancer_mode" {
  description = "Choose create to provision a new load balancer or existing to reference an existing one."
  type        = string
  default     = "create"

  validation {
    condition     = contains(["create", "existing"], var.load_balancer_mode)
    error_message = "load_balancer_mode must be create or existing."
  }
}

variable "load_balancer_name" {
  description = "Name of the Application or Network Load Balancer."
  type        = string

  validation {
    condition = (
      length(var.load_balancer_name) >= 1 &&
      length(var.load_balancer_name) <= 32 &&
      can(regex("^[A-Za-z0-9]([A-Za-z0-9-]*[A-Za-z0-9])?$", var.load_balancer_name))
    )
    error_message = "Load balancer name must be 1-32 characters, use letters, numbers and hyphens, and start and end with an alphanumeric character."
  }
}

variable "load_balancer_type" {
  description = "Select Application Load Balancer or Network Load Balancer."
  type        = string
  default     = "application"

  validation {
    condition = contains(
      ["application", "network"],
      var.load_balancer_type
    )
    error_message = "load_balancer_type must be application or network."
  }
}

variable "existing_load_balancer_name" {
  description = "Name of the existing load balancer when existing mode is selected."
  type        = string
  default     = null
}

variable "internal" {
  description = "Whether the load balancer is internal or internet-facing."
  type        = bool
  default     = false
}

variable "subnet_ids" {
  description = "Existing subnet IDs in which to deploy the load balancer."
  type        = list(string)
  default     = []

  validation {
    condition = (
      length(var.subnet_ids) == length(distinct(var.subnet_ids))
    )
    error_message = "Subnet IDs must be unique."
  }
}


variable "enable_deletion_protection" {
  description = "Enable deletion protection for the load balancer."
  type        = bool
  default     = false
}

variable "enable_cross_zone_load_balancing" {
  description = "Enable cross-zone load balancing."
  type        = bool
  default     = true
}

variable "enable_access_logs" {
  description = "Enable load balancer access logging to S3."
  type        = bool
  default     = false
}

variable "access_logs_bucket" {
  description = "Existing S3 bucket for load balancer access logs."
  type        = string
  default     = null
}

variable "access_logs_prefix" {
  description = "Optional prefix for load balancer access logs."
  type        = string
  default     = null
}

variable "ip_address_type" {
  description = "IP address type for the load balancer."
  type        = string
  default     = "ipv4"

  validation {
    condition = contains(
      ["ipv4", "dualstack"],
      var.ip_address_type
    )
    error_message = "ip_address_type must be ipv4 or dualstack."
  }
}

variable "additional_tags" {
  description = "Additional tags to apply to the load balancer."
  type        = map(string)
  default     = {}
}



variable "security_group_ids" {
  description = "Existing security group IDs. Required when creating a new ALB or NLB."

  type    = list(string)
  default = []

  validation {
    condition = (
      length(var.security_group_ids) ==
      length(distinct(var.security_group_ids))
    )

    error_message = "Security group IDs must be unique."
  }
}


variable "target_groups" {
  description = "List of target groups to create for the load balancer."

  type = list(object({
    name        = string
    port        = number
    protocol    = string
    target_type = string

    health_check = optional(object({
      enabled             = optional(bool, true)
      protocol            = optional(string)
      port                = optional(string, "traffic-port")
      path                = optional(string)
      matcher             = optional(string)
      interval            = optional(number, 30)
      timeout             = optional(number, 5)
      healthy_threshold   = optional(number, 3)
      unhealthy_threshold = optional(number, 3)
    }), {})

    targets = optional(list(object({
      target_id         = string
      port              = optional(number)
      availability_zone = optional(string)
    })), [])
  }))

  default = []

  validation {
    condition = (
      length(var.target_groups) ==
      length(distinct([
        for tg in var.target_groups : tg.name
      ]))
    )

    error_message = "Target group names must be unique."
  }

  validation {
    condition = alltrue([
      for tg in var.target_groups :
      length(tg.name) >= 1 &&
      length(tg.name) <= 32 &&
      can(regex("^[A-Za-z0-9]([A-Za-z0-9-]*[A-Za-z0-9])?$", tg.name)) &&
      tg.port >= 1 &&
      tg.port <= 65535
    ])

    error_message = "Target group names must be 1-32 valid characters and ports must be between 1 and 65535."
  }

  validation {
    condition = alltrue([
      for tg in var.target_groups :
      contains(
        ["instance", "ip", "lambda"],
        tg.target_type
      )
    ])

    error_message = "Supported initial target types are instance, ip and lambda."
  }

  validation {
    condition = alltrue([
      for tg in var.target_groups :
      (
        var.load_balancer_type == "application" &&
        contains(["HTTP", "HTTPS"], tg.protocol)
      ) ||
      (
        var.load_balancer_type == "network" &&
        contains(["TCP", "TLS", "UDP", "TCP_UDP"], tg.protocol)
      )
    ])

    error_message = "Protocol must be compatible with the selected ALB or NLB type."
  }

  validation {
    condition = alltrue([
      for tg in var.target_groups :
      (
        var.load_balancer_type == "application"
        ? contains(["instance", "ip", "lambda"], tg.target_type)
        : contains(["instance", "ip"], tg.target_type)
      )
    ])

    error_message = "Lambda target groups are supported only for ALB in this module."
  }

  validation {
    condition = alltrue([
      for tg in var.target_groups :
      (
        tg.target_type != "lambda" ||
        (
          tg.protocol == "HTTP" &&
          length(tg.targets) <= 1 &&
          alltrue([
            for target in tg.targets :
            target.port == null &&
            target.availability_zone == null
          ])
        )
      )
    ])

    error_message = "Lambda target groups require HTTP protocol, at most one target, and no target port or availability zone."
  }

  validation {
    condition = alltrue([
      for tg in var.target_groups :
      (
        tg.health_check.interval >= 5 &&
        tg.health_check.interval <= 300 &&
        tg.health_check.timeout >= 2 &&
        tg.health_check.timeout <= 120 &&
        tg.health_check.healthy_threshold >= 2 &&
        tg.health_check.healthy_threshold <= 10 &&
        tg.health_check.unhealthy_threshold >= 2 &&
        tg.health_check.unhealthy_threshold <= 10
      )
    ])

    error_message = "Health check interval must be 5-300, timeout 2-120, and thresholds 2-10."
  }

  validation {
    condition = alltrue([
      for tg in var.target_groups :
      (
        tg.health_check.protocol == null ||
        (
          var.load_balancer_type == "application"
          ? contains(["HTTP", "HTTPS"], tg.health_check.protocol)
          : contains(["TCP", "HTTP", "HTTPS"], tg.health_check.protocol)
        )
      )
    ])

    error_message = "Health check protocol is incompatible with the selected load balancer type."
  }

  validation {
    condition = alltrue([
      for tg in var.target_groups :
      (
        !contains(["UDP", "TCP_UDP"], tg.protocol) ||
        tg.target_type == "ip"
      )
    ])

    error_message = "UDP and TCP_UDP target groups must use IP targets in this module."
  }
}


variable "listeners" {
  description = "Listener configurations for ALB or NLB."

  type = list(object({
    name              = string
    port              = number
    protocol          = string
    target_group_name = string
    certificate_arn   = optional(string)
    ssl_policy        = optional(string)
  }))

  default = []

  validation {
    condition = alltrue([
      for listener in var.listeners :
      listener.port >= 1 && listener.port <= 65535
    ])
    error_message = "Listener ports must be between 1 and 65535."
  }

  validation {
    condition = length(distinct([
      for listener in var.listeners : listener.name
    ])) == length(var.listeners)
    error_message = "Listener names must be unique."
  }

  validation {
    condition = alltrue([
      for listener in var.listeners :
      contains(["HTTP", "HTTPS", "TCP", "TLS", "UDP", "TCP_UDP"], listener.protocol)
    ])
    error_message = "Listener protocol must be HTTP, HTTPS, TCP, TLS, UDP, or TCP_UDP."
  }

  validation {
    condition = alltrue([
      for listener in var.listeners :
      var.load_balancer_type == "application"
      ? contains(["HTTP", "HTTPS"], listener.protocol)
      : contains(["TCP", "TLS", "UDP", "TCP_UDP"], listener.protocol)
    ])
    error_message = "ALB supports HTTP and HTTPS listeners. NLB supports TCP, TLS, UDP, and TCP_UDP listeners."
  }

  validation {
    condition = alltrue([
      for listener in var.listeners :
      contains(["HTTPS", "TLS"], listener.protocol)
      ? try(
        listener.certificate_arn != null &&
        trimspace(listener.certificate_arn) != "",
        false
      )
      : listener.certificate_arn == null
    ])
    error_message = "HTTPS and TLS listeners require a certificate ARN. Other protocols must not specify one."
  }

  validation {
    condition = alltrue([
      for listener in var.listeners :
      contains(["HTTPS", "TLS"], listener.protocol)
      ? true
      : listener.ssl_policy == null
    ])
    error_message = "SSL policy can only be specified for HTTPS or TLS listeners."
  }
}



variable "listener_rules" {
  description = "ALB listener rules supporting host-based routing, path-based routing, weighted forwarding, redirects, and fixed responses."

  type = list(object({
    name          = string
    listener_name = string
    priority      = number

    host_headers  = optional(list(string), [])
    path_patterns = optional(list(string), [])

    action = optional(object({
      type = optional(string, "forward")

      target_groups = optional(list(object({
        name   = string
        weight = optional(number, 1)
      })), [])

      redirect = optional(object({
        protocol    = optional(string)
        port        = optional(string)
        host        = optional(string)
        path        = optional(string)
        query       = optional(string)
        status_code = string
      }))

      fixed_response = optional(object({
        content_type = string
        message_body = optional(string)
        status_code  = string
      }))
    }), {})
  }))

  default = []

  validation {
    condition = length(distinct([
      for rule in var.listener_rules : rule.name
    ])) == length(var.listener_rules)

    error_message = "Listener rule names must be unique."
  }

  validation {
    condition = alltrue([
      for rule in var.listener_rules :
      rule.priority >= 1 && rule.priority <= 50000
    ])

    error_message = "Listener rule priority must be between 1 and 50000."
  }

  validation {
    condition = length(distinct([
      for rule in var.listener_rules :
      "${rule.listener_name}-${rule.priority}"
    ])) == length(var.listener_rules)

    error_message = "Listener rule priorities must be unique for each listener."
  }

  validation {
    condition = alltrue([
      for rule in var.listener_rules :
      length(rule.host_headers) > 0 || length(rule.path_patterns) > 0
    ])

    error_message = "Each listener rule must contain at least one host header or path pattern."
  }

  validation {
    condition = alltrue([
      for rule in var.listener_rules :
      alltrue([
        for host in rule.host_headers : trimspace(host) != ""
      ]) &&
      alltrue([
        for path in rule.path_patterns : trimspace(path) != ""
      ])
    ])

    error_message = "Host headers and path patterns cannot contain empty values."
  }

  validation {
    condition = alltrue([
      for rule in var.listener_rules :
      contains(["forward", "redirect", "fixed-response"], rule.action.type)
    ])

    error_message = "Action type must be forward, redirect, or fixed-response."
  }

  validation {
    condition = alltrue([
      for rule in var.listener_rules :
      rule.action.type != "forward" ||
      (
        length(rule.action.target_groups) >= 1 &&
        length(rule.action.target_groups) <= 5
      )
    ])

    error_message = "Forward actions must specify between 1 and 5 target groups."
  }

  validation {
    condition = alltrue([
      for rule in var.listener_rules :
      rule.action.type != "forward" ||
      length(distinct([
        for tg in rule.action.target_groups : tg.name
      ])) == length(rule.action.target_groups)
    ])

    error_message = "A target group cannot be repeated in the same forward action."
  }

  validation {
    condition = alltrue([
      for rule in var.listener_rules :
      rule.action.type != "forward" ||
      (
        alltrue([
          for tg in rule.action.target_groups :
          tg.weight >= 0 && tg.weight <= 999
        ]) &&
        sum([
          for tg in rule.action.target_groups : tg.weight
        ]) > 0
      )
    ])

    error_message = "Forward target group weights must be between 0 and 999, with a total weight greater than zero."
  }


  validation {
    condition = alltrue([
      for rule in var.listener_rules :
      try(
        rule.action.type != "redirect" ||
        (
          rule.action.redirect != null &&
          contains(
            ["HTTP_301", "HTTP_302"],
            rule.action.redirect.status_code
          )
        ),
        false
      )
    ])

    error_message = "Redirect actions require redirect configuration and status code HTTP_301 or HTTP_302."
  }



  validation {
    condition = alltrue([
      for rule in var.listener_rules :
      try(
        rule.action.type != "fixed-response" ||
        (
          rule.action.fixed_response != null &&
          contains(
            [
              "text/plain",
              "text/css",
              "text/html",
              "application/javascript",
              "application/json"
            ],
            rule.action.fixed_response.content_type
          ) &&
          can(tonumber(rule.action.fixed_response.status_code)) &&
          tonumber(rule.action.fixed_response.status_code) >= 200 &&
          tonumber(rule.action.fixed_response.status_code) <= 599
        ),
        false
      )
    ])

    error_message = "Fixed responses require a supported content type and a numeric HTTP status code between 200 and 599."
  }


  validation {
    condition = (
      length(var.listener_rules) == 0 ||
      (
        var.load_balancer_mode == "create" &&
        var.load_balancer_type == "application"
      )
    )

    error_message = "Listener rules are supported only when creating an Application Load Balancer."
  }
}
