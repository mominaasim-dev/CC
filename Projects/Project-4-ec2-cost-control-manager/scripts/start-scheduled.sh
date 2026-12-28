#!/usr/bin/env bash
set -euo pipefail
PROJECT="project4"
REGION="${AWS_REGION:-ap-southeast-1}"
DRY_RUN=false
[[ "${1:-}" == "--dry-run" ]] && DRY_RUN=true
LOCK="/tmp/p4-start.lock"
exec 9>"$LOCK"
flock -n 9 || { echo "Refused: another start-scheduled run active"; exit 1; }

TARGETS=$(aws ec2 describe-instances --region "$REGION" \
  --filters "Name=tag:Project,Values=$PROJECT" \
            "Name=instance-state-name,Values=stopped" \
  --query 'Reservations[].Instances[].{ID:InstanceId,Env:Tags[?Key==`Environment`]|[0].Value,StartAt:Tags[?Key==`StartAt`]|[0].Value,StopAt:Tags[?Key==`StopAt`]|[0].Value,TZ:Tags[?Key==`Timezone`]|[0].Value}' \
  --output json)

if [[ "$TARGETS" == "[]" || -z "$TARGETS" ]]; then
  echo "No stopped targets found. Refusing."
  exit 0
fi

echo "$TARGETS" | jq -c '.[]' | while read -r row; do
  ID=$(echo "$row" | jq -r .ID)
  ENV=$(echo "$row" | jq -r .Env)
  START=$(echo "$row" | jq -r .StartAt)
  TZ=$(echo "$row" | jq -r .TZ)

  [[ "$ENV" == "production" ]] && { echo "Refused production $ID"; continue; }
  [[ -z "$START" || "$START" == "null" || -z "$TZ" || "$TZ" == "null" ]] && { echo "Missing schedule tags for $ID; skipping"; continue; }

  LOCAL_TIME=$(TZ="$TZ" date +%H:%M)
  if [[ "$LOCAL_TIME" == "$START" ]]; then
    if $DRY_RUN; then
      echo "[DRY-RUN] Would start $ENV $ID at $START ($TZ)"
    else
      aws ec2 start-instances --region "$REGION" --instance-ids "$ID" >/dev/null
      echo "Started $ENV $ID"
    fi
  else
    echo "Skip $ENV $ID: local $LOCAL_TIME != start $START"
  fi
done
