---
name: council
description: Get independent read-only reviews or opinions from Claude Opus, GPT 6.2 Sol, and Gemini 4 Neon in parallel at high effort, then check and merge the findings. GPT 6.3 Astra replaces GPT Sol when the user asks for Astra. Use only when the user says "council" or invokes /council.
---

# Council

Claude Opus, GPT 6.2 Sol, and Gemini 4 Neon review the same material in parallel.
If the user asks for Astra (for example "council with astra"), GPT 6.3 Astra
takes the GPT seat instead of GPT Sol.
You collect their answers, check them, and report. There is **one round**,
unless the user asks for another. Tokens are limited.

This skill works in Claude Code and Codex. All three reviewers start fresh sessions.
You lead the review and verify their findings.

## Before you call the council

Address outstanding PR comments, fix known issues, and run the relevant checks.
Give the council the current implementation. Do not hold back known fixes for
the reviews to find. If the user wants to discard the implementation and explore
new ideas, do not fix code that will be replaced.

## Write the prompt

Write one prompt file, for example `/tmp/council-<topic>.md`. All
three reviewers get the same text. They do not see this conversation, so the prompt
must stand alone:

- The user's request and why it matters.
- The files, the diff, or the PR to look at. Gemini Neon has no shell: it
  cannot run `git diff`, `git show`, or `gh`. Save each diff or commit to a file
  first (`git diff <base>...HEAD > /tmp/council-<topic>.diff`) and give its
  path. Do not name a git command in the prompt.
  Gemini Neon can read only files under `<workdir>` or under absolute paths
  written in the prompt, so give the full path of each file outside `<workdir>`.
- The constraints and the decisions that are already made, so that the
  reviewers do not argue them again.
- "Read-only. Do not edit files, commit, or push."
- For a review, state the decision the findings should inform (merge, leave
  draft, implement a plan) and the scope (full change or follow-up diff).
- For a targeted follow-up, include the prior findings to verify and ask the
  reviewer to check for regressions. For a fresh review, share the full scope
  and settled constraints without the prior findings. Keep earlier scores and
  verdicts out of either prompt.
- Ask for findings with a file and line (or a plan or design section), a short
  reason, and whether each finding blocks the stated decision. List out-of-scope
  ideas as follow-ups. For targeted checks, mark prior findings as resolved,
  still open, or unverified.
- Ask for one verdict for the stated decision and scope:
  - **Ready** when the evidence supports proceeding. Minor findings can remain.
  - **Needs changes** when a finding must be addressed first. Name the blocker.
  - **Insufficient evidence** when missing evidence prevents a decision and no
    blocker is established. Say what is missing and report any findings.
- Request a new score out of 10 only if the user asks for one.

## Run the council

```bash
~/code/dotfiles/skills/_workers/council.sh <workdir> /tmp/council-<topic>.md
```

To use GPT 6.3 Astra instead of GPT Sol, put `--astra` first:

```bash
~/code/dotfiles/skills/_workers/council.sh --astra <workdir> /tmp/council-<topic>.md
```

The script starts all three reviewers in parallel and waits for them.

| Reviewer | Run by |
| --- | --- |
| Claude Opus, effort high | `claude-worker.sh` (`claude -p`, your own login, read-only tools) |
| GPT Sol (or GPT Astra with `--astra`), effort high | `codex-worker.sh` (`codex exec`, read-only sandbox) |
| Gemini Neon, effort high | `agy-worker.sh` (`agy --print`, plan mode, sandbox) |

It prints one block per reviewer. The exit code is the number of reviewers that
failed. A review takes minutes, so use a long timeout (at least 30 minutes):

- **Claude Code:** Bash with `run_in_background: true` and `timeout: 1800000`.
  Do other work while it runs; you get a notification when it ends.
- **Codex:** the command needs network access, which the sandbox blocks. Ask
  for approval to run it outside the sandbox, with a timeout of at least
  1800000 ms.

If a reviewer fails (CLI missing, not logged in, model not available), tell the
user what failed. Read the tail of `log.txt` in its run directory under
`~/.cache/agent-workers/`. Do not retry silently and do not put a different
model in its place.

If the user names other council members, do not use `council.sh`. Run the
single-worker scripts in the same folder in parallel with the models they name.
See `~/code/dotfiles/skills/_workers/README.md`.

## Report

Check each finding against the code before you report it: open the cited
`file:line` and re-run the test. Then give the user:

1. The round, its decision and scope, and each reviewer's verdict.
2. In follow-up rounds, which prior findings are resolved, still open, or
   unverified, and which findings are new.
3. Verified findings, merged and de-duplicated, with the reviewers that raised
   each one. Identify blockers and explain disagreements that affect the decision.
4. Findings you rejected and why, followed by your verdict and in-scope fixes.

Then fix the findings that you agree with. **Do not start a second round
unless the user asks.** A fresh review of the fixed code is a new round.

## Review record in the PR

For a code review that ends in a pull request, keep a `## Council review`
section in the PR description before the model and harness line. Add one
column per round. Record each reviewer's verdict as given, or `no verdict`
when absent. Below the table, summarize each round's decision, scope, and
verified outcome so readers can tell what was actually checked. Include any
score the user requested alongside the verdict.

Keep scores already recorded for earlier rounds verbatim and label their
columns `legacy score`. If a saved review supplies only a score, report it as
a legacy score. Use the reviewer's own words if they also gave a verdict.

```markdown
## Council review

| Reviewer | Round 1 (legacy score) | Round 2 |
| --- | --- | --- |
| Claude Opus | 8/10 | Ready |
| GPT Sol | 7/10 | Needs changes |
| Gemini Neon | 8/10 | Ready |

Round 2 checked the fix diff for merge blockers. Two prior blockers were
resolved. One new blocker was verified and remains open.
```

If the PR is open, edit the description (`gh pr edit --body-file`). Do not
post a comment. If there is no PR, put the table in your final reply.

## Keep the scope small

Reviewers suggest more work than the task needs. Your job is to keep the scope
limited. Fix bugs and real risks in the change. List good ideas outside the
scope as follow-ups for the user to decide on. Do not do them.
