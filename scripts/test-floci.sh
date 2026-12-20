#!/usr/bin/env bash
# Runs the AWS module against Floci (local AWS emulator) and tears it down.
#
#   scripts/test-floci.sh            apply, check, destroy, stop Floci
#   FLOCI_KEEP=1 scripts/test-floci.sh   leave resources and Floci running
#
# Needs Docker. Floci gets the Docker socket because it starts real containers
# for EC2 instances and RDS databases.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DIR="$ROOT/infra/tests/floci"
ENDPOINT="${FLOCI_ENDPOINT:-http://localhost:4566}"
IMAGE="${FLOCI_IMAGE:-floci/floci:latest}"
STARTED_FLOCI=0

if ! docker info >/dev/null 2>&1; then
  echo "Docker is not running. Start Docker Desktop or OrbStack (orb start) and try again." >&2
  exit 1
fi

cleanup() {
  if [ "${FLOCI_KEEP:-0}" != "1" ]; then
    echo "==> Destroying test resources"
    (cd "$DIR" && tofu destroy -auto-approve -input=false -no-color >/dev/null) || true
    rm -f "$DIR"/terraform.tfstate "$DIR"/terraform.tfstate.backup
    if [ "$STARTED_FLOCI" = "1" ]; then
      echo "==> Stopping Floci"
      docker rm -f floci >/dev/null || true
      # Floci starts its web console as a separate container
      docker rm -f floci-aws-ui >/dev/null 2>&1 || true
    fi
  fi
}
trap cleanup EXIT

if ! curl -fsS -o /dev/null "$ENDPOINT" 2>/dev/null; then
  echo "==> Starting Floci ($IMAGE)"
  docker rm -f floci >/dev/null 2>&1 || true
  docker run -d --name floci -p 4566:4566 \
    -v /var/run/docker.sock:/var/run/docker.sock -u root "$IMAGE" >/dev/null
  STARTED_FLOCI=1
  for _ in $(seq 1 60); do
    curl -fsS -o /dev/null "$ENDPOINT" 2>/dev/null && break
    sleep 1
  done
fi

cd "$DIR"
echo "==> tofu init"
tofu init -input=false -no-color >/dev/null
echo "==> tofu apply"
tofu apply -auto-approve -input=false -no-color -var "floci_endpoint=$ENDPOINT"

echo "==> Checks"
count="$(tofu output -raw instance_count)"
[ "$count" = "1" ] && echo "ok   instance_count = 1" || { echo "FAIL instance_count = $count"; exit 1; }
url="$(tofu output -raw wordpress_url)"
[[ "$url" == http://* ]] && echo "ok   wordpress_url = $url" || { echo "FAIL wordpress_url = $url"; exit 1; }
echo "     containers started by Floci:"
docker ps --filter 'name=^floci-aws-' --format '       {{.Names}}' | grep . || echo "       (none)"
echo "==> Floci test passed"
