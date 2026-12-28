#!/usr/bin/env bash
BACKENDS=("10.0.10.76" "10.0.10.32" "10.0.10.14")
LOG="/var/log/backend-health.log"

for ip in "${BACKENDS[@]}"; do
  if curl -fsS --max-time 3 "http://$ip/" > /dev/null; then
    echo "$(date -u '+%Y-%m-%d %H:%M:%S UTC') $ip OK" | sudo tee -a "$LOG"
  else
    echo "$(date -u '+%Y-%m-%d %H:%M:%S UTC') $ip FAILED" | sudo tee -a "$LOG"
  fi
done
