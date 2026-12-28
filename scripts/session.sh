#!/usr/bin/env bash
# Bring the dev application up for a practice session, and take it down again.
set -euo pipefail

live="$(cd "$(dirname "$0")/../live/dev" && pwd)"
export AWS_PROFILE="${AWS_PROFILE:-dev}"

case "${1:-}" in
  up)
    DEPLOY_APP=true terragrunt run --all --working-dir "$live" -- apply
    ;;
  down)
    # Destroy only what bills by the hour, then remove the NAT gateway.
    for unit in monitoring app database; do
      DEPLOY_APP=true terragrunt run --working-dir "$live/$unit" -- destroy
    done
    DEPLOY_APP=false terragrunt run --working-dir "$live/network" -- apply
    ;;
  *)
    echo "usage: $0 up|down" >&2
    exit 2
    ;;
esac
