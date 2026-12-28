variable "aws_region" {
  description = "AWS region for the assignment stack"
  type        = string
  default     = "ap-southeast-1"
}

variable "availability_zone" {
  description = "Availability Zone for the public subnet and EC2 instances"
  type        = string
  default     = "ap-southeast-1a"
}

variable "ami_id" {
  description = "Amazon Linux 2023 x86-64 AMI ID in the configured region"
  type        = string
}

variable "vpc_cidr_block" {
  description = "CIDR block for the assignment VPC"
  type        = string
  default     = "10.0.0.0/16"

  validation {
    condition     = can(cidrhost(var.vpc_cidr_block, 0))
    error_message = "vpc_cidr_block must be a valid IPv4 CIDR block."
  }
}
variable "subnet_cidr_block" {
  description = "CIDR block for the public subnet (must be within vpc_cidr_block)"
  type        = string
  default     = "10.0.10.0/24"

  validation {
    condition = (
      can(cidrhost(var.subnet_cidr_block, 0)) &&
      can(cidrhost(var.vpc_cidr_block, 0)) &&
      tonumber(split("/", var.subnet_cidr_block)[1]) >= tonumber(split("/", var.vpc_cidr_block)[1])
    )
    error_message = "subnet_cidr_block must be a valid IPv4 CIDR within vpc_cidr_block."
  }
}

variable "env_prefix" {
  description = "Unique prefix for naming and tagging assignment resources"
  type        = string
}

variable "instance_type" {
  description = "EC2 instance type for all four instances"
  type        = string
  default     = "t3.micro"
}

variable "public_key" {
  description = "Path to the SSH public key used for the EC2 key pairs"
  type        = string
  default     = "~/.ssh/id_ed25519.pub"
}
variable "backend_servers" {
  description = "Apache backend definitions with distinct names web-1, web-2, web-3"
  type = list(object({
    name        = string
    suffix      = string
    script_path = string
  }))
  default = [
    { name = "web-1", suffix = "1", script_path = "scripts/apache-setup.sh" },
    { name = "web-2", suffix = "2", script_path = "scripts/apache-setup.sh" },
    { name = "web-3", suffix = "3", script_path = "scripts/apache-setup.sh" }
  ]

  validation {
    condition = (
      length(var.backend_servers) == 3 &&
      length(distinct([for s in var.backend_servers : s.name])) == 3 &&
      contains([for s in var.backend_servers : s.name], "web-1") &&
      contains([for s in var.backend_servers : s.name], "web-2") &&
      contains([for s in var.backend_servers : s.name], "web-3")
    )
    error_message = "backend_servers must contain exactly three entries named web-1, web-2, and web-3."
  }
}
