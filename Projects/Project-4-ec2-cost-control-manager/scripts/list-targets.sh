#!/usr/bin/env bash
set -euo pipefail
PROJECT="project4"
REGION="${AWS_REGION:-ap-southeast-1}"

echo "=== list-targets.sh ($(date -u +%Y-%m-%dT%H:%M:%SZ)) ==="
aws ec2 describe-instances --region "$REGION" \
  --filters "Name=tag:Project,Values=$PROJECT" \
            "Name=instance-state-name,Values=pending,running,stopping,stopped" \
  --query 'Reservations[].Instances[].{ID:InstanceId,Env:Tags[?Key==`Environment`]|[0].Value,State:State.Name,Schedule:Tags[?Key==`Schedule`]|[0].Value,StartAt:Tags[?Key==`StartAt`]|[0].Value,StopAt:Tags[?Key==`StopAt`]|[0].Value,ExpiresAt:Tags[?Key==`ExpiresAt`]|[0].Value,AutoDestroy:Tags[?Key==`AutoDestroy`]|[0].Value,DestroyApproved:Tags[?Key==`DestroyApproved`]|[0].Value}' \
  --output table
