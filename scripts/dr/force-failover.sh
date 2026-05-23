#!/usr/bin/env bash
# Force a Route 53 DNS failover by disabling the primary health check.
#
# Usage: ./force-failover.sh --env <prod|staging>
#
# Intended for manual operator use during planned maintenance or when the
# health check itself is broken. The automated break-prod-drill workflow uses
# the same underlying mechanism via kubectl-annotated Ingress paths.
set -euo pipefail

ENV=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --env)  ENV="$2"; shift 2 ;;
    -h|--help) sed -n '2,12p' "$0"; exit 0 ;;
    *) echo "Unknown arg: $1" >&2; exit 1 ;;
  esac
done

if [[ -z "$ENV" ]]; then
  echo "Required: --env <prod|staging>" >&2
  exit 1
fi
if [[ "$ENV" != "prod" && "$ENV" != "staging" ]]; then
  echo "--env must be prod or staging (got: $ENV)" >&2
  exit 1
fi

echo "WARNING: this will force DNS traffic to shift to the DR region."
echo "Environment: $ENV"
read -r -p "Type the environment name to confirm: " confirm
if [[ "$confirm" != "$ENV" ]]; then
  echo "Confirmation mismatch. Aborted." >&2
  exit 1
fi

HC_ID="$(aws route53 list-health-checks \
  --query "HealthChecks[?Tags && Tags[?Key=='Environment' && Value=='${ENV}'] && Tags[?Key=='Role' && Value=='primary-healthz']].Id | [0]" \
  --output text)"

if [[ -z "$HC_ID" || "$HC_ID" == "None" ]]; then
  echo "Could not find a primary-healthz health check for env=$ENV" >&2
  exit 1
fi
echo "Disabling health check: $HC_ID"

aws route53 update-health-check \
  --health-check-id "$HC_ID" \
  --disabled

echo
echo "Health check disabled. Route 53 will start returning DR endpoints within"
echo "~60 seconds (health check interval × 3). Verify via:"
echo "  dig +short api.${ENV}.mtkp.example.com"
echo
echo "To restore primary, run: ./restore-primary.sh --env ${ENV}"
