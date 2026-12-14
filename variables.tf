variable "name" {
  type        = string
  description = "Name for the VPC. Used as the Name tag on the VPC and as the prefix for every resource the module creates (e.g. <name>-igw, <name>-public-rt)."

  validation {
    condition     = length(trimspace(var.name)) > 0
    error_message = "name must not be empty."
  }
}

variable "tags" {
  type        = map(string)
  description = "Tags to add to every resource the module creates. A Name key here is ignored; the module sets Name from var.name."
  default     = {}
}

variable "cidr_block" {
  type        = string
  description = "CIDR block for the VPC"

  validation {
    condition     = can(cidrhost(var.cidr_block, 0))
    error_message = "Must be a valid CIDR block (e.g., 10.0.0.0/16)."
  }
}

variable "public_subnet_count" {
  type        = number
  description = "Number of public subnets (/20, 4096 IPs each). Minimum 3, distributed across AZs. Used for ALB, NAT GW, bastion."
  default     = null # Will use number of available AZs (minimum 3)

  validation {
    condition     = var.public_subnet_count == null || var.public_subnet_count >= 3
    error_message = "public_subnet_count must be at least 3."
  }
}

variable "private_subnet_count" {
  type        = number
  description = "Number of private subnets (/19, 8192 IPs each). Minimum 3, distributed across AZs. Used for EKS nodes, ECS, apps."
  default     = null # Will use number of available AZs (minimum 3)

  validation {
    condition     = var.private_subnet_count == null || var.private_subnet_count >= 3
    error_message = "private_subnet_count must be at least 3."
  }
}

variable "isolated_subnet_count" {
  type        = number
  description = "Number of isolated subnets (/21, 2048 IPs each). Minimum 3, distributed across AZs. Used for RDS, ElastiCache."
  default     = null # Will use number of available AZs (minimum 3)

  validation {
    condition     = var.isolated_subnet_count == null || var.isolated_subnet_count >= 3
    error_message = "isolated_subnet_count must be at least 3."
  }
}

variable "nat_gateway_mode" {
  type        = string
  description = "NAT Gateway mode: 'regional' (single HA NAT, cost-optimized), 'per-az' (one NAT per AZ, maximum resilience), or 'none' (no NAT gateway or Elastic IP; private subnets get no internet route)."
  default     = "regional"

  validation {
    condition     = contains(["regional", "per-az", "none"], var.nat_gateway_mode)
    error_message = "nat_gateway_mode must be 'regional', 'per-az', or 'none'."
  }
}

variable "check_cidr_overlap" {
  type        = bool
  description = "Fail if cidr_block overlaps the CIDR (primary or secondary) of any other VPC in the same account and region. Overlapping VPCs cannot be peered or routed to each other through a Transit Gateway."
  default     = true
}
