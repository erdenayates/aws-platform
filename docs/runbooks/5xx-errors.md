# Runbook: 5xx errors or SLO burn alert

1. **Scope.** Dashboard: are errors from the load balancer (`ELB_5XX`) or the
   application (`Target_5XX`)? When did they start?
2. **What changed?** Recent merges, `apply` runs and the drift workflow.
3. **Targets.** Target group health and reason code:
   - `Target.Timeout`: security group or network path.
   - `Target.FailedHealthChecks` or `ResponseCodeMismatch`: the application.
4. **Tasks.** ECS service events, stopped task reasons, `/ecs/<name>` logs.
5. **Mitigate first.** Roll back the deployment, or restore the changed rule.
6. **Verify.** Errors at zero, targets healthy, alarms OK.
7. **Follow up.** Timeline, cause, and what would have caught it earlier.
