#!/usr/bin/env bash
# Kept for compatibility: same as  scripts/deploy.sh linode <environment> [action]
exec "$(dirname "$0")/deploy.sh" linode "${1:-dev}" "${2:-apply}"
