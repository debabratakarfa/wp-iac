#!/usr/bin/env bash
# Kept for compatibility: same as  scripts/deploy.sh aws <environment> [action]
exec "$(dirname "$0")/deploy.sh" aws "${1:-dev}" "${2:-apply}"
