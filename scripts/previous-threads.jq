# Input: GraphQL repository.pullRequest.reviewThreads.nodes[] { id isResolved resolvedBy { login } isOutdated path line originalLine
#   comments.nodes[] { author { login } body } }
# Args: --arg bot <app slug> --arg owner <login>
# Keeps the threads the bot's review opened, for its next round.
# A reply from the owner's account that ends in Claude Code's footer was written by an agent, not by the owner:
# its author is "claude". Only the bot decides whether its finding is fixed, so a thread such a reply came with
# and that the bot did not resolve itself is open again ("reopen": true) until the bot's next round settles it.
def is_bot: . == $bot or . == ($bot + "[bot]");
def by_agent: test("(^|\\n)[\\W_]*generated (with|by) \\[claude code\\]\\([^)]*\\)[\\W_]*$"; "i");
[.data.repository.pullRequest.reviewThreads.nodes[]
  | select(.comments.nodes[0].author.login | is_bot)
  | [.comments.nodes[1:][] | {author: (if .author.login == $owner and (.body | by_agent) then "claude" else .author.login end), body}] as $replies
  | (.isResolved and ((.resolvedBy.login // "") | is_bot | not) and any($replies[]; .author == "claude")) as $reopen
  | {id, isResolved: (.isResolved and ($reopen | not)), reopen: $reopen, isOutdated, path, line: (.line // .originalLine),
     finding: .comments.nodes[0].body, replies: $replies}]
