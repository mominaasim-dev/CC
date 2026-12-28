#!/usr/bin/env bash
set -euo pipefail
echo "=== Lifecycle report $(date -u +%Y-%m-%dT%H:%M:%SZ) ==="
cd ~/CC/Projects/Project-4-ec2-cost-control-manager/terraform
terraform workspace list
aws ec2 describe-instances --region ap-southeast-1 \
  --filters "Name=tag:Project,Values=project4" \
  --query 'Reservations[].Instances[].{ID:InstanceId,Env:Tags[?Key==`Environment`]|[0].Value,State:State.Name}' \
  --output table
