#!/usr/bin/env bash
set -euo pipefail
PROJECT="project4"
REGION="${AWS_REGION:-ap-southeast-1}"
TZ_NAME="Asia/Karachi"
BASE="$HOME/CC/Projects/Project-4-ec2-cost-control-manager"
OUT="$BASE/dashboard/data/status.json"
TMP="${OUT}.tmp.$$"
HISTORY="$BASE/logs/destroyed-history.json"

mkdir -p "$(dirname "$OUT")" "$(dirname "$HISTORY")"
NOW_ISO=$(date -u +%Y-%m-%dT%H:%M:%SZ)

TARGETS=$(aws ec2 describe-instances --region "$REGION" \
  --filters "Name=tag:Project,Values=$PROJECT" \
  --query 'Reservations[].Instances[].{ID:InstanceId,Env:Tags[?Key==`Environment`]|[0].Value,State:State.Name,Schedule:Tags[?Key==`Schedule`]|[0].Value,StartAt:Tags[?Key==`StartAt`]|[0].Value,StopAt:Tags[?Key==`StopAt`]|[0].Value,TZ:Tags[?Key==`Timezone`]|[0].Value,ExpiresAt:Tags[?Key==`ExpiresAt`]|[0].Value,AutoDestroy:Tags[?Key==`AutoDestroy`]|[0].Value,DestroyApproved:Tags[?Key==`DestroyApproved`]|[0].Value,Owner:Tags[?Key==`Owner`]|[0].Value}' \
  --output json)

ENVS=$(echo "$TARGETS" | jq --arg now "$NOW_ISO" '
  map({
    environment: .Env,
    instance_id: .ID,
    current_state: (.State // "unknown"),
    schedule: .Schedule,
    start_at: .StartAt,
    stop_at: .StopAt,
    timezone: .TZ,
    expires_at: .ExpiresAt,
    auto_destroy: .AutoDestroy,
    destroy_approved: .DestroyApproved,
    owner: .Owner,
    last_action_result: "ok",
    last_refresh: $now
  })
')

cat > "$TMP" <<JSON
{
  "generated_at": "$NOW_ISO",
  "timezone": "$TZ_NAME",
  "environments": $ENVS
}
JSON

python3 -c "import json,sys; json.load(open('$TMP'))" || { echo "Invalid JSON"; rm -f "$TMP"; exit 1; }
mv "$TMP" "$OUT"
echo "status.json written atomically: $OUT"
