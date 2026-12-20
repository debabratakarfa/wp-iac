#!/usr/bin/env bash
# Renders the shared WordPress bootstrap template the way OpenTofu does, with a
# deliberately awkward password, then checks the result with `bash -n` (and
# shellcheck, through Docker, when Docker is available).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TEMPLATE="$ROOT/infra/modules/shared/wordpress-init.sh.tftpl"
OUT_DIR="$(mktemp -d)"
trap 'rm -rf "$OUT_DIR"' EXIT

render() { # $1 = output file, $2 = db_ssl, $3 = wordpress_version
  local expr
  expr="jsonencode(templatefile(\"$TEMPLATE\", {
    db_host = \"db.example.internal\", db_port = 3306, db_name = \"wordpress\",
    db_user = \"wp'admin\", db_password = \"p@ss'w\\\"o\$rd\`x\\\\y\",
    db_ssl = $2, wordpress_version = \"$3\" }))"
  # tofu console needs a working directory; an empty one is fine
  (cd "$OUT_DIR" && echo "$expr" | tofu console) | python3 -c 'import json,sys; sys.stdout.write(json.loads(json.loads(sys.stdin.read())))' > "$1"
}

render "$OUT_DIR/plain.sh" false latest
render "$OUT_DIR/ssl.sh"   true  6.7

fail=0
for f in "$OUT_DIR"/plain.sh "$OUT_DIR"/ssl.sh; do
  name="$(basename "$f")"
  bash -n "$f" && echo "ok   bash syntax ($name)" || { echo "FAIL bash syntax ($name)"; fail=1; }
done

# Expected content checks
grep -q "define('DB_PASSWORD', 'p@ss\\\\'w\"o\$rd\`x\\\\\\\\y');" "$OUT_DIR/plain.sh" \
  && echo "ok   password escaped for PHP" || { echo "FAIL password escaping in wp-config.php"; fail=1; }
grep -q 'password="p@ss'"'"'w\\"o\$rd`x\\\\y"' "$OUT_DIR/plain.sh" \
  && echo "ok   password escaped for my.cnf" || { echo "FAIL password escaping in my.cnf"; fail=1; }
grep -q 'try_files $uri $uri/ /index.php?$args;' "$OUT_DIR/plain.sh" \
  && echo "ok   nginx variables kept literal" || { echo "FAIL nginx try_files"; fail=1; }
grep -q 'fastcgi_pass unix:/run/php/php8.5-fpm.sock;' "$OUT_DIR/plain.sh" && ! grep -q 'apache2' "$OUT_DIR/plain.sh" \
  && echo "ok   nginx + php-fpm, no Apache" || { echo "FAIL web server config"; fail=1; }
grep -q 'latest.tar.gz' "$OUT_DIR/plain.sh" && grep -q 'wordpress-6.7.tar.gz' "$OUT_DIR/ssl.sh" \
  && echo "ok   WordPress download URL" || { echo "FAIL download URL"; fail=1; }
grep -q 'MYSQLI_CLIENT_SSL' "$OUT_DIR/ssl.sh" && ! grep -q 'MYSQLI_CLIENT_SSL' "$OUT_DIR/plain.sh" \
  && echo "ok   TLS only when db_ssl = true" || { echo "FAIL db_ssl switch"; fail=1; }

if command -v docker >/dev/null 2>&1 && docker info >/dev/null 2>&1; then
  if docker run --rm -v "$OUT_DIR:/mnt:ro" koalaman/shellcheck:stable -S warning /mnt/plain.sh /mnt/ssl.sh; then
    echo "ok   shellcheck"
  else
    echo "FAIL shellcheck"; fail=1
  fi
else
  echo "skip shellcheck (Docker not running)"
fi

exit $fail
