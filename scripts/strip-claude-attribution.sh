#!/bin/sh
# Reads a pull request description on stdin and writes it without Claude's attribution lines:
# a "Generated with/by Claude Code" footer, a Co-Authored-By or Claude-Session trailer, a bare Claude session link.
# The blank lines and the --- separator those lines leave at the end go too. Every other line stays as written.
set -eu

awk '
  {
    line = tolower($0)
    if (line ~ /^[[:space:]]*[^[:alnum:][:space:]]*[[:space:]]*generated (with|by) (\[claude code\]\([^)]*\)|claude code)[_*.[:space:]]*$/ || line ~ /^[[:space:]]*co-authored-by:[[:space:]]*claude/ \
      || line ~ /^[[:space:]]*claude-session:/ || line ~ /^[[:space:]]*<?https:\/\/claude\.(ai|com)\/code\/session_[^[:space:]]*>?[[:space:]]*$/) {
      stripped = 1
      next
    }
    lines[++n] = $0
  }
  END {
    if (stripped) while (n > 0 && (lines[n] ~ /^[[:space:]]*$/ || lines[n] ~ /^[[:space:]]*(---+|\*\*\*+|___+)[[:space:]]*$/)) n--
    for (i = 1; i <= n; i++) print lines[i]
  }
'
