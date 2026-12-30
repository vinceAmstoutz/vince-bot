#!/bin/sh
set -eu

root=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
fail() { echo "FAIL: $1" >&2; exit 1; }

mkdir "$tmp/project"
sh "$root/scripts/prepare-auditor.sh" "$tmp/project" "$tmp/report.json" || fail 'the script stopped'
[ -f "$tmp/report.json" ] || fail 'the report file does not exist before the audit'
[ "$(cat "$tmp/project/.symfony-security-auditor.yaml" 2>/dev/null)" = 'model: claude-opus-5-5' ] || fail 'no model the provider bridge knows'

echo 'model: own-model' > "$tmp/project/.symfony-security-auditor.yaml"
sh "$root/scripts/prepare-auditor.sh" "$tmp/project" "$tmp/report.json"
[ "$(cat "$tmp/project/.symfony-security-auditor.yaml")" = 'model: own-model' ] || fail "the project's own configuration was replaced"

grep -qF 'run: sh bot/scripts/prepare-auditor.sh target "$RUNNER_TEMP/security-report.json"' "$root/.github/workflows/security-audit.yaml" \
  || fail 'the security audit does not prepare the auditor'

echo 'prepare_auditor_test: ok'
