#!/bin/sh
# Joins schema.sql + seed.sql into ONE file to import in phpMyAdmin, so going live
# (and starting a new client install) is a single Import instead of two in the right order.
# Run after changing either file:  sh scripts/build-install-sql.sh
set -e
cd "$(dirname "$0")/.."
OUT=backend/database/install.sql
{
  echo "-- ============================================================================"
  echo "-- Reyaan Trip Holiday — complete database install (schema + starting content)"
  echo "-- Import this ONE file into an EMPTY database in phpMyAdmin."
  echo "-- Character set of the file must be utf-8, or the — and • characters break."
  echo "-- Built from schema.sql + seed.sql by scripts/build-install-sql.sh — do not edit by hand."
  echo "-- ============================================================================"
  echo ""
  cat backend/database/schema.sql
  echo ""
  echo "-- ======================= starting content (seed) ============================"
  echo ""
  cat backend/database/seed.sql
} > "$OUT"
echo "Created $OUT ($(wc -c < "$OUT" | tr -d ' ') bytes)"
