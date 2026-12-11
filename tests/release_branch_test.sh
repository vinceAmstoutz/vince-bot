#!/bin/sh
set -eu

root=$(cd "$(dirname "$0")/.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
fail() { echo "FAIL: $1" >&2; exit 1; }

base() { # default-branch branches tags [request]: the branch a new pull request targets
  printf '%s\n' $2 > "$work/branches"
  printf '%s\n' $3 > "$work/tags"
  printf '%s\n' "${4:-}" > "$work/request"
  sh "$root/scripts/release-branch.sh" "$1" "$work/branches" "$work/tags" "$work/request"
}

[ "$(base main 'main feature/x' 'v1.2.0')" = main ] || fail 'a repository without version branches targets its default branch'

[ "$(base main 'main 1.x' 'v1.4.2')" = 1.x ] || fail 'the branch of the latest release wins over the default branch'
[ "$(base main 'main 1.x 2.x' 'v1.4.3 v2.0.0 v1.4.2 v2.1.0-beta1')" = 2.x ] || fail 'the highest release decides, whatever the order of the tags'
[ "$(base main 'main 7.4 7.x' 'v7.4.1')" = 7.4 ] || fail 'a minor branch wins over the major one'
status=0
base main 'main 1.x' '' > "$work/out" || status=$?
[ "$status" = 3 ] || fail "version branches without a matching release exit $status"
[ ! -s "$work/out" ] || fail "an unsure answer printed $(cat "$work/out")"

[ "$(base main 'main 1.x 2.x' 'v2.0.0' 'Fix it, and target `1.x` please')" = 1.x ] || fail 'the branch the request names wins over the release'

[ "$(base main 'main 1.x 2.x' 'v2.0.0' 'target production users first')" = 2.x ] || fail 'a named branch that does not exist is ignored'
[ "$(base main 'main 1.x 2.x' 'v2.0.0' 'Fix the test that fails against the old data, target `1.x`')" = 1.x ] || fail 'an earlier phrase that names no branch hides the named one'
echo 'release_branch_test: ok'
