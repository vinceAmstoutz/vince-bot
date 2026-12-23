#!/bin/sh
set -eu

root=$(cd "$(dirname "$0")/.." && pwd)
fail() { echo "FAIL: $1" >&2; exit 1; }

# A skill holds its instructions, the references they point to and its scripts, nothing else.
for entry in "$root"/skills/*/*; do
  case "$(basename "$entry")" in
    SKILL.md | references | scripts) ;;
    *) fail "${entry#"$root"/} sits beside SKILL.md: move it to references/ or scripts/" ;;
  esac
done

# The frontmatter is what the agent sees before it loads a skill: a name and a one-line directive description.
budget=0
for skill in "$root"/skills/*/SKILL.md; do
  name=$(basename "$(dirname "$skill")")
  [ "$(sed -n 1p "$skill")" = '---' ] || fail "$name: SKILL.md must start with its frontmatter"
  frontmatter=$(awk 'NR > 1 && /^---$/ { exit } NR > 1' "$skill")
  [ "$(printf '%s\n' "$frontmatter" | cut -d: -f1 | tr '\n' ' ')" = 'name description ' ] || fail "$name: the frontmatter holds name then description, each on one line"
  [ "$(printf '%s\n' "$frontmatter" | sed -n 's/^name: //p')" = "$name" ] || fail "$name: the name must be the directory name"
  printf '%s' "$name" | grep -qE '^[a-z0-9]+(-[a-z0-9]+)*$' || fail "$name: the name must be kebab-case"
  description=$(printf '%s\n' "$frontmatter" | sed -n 's/^description: //p')
  printf '%s' "$description" | grep -qE '^".*"$' || fail "$name: wrap the description in double quotes"
  length=$(printf '%s' "$description" | LC_ALL=C.UTF-8 wc -m)
  [ "$length" -le 1024 ] || fail "$name: the description has $length characters, the limit is 1024"
  case "$description" in *'<'* | *'>'*) fail "$name: no angle bracket in the description" ;; esac
  case "$description" in *'ALWAYS load'*) ;; *) fail "$name: the description must say 'ALWAYS load when ...'" ;; esac
  case "$description" in *'DO NOT'*) ;; *) fail "$name: the description must say 'DO NOT ... without this skill'" ;; esac
  [ "$(wc -l < "$skill")" -lt 500 ] || fail "$name: SKILL.md must stay under 500 lines, move detail to references/"
  budget=$((budget + length))
done
[ "$budget" -le 15000 ] || fail "the descriptions add up to $budget characters, the agent truncates past 15000"

# Every Markdown link and every installed-skill path points to a file that exists.
for file in "$root"/README.md "$root"/prompts/*.md "$root"/skills/*/SKILL.md "$root"/skills/*/references/*.md; do
  [ -e "$file" ] || continue
  grep -oE '\]\([^)]+\)' "$file" | sed -E 's/^\]\(//; s/\)$//; s/#.*$//' | while IFS= read -r target; do
    case "$target" in '' | http://* | https://* | mailto:*) continue ;; esac
    [ -e "$(dirname "$file")/$target" ] || fail "${file#"$root"/} links to $target, which does not exist"
  done
  grep -oE '~/\.claude/skills/[A-Za-z0-9._/-]+' "$file" | sed -E 's#^~/\.claude/skills/##; s/\.$//' | while IFS= read -r installed; do
    [ -e "$root/skills/$installed" ] || fail "${file#"$root"/} names ~/.claude/skills/$installed, which does not exist"
  done
done

# Every skill a workflow runs, and every skill another skill or prompt names, exists.
skill_names() {
  grep -hE '^[[:space:]]*skill:' "$root"/.github/workflows/*.yaml | grep -oE "(&&|\|\|) '[a-z0-9-]+'" | grep -oE '[a-z0-9-]+'
  grep -hE '^[[:space:]]*skill: [a-z0-9-]+$' "$root"/.github/workflows/*.yaml | awk '{print $2}'
  cat "$root"/prompts/*.md "$root"/skills/*/SKILL.md "$root"/skills/*/references/*.md | grep -oE '(`[a-z0-9-]+` skill|\(use `[a-z0-9-]+`\))' | grep -oE '`[a-z0-9-]+`' | tr -d '`'
}
skill_names | sort -u | while IFS= read -r name; do
  [ -f "$root/skills/$name/SKILL.md" ] || fail "the $name skill is named but skills/$name/SKILL.md does not exist"
done

# The security checklist is what an audit walks through: no OWASP Top 10 category may drop out of it.
for category in 'A01:2025' 'A02:2025' 'A03:2025' 'A04:2025' 'A05:2025' 'A06:2025' 'A07:2025' 'A08:2025' 'A09:2025' 'A10:2025'; do
  grep -qE "^[0-9]+\. \*\*$category " "$root/skills/finding-security-issues/SKILL.md" \
    || fail "finding-security-issues: the checklist has no $category item"
done

# A Flutter app is audited with its own guide, as a Symfony application is with symfony.md.
grep -qF '[flutter.md](references/flutter.md)' "$root/skills/finding-security-issues/SKILL.md" \
  || fail 'finding-security-issues: SKILL.md does not point a Flutter app to references/flutter.md'

# The Flutter guide walks through the OWASP Mobile Top 10: no category may drop out of it.
for category in M1 M2 M3 M4 M5 M6 M7 M8 M9 M10; do
  grep -qE "^## $category:2024 " "$root/skills/finding-security-issues/references/flutter.md" \
    || fail "finding-security-issues: flutter.md has no $category:2024 section"
done
grep -qE '^## Web build$' "$root/skills/finding-security-issues/references/flutter.md" \
  || fail 'finding-security-issues: flutter.md has no Web build section'

# The mobile audit reads a guide per native platform.
grep -qF '[android.md](../finding-security-issues/references/android.md)' "$root/skills/auditing-mobile-apps/SKILL.md" \
  || fail 'auditing-mobile-apps: SKILL.md does not point to references/android.md'
grep -qF '[ios.md](../finding-security-issues/references/ios.md)' "$root/skills/auditing-mobile-apps/SKILL.md" \
  || fail 'auditing-mobile-apps: SKILL.md does not point to references/ios.md'
grep -qF '[mobile-backend.md](../finding-security-issues/references/mobile-backend.md)' "$root/skills/auditing-mobile-apps/SKILL.md" \
  || fail 'auditing-mobile-apps: SKILL.md does not point to references/mobile-backend.md'

# Each native platform guide walks through every control group of the OWASP MASVS.
for guide in android ios; do
  for group in STORAGE CRYPTO AUTH NETWORK PLATFORM CODE RESILIENCE PRIVACY; do
    grep -qE "^## MASVS-$group( |$)" "$root/skills/finding-security-issues/references/$guide.md" \
      || fail "finding-security-issues: $guide.md has no MASVS-$group section"
  done
done

# The mobile backend guide walks through the OWASP API Security Top 10.
for category in API1 API2 API3 API4 API5 API6 API7 API8 API9 API10; do
  grep -qE "^## $category:2023 " "$root/skills/finding-security-issues/references/mobile-backend.md" \
    || fail "finding-security-issues: mobile-backend.md has no $category:2023 section"
done

# A triaged issue names its OWASP category, the one the security checklist filed it under.
grep -qE '^- `body`, in this order: .*OWASP category' "$root/skills/triaging-security-findings/SKILL.md" \
  || fail 'triaging-security-findings: the issue body must name the OWASP category'

# The review example is what the agent copies: it must keep the shape the workflow posts and tag every finding.
example=$(awk '/^ *````json$/ { inside = 1; next } /^ *````$/ { inside = 0 } inside' "$root/skills/reviewing-pull-requests/SKILL.md")
[ -n "$example" ] || fail 'reviewing-pull-requests: no review.json example'
printf '%s' "$example" | jq -e '(.summary | type == "string") and (.comments | length > 0) and all(.comments[]; (.path | type == "string") and (.line | type == "number") and (.body | type == "string"))' > /dev/null \
  || fail 'reviewing-pull-requests: the review.json example lost the summary, path, line or body the workflow reads'
printf '%s' "$example" | jq -e 'all(.comments[]; .body | test("^(🟠 major|⚪ nit): "))' > /dev/null \
  || fail 'reviewing-pull-requests: every comment of the review.json example starts with its severity'

# Confirming a bug is the owner's role: a complete report the bot cannot solve for its reporter gets no comment.
grep -qE '^\| A complete bug report .*\| Nothing\. +\|$' "$root/skills/answering-issues/SKILL.md" \
  || fail 'answering-issues: a complete bug report the bot cannot solve must get no comment'

# The bot comments on an issue to help its reporter: it never comments to pass the issue to the owner.
! grep -qiE 'handover|hand (it|the issue)( over)? ' "$root/skills/answering-issues/SKILL.md" \
  || fail 'answering-issues: the bot must stay silent instead of handing an issue to the owner'

echo 'skills_test: ok'
