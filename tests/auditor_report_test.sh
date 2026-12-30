#!/bin/sh
set -eu

root=$(cd "$(dirname "$0")/.." && pwd)
fail() { echo "FAIL: $1" >&2; exit 1; }

audited() { # status...
  printf '%s\n' "$@" | jq -R . | jq -sc '{complete: false, coverage: map({stage: "attacker", status: .})}' \
    | jq -e -f "$root/scripts/auditor-report.jq" > /dev/null 2>&1
}

audited analyzed errored || fail 'a report that covers part of the project is usable'
! audited errored errored || fail 'a report whose every file errored audited nothing'

grep -qF 'jq -e -f bot/scripts/auditor-report.jq "$RUNNER_TEMP/security-report.json"' "$root/.github/workflows/security-audit.yaml" \
  || fail 'the security audit does not check what the report covers'

echo 'auditor_report_test: ok'
