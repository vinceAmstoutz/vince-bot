#!/bin/sh
# Usage: release-branch.sh <default-branch> <branches-file> <tags-file> <request-file>
#   Prints the branch a new pull request is based on and targets.
#   A branch the request names ("target 1.x", "onto 2.x") wins. Otherwise the version branch of the highest release
#   (1.4 or 1.x for v1.4.2), or the default branch of a repository without version branches. Exits 3 when it cannot tell.
set -eu

default=$1 branches=$2 tags=$3 request=$4

exists() { grep -qxF -- "$1" "$branches"; }

named=$(grep -oiE '(target(s|ing)?|onto|against|based? on)( the)?( branch)? +`?[A-Za-z0-9._/-]+' "$request" | sed 's/.*[ `]//; s/[.,]$//' \
  | while IFS= read -r candidate; do if exists "$candidate"; then printf '%s\n' "$candidate"; break; fi; done)
if [ -n "$named" ]; then
  printf '%s\n' "$named"
  exit 0
fi

release=$(sed -n 's/^v\{0,1\}\([0-9][0-9]*\)\.\([0-9][0-9]*\).*/\1.\2/p' "$tags" | sort -t. -k1,1n -k2,2n | tail -n 1)
for candidate in "$release" "${release%%.*}.x"; do
  if [ -n "$release" ] && exists "$candidate"; then
    printf '%s\n' "$candidate"
    exit 0
  fi
done

if grep -qE '^[0-9]+\.(x|[0-9]+)$' "$branches"; then
  echo '::error::the repository has version branches and none matches a release: the base branch is unknown' >&2
  exit 3
fi

printf '%s\n' "$default"
