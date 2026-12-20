#!/usr/bin/env bash
# Deploy TrueWordPress with OpenTofu.
#
#   scripts/deploy.sh <aws|gcp|linode> <dev|staging|production> [plan|apply|destroy|output]
#
# Each cloud is its own stack (infra/stacks/<cloud>) with its own state, and each
# environment is a separate workspace in that state, so deploying one never
# touches the others.
#
# Credentials, read from the environment:
#   all clouds  TF_VAR_db_password  (aws, gcp; prompted for if unset)
#   aws         usual AWS credentials (AWS_PROFILE, aws sso login, ...)
#   gcp         GCP_PROJECT_ID, plus `gcloud auth application-default login`
#   linode      LINODE_TOKEN
set -euo pipefail

usage() {
  sed -n '3,4p' "$0" | sed 's/^# \{0,1\}//'
  exit 1
}

CLOUD="${1:-}"; ENVIRONMENT="${2:-}"; ACTION="${3:-apply}"
[[ "$CLOUD" =~ ^(aws|gcp|linode)$ ]] || usage
[[ "$ENVIRONMENT" =~ ^(dev|staging|production)$ ]] || usage
[[ "$ACTION" =~ ^(plan|apply|destroy|output)$ ]] || usage

command -v tofu >/dev/null || { echo "OpenTofu is not installed: brew install opentofu" >&2; exit 1; }

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
STACK="$ROOT/infra/stacks/$CLOUD"
VARFILE="$ROOT/infra/environments/$ENVIRONMENT/$CLOUD.tfvars"

case "$CLOUD" in
  gcp)
    : "${GCP_PROJECT_ID:?Set GCP_PROJECT_ID to your Google Cloud project ID}"
    export TF_VAR_project_id="$GCP_PROJECT_ID"
    ;;
  linode)
    : "${LINODE_TOKEN:?Set LINODE_TOKEN to a Linode API token}"
    ;;
esac

if [[ "$CLOUD" != "linode" && "$ACTION" != "output" && -z "${TF_VAR_db_password:-}" ]]; then
  read -r -s -p "Database password for $ENVIRONMENT (min 12 characters): " TF_VAR_db_password
  echo
  export TF_VAR_db_password
fi

echo "=========================================="
echo " TrueWordPress: $CLOUD / $ENVIRONMENT / $ACTION"
echo "=========================================="

cd "$STACK"
tofu init -input=false >/dev/null
tofu workspace select -or-create "$ENVIRONMENT" >/dev/null
echo "Workspace: $(tofu workspace show)"

case "$ACTION" in
  output)
    tofu output
    ;;
  plan)
    tofu plan -var-file="$VARFILE"
    ;;
  apply)
    PLAN="$(mktemp -t "twp-$CLOUD-$ENVIRONMENT").tfplan"
    trap 'rm -f "$PLAN"' EXIT
    tofu plan -var-file="$VARFILE" -out="$PLAN"
    read -r -p "Apply this plan to $CLOUD/$ENVIRONMENT? (yes/no): " answer
    [[ "$answer" == "yes" ]] || { echo "Cancelled."; exit 0; }
    tofu apply "$PLAN"
    echo
    tofu output
    echo
    echo "WordPress takes about 5-10 minutes to finish installing after the servers boot."
    ;;
  destroy)
    if [[ "$ENVIRONMENT" == "production" ]]; then
      echo "Production has deletion protection on its database and load balancer;"
      echo "turn it off first or the destroy will fail part-way."
    fi
    read -r -p "Type the environment name ($ENVIRONMENT) to destroy $CLOUD/$ENVIRONMENT: " answer
    [[ "$answer" == "$ENVIRONMENT" ]] || { echo "Cancelled."; exit 0; }
    tofu destroy -var-file="$VARFILE"
    ;;
esac
