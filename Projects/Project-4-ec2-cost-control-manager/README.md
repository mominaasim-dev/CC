# Project 4 – Scheduled EC2 Cost-Control and Resource Lifecycle Manager

Tag-controlled EC2 lifecycle automation with a near-real-time Nginx dashboard.

## 1. Overview
Three non-production EC2 environments (`dev`, `test`, `demo`) are provisioned with Terraform workspaces.
Bash + AWS CLI scripts check schedules every minute via cron, start/stop only tagged non-production instances,
and destroy an expired workspace only when `AutoDestroy=true`, `DestroyApproved=true`, expiry has passed,
and the exact non-production workspace is selected. A static Nginx dashboard polls
`dashboard/data/status.json` every 30 seconds while JavaScript countdowns tick every second.

## 2. Architecture
- Browser -> Nginx (port 80) -> static dashboard (`index.html`, `app.js`, `styles.css`)
- Browser fetches `/data/status.json` every 30s (Cache-Control: no-store)
- `scripts/generate-status.sh` -> AWS CLI -> writes `status.json` atomically (tmp + validate + mv)
- Cron (`* * * * *`) -> `start-scheduled.sh`, `stop-scheduled.sh`, `destroy-expired.sh`, `generate-status.sh`
- Terraform workspaces `dev`, `test`, `demo` each isolate VPC/subnet/SG + EC2 with required tags
- Production control entry documented in `docs/production-control.md` and excluded by scripts

## 3. Prerequisites
Ubuntu 22.04 controller; Terraform >= 1.5; AWS CLI v2; git; gh; jq; tree; nginx; cron;
AWS credentials configured (`aws configure`, region `ap-southeast-1`); GitHub CLI logged in.

## 4. Deployment Sequence
git clone https://github.com/mominaasim-dev/CC.git
cd CC/Projects/Project-4-ec2-cost-control-manager
cd terraform
terraform init
terraform workspace new dev  && terraform workspace select dev  && terraform apply -auto-approve
terraform workspace new test && terraform workspace select test && terraform apply -auto-approve
terraform workspace new demo && terraform workspace select demo && terraform apply -auto-approve
cd ..
./scripts/generate-status.sh
sudo nginx -t && sudo systemctl restart nginx

Open http://<controller-ip>/ in browser.

## 5. Terraform Workspaces, Tags, Outputs, State
Workspaces: dev, test, demo. Each has isolated state in `terraform.tfstate.d/<ws>/terraform.tfstate`.
Region: `ap-southeast-1` (provider in `terraform/versions.tf`).
Tags on every EC2 instance: Project, Environment, Schedule, StartAt, StopAt, Timezone, ExpiresAt,
AutoDestroy, DestroyApproved, Owner, ManagedBy.
Outputs: environment, workspace, instance_id, public_ip, schedule, start_at, stop_at, timezone,
expires_at, auto_destroy, destroy_approved.
State files and tfvars are git-ignored.

## 6. Dashboard
Static HTML/CSS/JS served by Nginx from `dashboard/`. `app.js` fetches `/data/status.json` every 30s
with cache no-store and updates visible countdowns every 1s. Fields per environment: name, instance_id,
state, schedule, start/stop, next action, scheduled time, live countdown, expires_at, destruction status,
last action result, last refresh. Schema example at `dashboard/data/status.json.example`.

## 7. Timezone, Schedule, ISO 8601
Documented timezone: `Asia/Karachi` (+05:00). StartAt/StopAt are 24-hour HH:MM in that timezone.
ExpiresAt is ISO 8601 (e.g. 2026-12-31T23:59:59+05:00). generated_at and last_refresh are UTC ISO 8601.

## 8. Lifecycle + Safe Destruction Workflow
- `list-targets.sh`: lists project-tagged instances and tags.
- `start-scheduled.sh [--dry-run]`: starts stopped instances when local HH:MM == StartAt; refuses production.
- `stop-scheduled.sh [--dry-run]`: stops running instances when local HH:MM == StopAt; refuses production.
- `destroy-expired.sh [--apply]`: defaults to DRY-RUN. Requires env in {dev,test,demo}, AutoDestroy=true,
  DestroyApproved=true, current time >= ExpiresAt. With --apply: terraform workspace select <env>,
  terraform plan -destroy -out=/tmp/<env>-destroy.tfplan, terraform apply that plan.
- Never uses aws ec2 terminate-instances. Lock files (flock) prevent overlapping cron runs.

## 9. Cron Entries (evaluate every minute)
* * * * * /home/mominaasim-dev/CC/Projects/Project-4-ec2-cost-control-manager/scripts/start-scheduled.sh >> /home/mominaasim-dev/CC/Projects/Project-4-ec2-cost-control-manager/logs/cron.log 2>&1
* * * * * /home/mominaasim-dev/CC/Projects/Project-4-ec2-cost-control-manager/scripts/stop-scheduled.sh >> /home/mominaasim-dev/CC/Projects/Project-4-ec2-cost-control-manager/logs/cron.log 2>&1
* * * * * /home/mominaasim-dev/CC/Projects/Project-4-ec2-cost-control-manager/scripts/destroy-expired.sh >> /home/mominaasim-dev/CC/Projects/Project-4-ec2-cost-control-manager/logs/cron.log 2>&1
* * * * * /home/mominaasim-dev/CC/Projects/Project-4-ec2-cost-control-manager/scripts/generate-status.sh >> /home/mominaasim-dev/CC/Projects/Project-4-ec2-cost-control-manager/logs/cron.log 2>&1

Cron runs destroy-expired.sh in dry-run only. Real destruction requires explicit --apply.

## 10. Verification & Screenshots
All evidence files live in `screenshots/` (Parts 1–5, exact names).

## 11. Security & Production Safeguards
- All scripts refuse Environment=production.
- destroy-expired.sh fails closed when any tag is missing.
- Destruction only via exact Terraform workspace; no broad AWS terminate command.
- Credentials never committed; .gitignore excludes .terraform/, *.tfstate, terraform.tfvars, keys, .env.
- status.json written via tmp + python3 json validation + atomic mv.

## 12. Troubleshooting / Rollback
- nginx -t before reload; curl -I http://localhost/
- stale dashboard: run generate-status.sh and hard refresh
- cron not firing: systemctl status cron; crontab -l
- rollback single env: terraform workspace select <ws>; terraform apply -auto-approve

## 13. Cost-Control & Final Cleanup
1) crontab -r
2) terraform workspace select dev && terraform destroy -auto-approve
3) terraform workspace select test && terraform destroy -auto-approve
4) verify: aws ec2 describe-instances --region ap-southeast-1 --filters "Name=tag:Project,Values=project4" --query 'Reservations[].Instances[].InstanceId' --output text (must be empty)
