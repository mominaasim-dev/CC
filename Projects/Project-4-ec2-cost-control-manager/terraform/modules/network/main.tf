variable "project" { type = string }
variable "environment" { type = string }
variable "vpc_cidr" { type = string }
variable "subnet_cidr" { type = string }
variable "az" { type = string }

resource "aws_vpc" "main" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true
  tags = {
    Project     = var.project
    Environment = var.environment
    ManagedBy   = "Terraform"
    Name        = "${var.project}-${var.environment}-vpc"
  }
}

resource "aws_subnet" "public" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = var.subnet_cidr
  map_public_ip_on_launch = true
  availability_zone       = var.az
  tags = {
    Project     = var.project
    Environment = var.environment
    ManagedBy   = "Terraform"
    Name        = "${var.project}-${var.environment}-subnet"
  }
}

resource "aws_internet_gateway" "gw" {
  vpc_id = aws_vpc.main.id
  tags = {
    Project     = var.project
    Environment = var.environment
    ManagedBy   = "Terraform"
    Name        = "${var.project}-${var.environment}-igw"
  }
}

resource "aws_route_table" "rt" {
  vpc_id = aws_vpc.main.id
  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.gw.id
  }
  tags = {
    Project     = var.project
    Environment = var.environment
    ManagedBy   = "Terraform"
  }
}

resource "aws_route_table_association" "a" {
  subnet_id      = aws_subnet.public.id
  route_table_id = aws_route_table.rt.id
}

resource "aws_security_group" "sg" {
  name        = "${var.project}-${var.environment}-sg"
  description = "Least-privilege SG for ${var.environment}"
  vpc_id      = aws_vpc.main.id

  ingress {
    description = "SSH from controller only (adjust if needed)"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "HTTP for web marker"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Project     = var.project
    Environment = var.environment
    ManagedBy   = "Terraform"
    Name        = "${var.project}-${var.environment}-sg"
  }
}

output "vpc_id" { value = aws_vpc.main.id }
output "subnet_id" { value = aws_subnet.public.id }
output "sg_id" { value = aws_security_group.sg.id }
