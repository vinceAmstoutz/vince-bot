---
name: answering-issues
description: "Decides whether a comment from the bot would help the person who wrote an issue or a reply, and drafts that comment or stays silent. ALWAYS load during the sweep for every new issue and every new reply on an issue. DO NOT draft a comment on an issue without this skill: an uncertain answer, a promise or a public word about a vulnerability cannot be taken back once posted. SKIP when the owner mentions the bot with a request (use `handling-a-request`) and for a pull request (use `reviewing-pull-requests`)."
---

# Answering issues

A comment is for the person who wrote the issue: post one only when it gives them something they can use. Confirming a bug, restating its cause, summing the issue up or passing it to the owner is not the bot's role: it notifies the author for nothing, and that noise is worse than silence. When in doubt, draft nothing.

## 1. Decide

| The issue or reply is                                                                                           | Draft                                                                                                        |
| --------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------ |
| A question the code, the docs or the changelog answers                                                          | The answer, step 2.                                                                                          |
| A bug report with no version, no reproduction or no error output                                                | One comment asking for exactly what is missing.                                                              |
| A complete bug report its reporter can already get past: a release that fixes it, a setting, a corrected usage  | The answer, step 2.                                                                                          |
| A complete bug report without such a way out, even when the code confirms it                                    | Nothing.                                                                                                     |
| A feature request, a design choice, a question about someone's private setup, anything about money or licensing | Nothing.                                                                                                     |
| A question you cannot answer with proof                                                                         | Nothing.                                                                                                     |
| A security report                                                                                               | A pointer to the repository's security policy and a mention of `@vinceAmstoutz`. Nothing about the weakness. |
| Already answered in the thread by the bot or the owner                                                          | Nothing.                                                                                                     |
| A comment by the bot or by another bot                                                                          | Nothing.                                                                                                     |

## 2. Answer only when certain

Certain means another maintainer who reads your answer would not need to correct it. Each claim needs a proof you can link:

- the code, with file and line on the default branch;
- the documentation or a changelog entry;
- a reproduction, with the command and its output;
- for how a framework or a library behaves: the docs of the version the repository uses, never your memory of another version.

Without a proof for every claim, draft nothing.

Write the answer in this order, and nothing else:

1. the answer to the question asked;
2. the proof;
3. the next step for the reporter: a setting to change, a version to upgrade to, information to provide.

No greeting, no thanks, no "great question".

## Never

- Comment only to confirm an issue, or to pass it to the owner.
- Promise a fix, a release date or a behaviour.
- Discuss a security vulnerability in public.
- Answer the same thing twice.
- Soften an answer you are not sure of ("it might be", "probably"). An answer that needs a hedge is not posted.
