variable "project" { type = string }
variable "environment" {
  type = string
  validation {
    condition     = contains(["dev", "test", "demo"], var.environment)
    error_message = "Environment must be one of: dev, test, demo (non-production only)."
  }
}
variable "instance_type" { type = string }
variable "subnet_id" { type = string }
variable "sg_id" { type = string }
variable "schedule" { type = string }
variable "start_at" { type = string }
variable "stop_at" { type = string }
variable "timezone" { type = string }
variable "expires_at" { type = string }
variable "auto_destroy" { type = bool }
variable "destroy_approved" { type = bool }
variable "owner" { type = string }
variable "ami_id" { type = string }

resource "aws_instance" "this" {
  ami                    = var.ami_id
  instance_type          = var.instance_type
  subnet_id              = var.subnet_id
  vpc_security_group_ids = [var.sg_id]

  tags = {
    Project         = var.project
    Environment     = var.environment
    Schedule        = var.schedule
    StartAt         = var.start_at
    StopAt          = var.stop_at
    Timezone        = var.timezone
    ExpiresAt       = var.expires_at
    AutoDestroy     = tostring(var.auto_destroy)
    DestroyApproved = tostring(var.destroy_approved)
    Owner           = var.owner
    ManagedBy       = "Terraform"
    Name            = "${var.project}-${var.environment}-instance"
  }
}

output "instance_id" { value = aws_instance.this.id }
output "public_ip" { value = aws_instance.this.public_ip }
output "private_ip" { value = aws_instance.this.private_ip }
