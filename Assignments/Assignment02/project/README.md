# Assignment 02: Multi-Tier Web Stack with Terraform and Nginx

## Architecture Overview
- Root VPC (`aws_vpc.myapp_vpc`) in `main.tf` with DNS support and hostnames enabled.
- Networking module: public subnet (`ap-southeast-1a`), Internet Gateway, main route table (`0.0.0.0/0` to IGW).
- Security module: Nginx SG (SSH my IP, 80/443 public) and Backend SG (SSH my IP, port 80 from Nginx SG only).
- Webserver module: 1 Nginx proxy + 3 Apache backends (`web-1`, `web-2`, `web-3` backup) on Amazon Linux 2023 with IMDSv2.
- Nginx terminates HTTPS (self-signed cert), load-balances web-1/web-2, fails over to web-3, caches responses, adds security headers, custom 404/502/503 pages, rate limiting (429), and HTTP-to-HTTPS redirect.

## Prerequisites
AWS account in ap-southeast-1, Terraform >= 1.5, AWS CLI v2, SSH key at `~/.ssh/id_ed25519.pub`.

## Deployment
- terraform init
- terraform fmt -recursive
- terraform validate
- terraform plan -out=assignment02.tfplan
- terraform apply assignment02.tfplan

## Module Inputs & Outputs
- networking: vpc_id, default_route_table_id, subnet_cidr_block, availability_zone, env_prefix -> vpc_id, subnet_id, igw_id, route_table_id.
- security: vpc_id, env_prefix, my_ip -> nginx_sg_id, backend_sg_id.
- webserver: env_prefix, instance_name, instance_type, ami_id, availability_zone, subnet_id, security_group_id, public_key, script_path, instance_suffix, common_tags -> instance_id, public_ip, private_ip.

## Security Group Rules
| SG | Inbound | Outbound |
|---|---|---|
| Nginx | SSH/32 my IP, 80 & 443 from 0.0.0.0/0 | All |
| Backend | SSH/32 my IP, 80 only from Nginx SG ID | All |

## Backend Configuration
Private IPs in Nginx upstream:
- web-1: 10.0.10.76:80
- web-2: 10.0.10.32:80
- web-3 (backup): 10.0.10.14:80 backup

## Tests Performed
- HTTPS health check with lab cert (Nginx is healthy).
- Round-robin load balancing across web-1 and web-2.
- Cache MISS then HIT on repeated URL.
- Failover: stop web-1 -> web-2 serves; stop web-2 -> web-3 backup serves; restore both primaries.
- Custom 404/502 pages, 429 rate limiting, backend health-check script.

## Log Locations
- Nginx access: /var/log/nginx/access.log
- Nginx error: /var/log/nginx/error.log
- Health check: /var/log/backend-health.log

## Troubleshooting
- 502: check nginx -t, backend SG port 80 from Nginx SG, and httpd active.
- HTTPS mismatch: re-copy selfsigned.crt from the current Nginx instance over SSH.
- Cache not HIT: repeat identical host and query string.

## Limitation
Single Nginx proxy in one Availability Zone is a single point of failure. Production uses multiple proxies across AZs behind an ALB.
