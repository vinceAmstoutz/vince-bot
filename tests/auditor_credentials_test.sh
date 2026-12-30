#!/bin/sh
set -eu

root=$(cd "$(dirname "$0")/.." && pwd)
fail() { echo "FAIL: $1" >&2; exit 1; }

python3 - "$root/.github/workflows/security-audit.yaml" <<'PY' || fail 'the auditor cannot authenticate through workload identity federation'
import sys

import yaml

job = yaml.safe_load(open(sys.argv[1]))["jobs"]["audit"]
env = next(step for step in job["steps"] if "/symfony-security-auditor@" in step.get("uses", ""))["env"]
names = ("FEDERATION_RULE_ID", "ORGANIZATION_ID", "SERVICE_ACCOUNT_ID", "WORKSPACE_ID")
sys.exit(not (
    job["permissions"].get("id-token") == "write"
    and all(env.get(f"ANTHROPIC_{name}") == "${{ vars.BOT_ANTHROPIC_%s }}" % name for name in names)
))
PY

echo 'auditor_credentials_test: ok'
