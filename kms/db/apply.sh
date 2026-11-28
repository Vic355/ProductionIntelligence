#!/usr/bin/env bash
# Apply the KMS migrations (and optionally the seed) to a database.
#   DATABASE_URL=postgres://... ./apply.sh           # migrations only
#   DATABASE_URL=postgres://... ./apply.sh --seed    # migrations + autowrap seed
set -euo pipefail
cd "$(dirname "$0")"
: "${DATABASE_URL:?set DATABASE_URL}"
for f in migrations/*.sql; do
  echo "== $f"
  psql "$DATABASE_URL" -X -q -v ON_ERROR_STOP=1 -f "$f" > /dev/null
done
if [[ "${1:-}" == "--seed" ]]; then
  for f in seed/*.sql; do
    echo "== $f"
    psql "$DATABASE_URL" -X -q -v ON_ERROR_STOP=1 -f "$f" > /dev/null
  done
fi
