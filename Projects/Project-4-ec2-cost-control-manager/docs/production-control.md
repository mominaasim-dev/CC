# Production Control Entry (Protected)

This is a documented control entry used to prove lifecycle exclusion rules.

- Environment: `production`
- Tag: `Environment=production`
- Behavior: ALL lifecycle scripts (`start-scheduled.sh`, `stop-scheduled.sh`, `destroy-expired.sh`)
  must refuse any target with `Environment=production`, regardless of schedule or expiry tags.

The production control entry is NOT provisioned as a Terraform-managed instance in `dev`, `test`, or `demo`
workspaces. It is modeled so that tag-filter tests can assert production exclusion.
