# Runbook: tasks stopping or restarting

1. `aws ecs describe-services` for events, then `describe-tasks` for the
   stopped reason (stopped tasks are kept for about an hour).
2. Image pull errors: image tag, NAT route, execution role.
3. Secret errors: execution role policy and the secret ARN.
4. Exit code 137: out of memory. Raise memory or fix the leak.
5. Health check failures: port, path, security group, grace period.
