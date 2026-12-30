#!/bin/sh
set -eu

root=$(cd "$(dirname "$0")/.." && pwd)
fail() { echo "FAIL: $1" >&2; exit 1; }

action=$(sed -nE 's/^ +uses: ([^@]+\/symfony-security-auditor)@.*/\1/p' "$root/.github/workflows/security-audit.yaml")
[ -n "$action" ] || fail 'the security audit does not run the auditor action'

python3 - "$root/.github/dependabot.yml" "$action" <<'PY' || fail "Dependabot does not update $action"
import pathlib
import sys

import yaml

config = pathlib.Path(sys.argv[1])
updates = yaml.safe_load(config.read_text())["updates"] if config.is_file() else []
sys.exit(not any(
    update["package-ecosystem"] == "github-actions"
    and update["directory"] == "/"
    and {"dependency-name": sys.argv[2]} in update["allow"]
    for update in updates
))
PY

echo 'auditor_updates_test: ok'
