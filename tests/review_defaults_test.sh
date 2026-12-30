#!/bin/sh
set -eu

root=$(cd "$(dirname "$0")/.." && pwd)
fail() { echo "FAIL: $1" >&2; exit 1; }

defaults() { # input variable
  sed -nE "s/^ +$1: \\$\\{\\{ vars\\.$2 \\|\\| '([a-z]+)' \\}\\}$/\\1/p" "$root/.github/workflows/review.yaml" | paste -sd, -
}

effort=$(defaults effort BOT_REVIEW_EFFORT)
[ "$effort" = high,high ] || fail "effort of the review and of its check: $effort"

model=$(defaults model BOT_REVIEW_MODEL)
[ "$model" = sonnet,sonnet ] || fail "model of the review and of its check: $model"

echo 'review_defaults_test: ok'
