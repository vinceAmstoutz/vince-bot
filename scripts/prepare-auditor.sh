#!/bin/sh
# Usage: prepare-auditor.sh <workdir> <report>
#   Works around two bugs of the Symfony Security Auditor 1.24.2, before its action runs:
#   - the action stops with exit code 2 before the audit when the file of its output input does not exist yet;
#   - init picks claude-opus-5-6, which the Anthropic bridge it installs does not know. A project's own configuration
#     is kept.
set -eu

workdir=$1 report=$2
config="$workdir/.symfony-security-auditor.yaml"

: > "$report"
[ -e "$config" ] || echo 'model: claude-opus-5-5' > "$config"
