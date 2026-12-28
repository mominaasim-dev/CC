# Project 4 – Scheduled EC2 Cost-Control and Resource Lifecycle Manager

Tag-controlled EC2 lifecycle automation with a near-real-time Nginx dashboard.

## Directories
- terraform/ – modules (network, instances) and workspace roots (dev, test, demo)
- ansible/ – web_marker role
- dashboard/ – static dashboard + data/status.json.example
- scripts/ – list-targets.sh, start-scheduled.sh, stop-scheduled.sh, destroy-expired.sh, generate-status.sh, lifecycle-report.sh
- logs/ – sanitized audit output (ignored)
- screenshots/ – evidence
- docs/ – notes
- report/ – final report
