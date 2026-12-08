/*
########## ALB Examples ##################
# --------------------------------------------------
# Load Balancer Configuration
# --------------------------------------------------

load_balancer_mode = "create"

load_balancer_name = "demo-application-alb"

# application = ALB
# network     = NLB
load_balancer_type = "application"

existing_load_balancer_name = null

internal = false

# --------------------------------------------------
# Existing Networking Resources
# --------------------------------------------------

# ALB requires at least two subnets in different AZs.
subnet_ids = [
  "subnet-082523df09ca74185",
  "subnet-072ce95fb914f0837"
]

# Existing security group IDs.
# This module will not create or modify security groups.
security_group_ids = [
  "sg-01373aeba363e5ab0"
]

# --------------------------------------------------
# Load Balancer Settings
# --------------------------------------------------

enable_deletion_protection = false

enable_cross_zone_load_balancing = true

ip_address_type = "ipv4"

# --------------------------------------------------
# Access Logging
# --------------------------------------------------

# --------------------------------------------------
# Target Groups
# --------------------------------------------------

target_groups = [
  {
    name        = "demo-web-tg"
    port        = 80
    protocol    = "HTTP"
    target_type = "instance"

    health_check = {
      enabled             = true
      protocol            = "HTTP"
      port                = "traffic-port"
      path                = "/"
      matcher             = "200"
      interval            = 30
      timeout             = 5
      healthy_threshold   = 3
      unhealthy_threshold = 3
    }

    # Optional target registration.
    # Keep empty to create the target group without registering targets.
    targets = []
  },

  {
    name        = "demo-app-tg"
    port        = 8080
    protocol    = "HTTP"
    target_type = "ip"

    health_check = {
      enabled             = true
      protocol            = "HTTP"
      port                = "traffic-port"
      path                = "/health"
      matcher             = "200-399"
      interval            = 30
      timeout             = 5
      healthy_threshold   = 3
      unhealthy_threshold = 3
    }

    # Example IP target registrations.
    # Replace these with reachable target IP addresses.
    targets = [
      {
        target_id = "10.0.10.25"
        port      = 8080
      },
      {
        target_id = "10.0.20.25"
        port      = 8080
      }
    ]
  }
]

# --------------------------------------------------
# Resource Tags
# --------------------------------------------------

additional_tags = {
  Environment = "Development"
  Project     = "ALB-NLB-Module"
  ManagedBy   = "Terraform"
  Owner       = "CloudOps"
}


listeners = [
  {
    name              = "http-listener"
    port              = 80
    protocol          = "HTTP"
    target_group_name = "demo-web-tg"
  }
]


listener_rules = [
  {
    name          = "application-routing"
    listener_name = "http-listener"
    priority      = 100

    host_headers = [
      "app.example.com"
    ]

    path_patterns = [
      "/api/*"
    ]

    action = {
      type = "forward"

      target_groups = [
        {
          name   = "demo-app-tg"
          weight = 80
        },
        {
          name   = "demo-web-tg"
          weight = 20
        }
      ]
    }
  }
]


enable_access_logs = true

access_logs_bucket = "terraform-s3-poc-static"

access_logs_prefix = "alb-access-logs"

*/


load_balancer_mode = "create"
load_balancer_name = "demo-network-nlb"
load_balancer_type = "network"

existing_load_balancer_name = null

internal = false

subnet_ids = [
  "subnet-082523df09ca74185",
  "subnet-072ce95fb914f0837"
]

security_group_ids = ["sg-01373aeba363e5ab0"]

enable_deletion_protection       = false
enable_cross_zone_load_balancing = true
ip_address_type                  = "ipv4"


target_groups = [
  {
    name        = "demo-nlb-tcp-udp-tg"
    port        = 53
    protocol    = "TCP_UDP"
    target_type = "ip"

    health_check = {
      enabled  = true
      protocol = "TCP"
      port     = "traffic-port"
      interval = 30
    }

    targets = []
  }
]

listeners = [
  {
    name              = "tcp-udp-listener"
    port              = 53
    protocol          = "TCP_UDP"
    target_group_name = "demo-nlb-tcp-udp-tg"
  }
]

additional_tags = {
  Environment = "Development"
  Project     = "ALB-NLB-Module"
  Owner       = "CloudOps"
}
