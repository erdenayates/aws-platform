#!/usr/bin/env bash
# Break something in dev on purpose. Diagnose it before reading the runbook.
set -euo pipefail

export AWS_PROFILE="${AWS_PROFILE:-dev}" AWS_REGION=eu-north-1
name=aws-platform-dev

group() {
  aws ec2 describe-security-groups --filters "Name=group-name,Values=$name-$1" \
    --query 'SecurityGroups[0].GroupId' --output text
}

case "${1:-}" in
  kill-tasks)
    for task in $(aws ecs list-tasks --cluster "$name" --query 'taskArns[]' --output text); do
      aws ecs stop-task --cluster "$name" --task "$task" --reason drill --query 'task.taskArn' --output text
    done
    ;;
  block-traffic)
    aws ec2 revoke-security-group-ingress --group-id "$(group app)" \
      --protocol tcp --port 8080 --source-group "$(group alb)" --output text
    ;;
  restore)
    DEPLOY_APP=true terragrunt run --working-dir "$(dirname "$0")/../live/dev/security-groups" -- apply
    ;;
  load)
    url="http://$(aws elbv2 describe-load-balancers --names "$name" --query 'LoadBalancers[0].DNSName' --output text)"
    echo "Sending requests to $url. Stop with Ctrl+C."
    while true; do curl -s -o /dev/null -m 5 -w '%{http_code}\n' "$url" || true; sleep 0.5; done
    ;;
  *)
    echo "usage: $0 kill-tasks|block-traffic|restore|load" >&2
    exit 2
    ;;
esac
