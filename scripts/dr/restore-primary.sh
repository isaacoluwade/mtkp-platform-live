#!/usr/bin/env bash
# Re-enable the primary Route 53 health check after a forced failover.
#
# Usage: ./restore-primary.sh --env <prod|staging>
set -euo pipefail

ENV=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --env)  ENV="$2"; shift 2 ;;
    -h|--help) sed -n '2,8p' "$0"; exit 0 ;;
    *) echo "Unknown arg: $1" >&2; exit 1 ;;
  esac
done

if [[ -z "$ENV" ]]; then
  echo "Required: --env <prod|staging>" >&2
  exit 1
fi

HC_ID="$(aws route53 list-health-checks \
  --query "HealthChecks[?Tags && Tags[?Key=='Environment' && Value=='${ENV}'] && Tags[?Key=='Role' && Value=='primary-healthz']].Id | [0]" \
  --output text)"

if [[ -z "$HC_ID" || "$HC_ID" == "None" ]]; then
  echo "Could not find a primary-healthz health check for env=$ENV" >&2
  exit 1
fi

echo "Re-enabling health check: $HC_ID"
aws route53 update-health-check \
  --health-check-id "$HC_ID" \
  --inverted false \
  --disabled false 2>/dev/null \
  || aws route53 update-health-check --health-check-id "$HC_ID" --inverted false

# Health check disabled flag toggle (the API requires no --disabled to clear it
# in older CLIs; modern CLIs accept --no-disabled).
aws route53 update-health-check --health-check-id "$HC_ID" --no-disabled 2>/dev/null \
  || aws route53 update-health-check --health-check-id "$HC_ID" --disabled false

echo
echo "Health check re-enabled. Route 53 will return primary endpoints within"
echo "~60 seconds (interval × 3) once /healthz starts passing 3 checks in a row."
echo "Verify with:"
echo "  dig +short api.${ENV}.mtkp.example.com"
