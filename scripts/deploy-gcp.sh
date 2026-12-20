#!/usr/bin/env bash
# Kept for compatibility: same as  GCP_PROJECT_ID=<project> scripts/deploy.sh gcp <environment> [action]
#   scripts/deploy-gcp.sh <environment> [project-id] [action]
ENVIRONMENT="${1:-dev}"
if [[ -n "${2:-}" && ! "$2" =~ ^(plan|apply|destroy|output)$ ]]; then
  export GCP_PROJECT_ID="$2"
  shift
fi
exec "$(dirname "$0")/deploy.sh" gcp "$ENVIRONMENT" "${2:-apply}"
