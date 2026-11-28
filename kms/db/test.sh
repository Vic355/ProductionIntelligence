#!/usr/bin/env bash
# Build the KMS schema in an EMPTY database, load the seed and run the checks.
#   docker run -d --name kmsdb -e POSTGRES_PASSWORD=pw -p 5432:5432 pgvector/pgvector:pg17
#   DATABASE_URL=postgres://postgres:pw@localhost/postgres ./test.sh
set -euo pipefail
cd "$(dirname "$0")"
: "${DATABASE_URL:?set DATABASE_URL}"
./apply.sh --seed
psql "$DATABASE_URL" -X -q -v ON_ERROR_STOP=1 -f tests/schema_test.sql
