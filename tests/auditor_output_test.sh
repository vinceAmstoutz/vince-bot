#!/bin/sh
set -eu

root=$(cd "$(dirname "$0")/.." && pwd)
fail() { echo "FAIL: $1" >&2; exit 1; }

sed -n '/uses: vinceamstoutz\/symfony-security-auditor@/,/^      - name:/p' "$root/.github/workflows/security-audit.yaml" \
  | grep -qE '^ +extra-args: --quiet$' || fail 'the auditor prints its findings in the public log'

echo 'auditor_output_test: ok'
