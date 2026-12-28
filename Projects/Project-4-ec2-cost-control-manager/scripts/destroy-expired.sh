#!/usr/bin/env bash
set -euo pipefail
PROJECT="project4"
REGION="${AWS_REGION:-ap-southeast-1}"
DRY_RUN=true
[[ "${1:-}" == "--apply" ]] && DRY_RUN=false
LOCK="/tmp/p4-destroy.lock"
exec 9>"$LOCK"
flock -n 9 || { echo "Refused: another destroy run active"; exit 1; }

TARGETS=$(aws ec2 describe-instances --region "$REGION" \
  --filters "Name=tag:Project,Values=$PROJECT" \
            "Name=instance-state-name,Values=pending,running,stopping,stopped" \
  --query 'Reservations[].Instances[].{ID:InstanceId,Env:Tags[?Key==`Environment`]|[0].Value,ExpiresAt:Tags[?Key==`ExpiresAt`]|[0].Value,AutoDestroy:Tags[?Key==`AutoDestroy`]|[0].Value,DestroyApproved:Tags[?Key==`DestroyApproved`]|[0].Value}' \
  --output json)

echo "$TARGETS" | jq -c '.[]' | while read -r row; do
  ID=$(echo "$row" | jq -r .ID)
  ENV=$(echo "$row" | jq -r .Env)
  EXP=$(echo "$row" | jq -r .ExpiresAt)
  AUTO=$(echo "$row" | jq -r .AutoDestroy)
  APP=$(echo "$row" | jq -r .DestroyApproved)

  if [[ "$ENV" == "production" ]]; then echo "Protected: production $ID"; continue; fi
  if [[ "$AUTO" != "true" ]]; then echo "Not eligible (AutoDestroy=$AUTO): $ENV $ID"; continue; fi
  if [[ "$APP" != "true" ]]; then echo "Awaiting approval (DestroyApproved=$APP): $ENV $ID"; continue; fi
  if [[ -z "$EXP" || "$EXP" == "null" ]]; then echo "No expiry: $ENV $ID"; continue; fi

  EXP_EPOCH=$(date -d "$EXP" +%s)
  NOW_EPOCH=$(date +%s)
  if (( NOW_EPOCH < EXP_EPOCH )); then
    echo "Not expired yet ($EXP): $ENV $ID"; continue
  fi

  if [[ ! "$ENV" =~ ^(dev|test|demo)$ ]]; then
    echo "Refused unknown workspace/environment '$ENV' for $ID"; continue
  fi

  if $DRY_RUN; then
    echo "[DRY-RUN] Eligible for destruction: env=$ENV id=$ID workspace=$ENV expires=$EXP"
    echo "[DRY-RUN] Would run: terraform workspace select $ENV && terraform plan -destroy -out=$ENV.tfplan && terraform apply $ENV.tfplan"
  else
    cd ~/CC/Projects/Project-4-ec2-cost-control-manager/terraform
    terraform workspace select "$ENV"
    terraform plan -destroy -out="/tmp/${ENV}-destroy.tfplan"
    terraform apply -auto-approve "/tmp/${ENV}-destroy.tfplan"
    rm -f "/tmp/${ENV}-destroy.tfplan"
    echo "Destroyed workspace $ENV ($ID)"
  fi
done
